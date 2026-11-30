extends Node3D
## The physical walk surface is supplied by the encounter at y = 0.
const SurfaceShader = preload("res://art/arena/architecture.gdshader")
const FloorShader = preload("res://art/arena/floor.gdshader")
const StormShader = preload("res://art/arena/storm.gdshader")
const ROCK = preload("res://art/arena/weathered_rock.jpg")
const NORMAL = preload("res://art/arena/weathered_rock_normal.jpg")
const ROUGH = preload("res://art/arena/weathered_rock_rough.jpg")
const CLOUDS = preload("res://art/arena/cloud_cover.jpg")

var _stone := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 70301
	_environment()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(70, 70)
	floor_mesh.material = _stone_material(FloorShader)
	_add_mesh("Processional pavement", floor_mesh)
	_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stone.set_material(_stone_material(SurfaceShader))
	_profile(Vector3.ZERO, [[-3.4, 32.0], [-2.8, 34.0], [-.65, 34.15], [-.56, 34.8], [-.24, 34.8], [-.20, 34.48], [-.04, 34.72]], 144, 0., 0., .83)
	for i in 21:
		var angle := TAU * (float(i) + .31) / 21.0
		var radius := 36.4 + _rng.randf_range(-.65, .65)
		var center := Vector3(cos(angle)*radius, -.85, sin(angle)*radius)
		var h := _rng.randf_range(15.0, 22.4)
		var broken := i % 5 == 2 or i == 16
		if broken:
			h *= _rng.randf_range(.19,.64)
		_column(center, angle, h, broken, 1.0)
	_distant_ruins()
	_stone.index()
	_stone.generate_tangents()
	_add_mesh("Weathered colonnade", _stone.commit())

func _stone_material(shader: Shader) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	result.set_shader_parameter("rock", ROCK)
	result.set_shader_parameter("stone_normal", NORMAL)
	result.set_shader_parameter("stone_rough", ROUGH)
	return result

func _add_mesh(label: String, mesh: Mesh) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	add_child(instance)

func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = StormShader
	sky_material.set_shader_parameter("clouds", CLOUDS)
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(.73,.78,.87)
	env.ambient_light_energy = .45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_light_color = Color(.64,.68,.70)
	env.fog_density = .0078
	env.fog_sky_affect = .05
	env.fog_light_energy = .72
	env.fog_sun_scatter = .07
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "Break in the storm"
	sun.light_color = Color(1.0,.91,.80)
	sun.light_energy = 1.48
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85
	sun.light_angular_distance = 0.0
	add_child(sun)
	sun.look_at_from_position(Vector3(-34,22,13), Vector3.ZERO)
	var rim := DirectionalLight3D.new()
	rim.name = "Cold cloud bounce"
	rim.light_color = Color(.74,.83,.94)
	rim.light_energy = .53
	add_child(rim)
	rim.look_at_from_position(Vector3(21,14,-29), Vector3.ZERO)

func _column(center: Vector3, yaw: float, height: float, broken: bool, size: float) -> void:
	var w := size
	var tone := _rng.randf_range(.68,1.07)
	_block(center+Vector3.UP*.36, Vector3(4.25*w,.72,4.25*w),yaw, tone*.73)
	_block(center+Vector3.UP*.81, Vector3(3.9*w,.22,3.9*w),yaw, tone*.82)
	_profile(center, [[.90,1.96*w],[1.10,1.96*w],[1.16,1.74*w],[1.34,1.72*w],[1.45,1.52*w],[1.58,1.60*w],[1.69,1.59*w],[1.84,1.32*w],[2.07,1.28*w]], 48, yaw, 0., tone)
	var section_count := maxi(1,roundi((height-1.9)/2.25))
	for j in section_count:
		var f := float(j)/section_count
		var fn := float(j+1)/section_count
		var y0 := lerpf(2.07,height,f)
		var y1 := lerpf(2.07,height,fn)
		var r0 := lerpf(1.28,.96,f)*w
		var r1 := lerpf(1.28,.96,fn)*w
		_profile(center, [[y0,r0*.973],[y0+.045,r0],[y1-.08,r1],[y1-.02,r1*.973]], 64,yaw,.062*w,tone*_rng.randf_range(.87,1.0),broken and j==section_count-1)
	if broken:
		return
	_profile(center, [[height-.02,.98*w],[height+.04,1.14*w],[height+.20,1.19*w],[height+.25,1.08*w],[height+.4,1.20*w],[height+.63,1.28*w],[height+.84,1.54*w],[height+.96,1.55*w],[height+1.0,1.64*w]], 48,yaw,0.,tone)
	_block(center+Vector3.UP*(height+1.12), Vector3(3.28*w,.25,3.28*w),yaw,tone)
	_block(center+Vector3.UP*(height+1.32), Vector3(3.53*w,.18,3.53*w),yaw,tone*1.08)

