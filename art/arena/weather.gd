extends Node3D

const MIST := preload("res://art/arena/weather/mist.gdshader")
const ASH := preload("res://art/arena/weather/ash.gdshader")
const TURBULENCE := preload("res://art/arena/weather/turbulence.jpg")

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
		fog.set_shader_parameter("layer",float(i))
		fog.set_shader_parameter("opacity",[0.54,0.83,0.95][i])
		fog.render_priority = -2-i
		var bank := MeshInstance3D.new()
		bank.name = "Mist bank %d" % (i+1)
		bank.mesh = sheet
		bank.position.y = 3.5
		bank.material_override = fog
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bank)
	_build_ash()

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
