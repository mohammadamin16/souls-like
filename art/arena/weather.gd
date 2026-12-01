extends Node3D

const MIST := preload("res://art/arena/weather/mist.gdshader")
const LOCAL_MIST := preload("res://art/arena/weather/local_mist.gdshader")
const DENSITY := preload("res://art/arena/weather/mist_density.png")
const ASH := preload("res://art/arena/weather/ash.gdshader")
const TURBULENCE := preload("res://art/arena/weather/turbulence.jpg")

var _mist_materials: Array[ShaderMaterial] = []

func _ready() -> void:
	# The central duel stays clear. Crossing banks mask the bases of the pillars.
	for i in 3:
		var radius := [28.5,34.6,47.5][i] as float
		var sheet := CylinderMesh.new()
		sheet.top_radius = radius
		sheet.bottom_radius = radius
		sheet.height = 23.0
		sheet.radial_segments = 96
		sheet.rings = 0
		sheet.cap_top = false
		sheet.cap_bottom = false
		var fog := ShaderMaterial.new()
		fog.shader = MIST
		fog.set_shader_parameter("turbulence",TURBULENCE)
		fog.set_shader_parameter("density_field",DENSITY)
		fog.set_shader_parameter("layer",float(i))
		fog.set_shader_parameter("opacity",[0.54,0.83,0.95][i])
		fog.render_priority = -2-i
		_mist_materials.append(fog)
		var bank := MeshInstance3D.new()
		bank.name = "Mist bank %d" % (i+1)
		bank.mesh = sheet
		bank.position.y = 3.5
		bank.material_override = fog
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bank)
	# Dense fog spills past the eastern pier and pools beyond its neighbour.
	# The two shallower pockets give the player parallax while crossing the rings.
	_add_pocket(Vector3(27.3,2.6,-20.4), Vector3(9.8,7.8,5.6), -31., .25, .27, false)
	_add_pocket(Vector3(41.5,1.9,-9.6), Vector3(7.4,4.7,5.6), 18., .18, .83, false)
	_add_pocket(Vector3(12.6,1.9,-34.0), Vector3(6.6,4.4,4.5), 36., .17, .56, false)
	_add_pocket(Vector3(20.6,.48,-10.6), Vector3(6.4,1.23,2.6), -32., .21, .38, true)
	_add_pocket(Vector3(14.2,.28,-15.3), Vector3(4.9,.73,2.3), -30., .14, .68, true)
	_build_ash()

func _add_pocket(center: Vector3, radii: Vector3, yaw: float, density: float, seed_value: float, low: bool) -> void:
	var fog := ShaderMaterial.new()
	fog.shader = LOCAL_MIST
	fog.set_shader_parameter("density_field",DENSITY)
	fog.set_shader_parameter("extinction",density)
	fog.set_shader_parameter("seed",seed_value)
	fog.set_shader_parameter("veil",1.0 if low else 0.0)
	# These fill in front of the backdrop and still leave transparent combat cues visible.
	fog.render_priority = -1
	_mist_materials.append(fog)
	var bounds := BoxMesh.new()
	bounds.size = Vector3.ONE*2.0
	var volume := MeshInstance3D.new()
	volume.name = "Ground wisp" if low else "Mist around piers"
	volume.mesh = bounds
	volume.material_override = fog
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volume.transform = Transform3D(Basis(Vector3.UP,deg_to_rad(yaw)).scaled_local(radii),center)
	add_child(volume,true)

func set_strike_light(world_position: Vector3, energy: float) -> void:
	for material in _mist_materials:
		material.set_shader_parameter("strike_position",world_position)
		material.set_shader_parameter("strike_energy",clampf(energy,0.,1.))

func _build_ash() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 6393
	var ash_material := ShaderMaterial.new()
	ash_material.shader = ASH
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	quad.material = ash_material
	var flurries := MultiMesh.new()
	flurries.transform_format = MultiMesh.TRANSFORM_3D
	flurries.use_custom_data = true
	flurries.mesh = quad
	flurries.instance_count = 325
	for i in flurries.instance_count:
		var a := random.randf()*TAU
		var r := sqrt(random.randf())*33.0
		var p := Vector3(cos(a)*r,0.03+pow(random.randf(),2.0)*3.8,sin(a)*r)
		flurries.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		flurries.set_instance_custom_data(i,Color(random.randf(),random.randf(),random.randf(),random.randf()))
	flurries.custom_aabb = AABB(Vector3(-35,-2,-35),Vector3(74,12,73))
	var motes := MultiMeshInstance3D.new()
	motes.name = "Windborne ash"
	motes.multimesh = flurries
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