func _profile(center: Vector3, profile: Array, sides: int, yaw: float, flute: float, tone: float, broken: bool = false) -> void:
	var top: float = profile.back()[0]
	for band in range(profile.size()-1):
		var y0 := float(profile[band][0])
		var y1 := float(profile[band+1][0])
		var r0 := float(profile[band][1])
		var r1 := float(profile[band+1][1])
		var slope := -(r1-r0)/maxf(.001,y1-y0)
		for i in sides:
			var a := TAU*i/sides + yaw
			var b := TAU*(i+1)/sides + yaw
			var dir_a := Vector3(cos(a),0,sin(a))
			var dir_b := Vector3(cos(b),0,sin(b))
			var af := a-yaw
			var bf := b-yaw
			var cut_a := flute*(.5+.5*cos(af*16.))
			var cut_b := flute*(.5+.5*cos(bf*16.))
			var ja := 0.0
			var jb := 0.0
			if broken:
				ja = .49*sin(a*3.+1.3)+.19*sin(a*7.5)
				jb = .49*sin(b*3.+1.3)+.19*sin(b*7.5)
			var h0a := y0 + (ja if y0>top-.15 else 0.)
			var h0b := y0 + (jb if y0>top-.15 else 0.)
			var h1a := y1 + (ja if y1>top-.15 else 0.)
			var h1b := y1 + (jb if y1>top-.15 else 0.)
			var va := center + dir_a*(r0-cut_a) + Vector3.UP*h0a
			var vb := center + dir_b*(r0-cut_b) + Vector3.UP*h0b
			var vc := center + dir_b*(r1-cut_b) + Vector3.UP*h1b
			var vd := center + dir_a*(r1-cut_a) + Vector3.UP*h1a
			var na := (dir_a + Vector3.UP*slope - Vector3(-sin(a),0,cos(a))*flute*7.*sin(af*16.)/maxf(.3,r0)).normalized()
			var nb := (dir_b + Vector3.UP*slope - Vector3(-sin(b),0,cos(b))*flute*7.*sin(bf*16.)/maxf(.3,r0)).normalized()
			var u0 := af*(r0+r1)*.20
			var u1 := bf*(r0+r1)*.20
			var c := Color(tone,tone,tone)
			_vertex(va,na,Vector2(u0,-h0a*.40),c)
			_vertex(vb,nb,Vector2(u1,-h0b*.40),c)
			_vertex(vc,nb,Vector2(u1,-h1b*.40),c)
			_vertex(va,na,Vector2(u0,-h0a*.40),c)
			_vertex(vc,nb,Vector2(u1,-h1b*.40),c)
			_vertex(vd,na,Vector2(u0,-h1a*.40),c)
			if broken and band == profile.size()-2:
				var mid := center+Vector3.UP*top
				_vertex(mid,Vector3.UP,Vector2.ZERO,c)
				_vertex(vd,Vector3.UP,Vector2(vd.x-mid.x,vd.z-mid.z)*.36,c)
				_vertex(vc,Vector3.UP,Vector2(vc.x-mid.x,vc.z-mid.z)*.36,c)

func _vertex(p: Vector3, n: Vector3, uv: Vector2, c: Color) -> void:
	_stone.set_normal(n)
	_stone.set_color(c)
	_stone.set_uv(uv)
	_stone.add_vertex(p)

func _block(center: Vector3,size: Vector3,yaw: float,tone: float, tilt: float = 0.0) -> void:
	var basis := Basis(Vector3.UP,yaw) * Basis(Vector3.FORWARD,tilt)
	var shade := Color(tone,tone,tone)
	for normal in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var n: Vector3 = normal
		var side: Vector3 = Vector3.RIGHT if absf(n.y)>.5 else Vector3.UP.cross(n)
		var rise := n.cross(side)
		for uv in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(1,-1)]:
			var pos: Vector3 = (n + uv.x*side + uv.y*rise)*size*.5
			_vertex(center+basis*pos,basis*n,Vector2(pos.dot(side),-pos.dot(rise))*.44,shade)

func _distant_ruins() -> void:
	# Repeated bays sit on separate broken shelves, leaving broad gaps of sky.
	for i in 12:
		var angle := TAU * (i+.63)/12.0
		var dist := _rng.randf_range(70.,113.)
		var y := _rng.randf_range(-7.,7.)
		var middle := Vector3(sin(angle)*dist,y,cos(angle)*dist)
		var tan_dir := Vector3(cos(angle),0,-sin(angle))
		var bays := _rng.randi_range(2,5)
		var deck := bays*4.0
		_block(middle, Vector3(deck+4.,1.1,5.3),angle,.78)
		for j in range(bays+1):
			var base := middle + tan_dir*(4.*j-deck*.5)
			var pier_h := 4.5
			var broken_end := (i+j)%3==0 and (j==0 or j==bays)
			if broken_end:
				pier_h *= _rng.randf_range(.4,.83)
			_block(base+Vector3.UP*pier_h*.5,Vector3(.98,pier_h,1.46),angle,.75)
			_block(base+Vector3.UP*pier_h,Vector3(1.44,.36,1.78),angle,.88)
			if j>0:
				var spring := base-tan_dir*2.+Vector3.UP*4.5
				for k in 9:
					if (broken_end and k<6) or (j==1 and i%3==0 and k>2):
						continue
					var a := PI*(k+.5)/9.0
					var keystone := 1.18 if k==4 else 1.0
					var brick := spring+tan_dir*(1.97*cos(a))+Vector3.UP*1.97*sin(a)
					_block(brick,Vector3(.70,.49*keystone,1.38*keystone),angle,_rng.randf_range(.72,.9),PI*.5-a)
				if not broken_end and not (j==1 and i%3==0):
					_block(spring+Vector3.UP*2.36,Vector3(4.03,.29,1.66),angle,.87)
			var d := _rng.randf_range(2.8,7.5)
			_shard(base+Vector3.DOWN*.47,2.32,2.66,d,angle,_rng.randf_range(.55,.82))
		for j in 5:
			var at := middle + tan_dir*_rng.randf_range(-deck*.8,deck*.8) + Vector3.UP*_rng.randf_range(-15.,16.)
			var s := _rng.randf_range(.4,1.35)
			_shard(at,1.53*s,s,1.71*s,angle+.8,.68)

func _shard(center: Vector3, width: float, depth: float, height: float, yaw: float, tone: float) -> void:
	var edges := _rng.randi_range(6,8)
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	for i in edges:
		var a := TAU*i/edges+yaw
		var shape := _rng.randf_range(.72,1.13)
		var rim := Vector3(cos(a)*width,0.,sin(a)*depth)*shape
		upper.append(center+rim+Vector3.UP*_rng.randf_range(-.3,.14))
		lower.append(center+rim*_rng.randf_range(.56,.94)-Vector3.UP*height*_rng.randf_range(.26,.64))
	var tip := center + Vector3(width*_rng.randf_range(-.35,.35),-height,depth*_rng.randf_range(-.38,.38))
	for i in edges:
		var j := (i+1)%edges
		_rock_triangle(center,upper[i],upper[j],tone)
		_rock_triangle(upper[i],lower[i],upper[j],tone)
		_rock_triangle(upper[j],lower[i],lower[j],tone)
		_rock_triangle(lower[j],lower[i],tip,tone)

func _rock_triangle(a: Vector3,b: Vector3,c: Vector3,tone: float) -> void:
	var n := (c-a).cross(b-a).normalized()
	var tint := Color(tone,tone,tone)
	for v in [a,b,c]:
		var uv: Vector2
		if absf(n.y)>.65:
			uv = Vector2(v.x,v.z)
		elif absf(n.x)>absf(n.z):
			uv = Vector2(v.z,-v.y)
		else:
			uv = Vector2(v.x,-v.y)
		_vertex(v,n,uv*.41,tint)
