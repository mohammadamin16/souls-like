extends Node3D
## Distant lightning stays behind the colonnade. It illuminates a single cloud bank.
const BOLT := preload("res://art/arena/weather/distant_flash.gdshader")
var clouds: ShaderMaterial
var bounce: DirectionalLight3D
var bounce_base := 0.0
var rng := RandomNumberGenerator.new()
var wait_seconds := 5.0
var age := -1.0
var strikes := 0
var ribbon := MeshInstance3D.new()
var bolt_material := ShaderMaterial.new()

func setup(sky_material: ShaderMaterial, reflected_light: DirectionalLight3D) -> void:
	clouds = sky_material
	bounce = reflected_light
	bounce_base = bounce.light_energy
	rng.seed = 29521
	bolt_material.shader = BOLT
	bolt_material.render_priority = -8
	ribbon.material_override = bolt_material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ribbon.hide()
	add_child(ribbon)

func _process(delta: float) -> void:
	if age < 0.0:
		wait_seconds -= delta
		if wait_seconds > 0.0: return
		_start_strike()
	age += delta
	if age >= 0.42:
		age = -1.0
		clouds.set_shader_parameter("flash_energy",0.0)
		bounce.light_energy = bounce_base
		ribbon.hide()
		wait_seconds = rng.randf_range(8.0,16.0)
		return
	var first := exp(-age*19.0)
	var echo := exp(-absf(age-0.135)*39.0)*0.64
	var power := clampf(first + echo,0.0,1.0)
	bolt_material.set_shader_parameter("energy",power)
	clouds.set_shader_parameter("flash_energy",power)
	bounce.light_energy = bounce_base+power*0.20

func _start_strike() -> void:
	var angle := 0.35 if strikes == 0 else rng.randf_range(-PI,PI)
	var horizon := Vector3(sin(angle),0,-cos(angle))
	var sideways := Vector3(-horizon.z,0,horizon.x)
	var base := horizon*rng.randf_range(88.0,116.0)
	var high := rng.randf_range(23.0,37.0)
	var path := PackedVector3Array()
	var x := rng.randf_range(-1.0,1.0)
	for step in 33:
		var v := step/32.0
		x += rng.randf_range(-0.67,0.72)
		path.append(base + Vector3.UP * lerpf(high,-2.0,v) + sideways*(x+3.7*sin(v*4.0+angle)))
	var mesh_now := SurfaceTool.new()
	mesh_now.begin(Mesh.PRIMITIVE_TRIANGLES)
	_stroke(mesh_now,path,sideways,0.30,1.0,high)
	for j in [6,13,20]:
		var fork := PackedVector3Array([path[j]])
		var slope := rng.randf_range(0.36,0.80)
		if j%2 == 0: slope *= -1.0
		for k in rng.randi_range(4,10):
			fork.append(fork[-1]+sideways*(slope+rng.randf_range(-0.37,0.37))-Vector3.UP*rng.randf_range(0.32,0.85))
		_stroke(mesh_now,fork,sideways,0.13,0.71,high)
	ribbon.mesh = mesh_now.commit()
	bolt_material.set_shader_parameter("tint", Color("#ffd997") if strikes%3 != 1 else Color("#ff7967"))
	clouds.set_shader_parameter("flash_direction",(horizon+Vector3.UP*(0.16+high*0.0025)).normalized())
	ribbon.show()
	age = 0.0
	strikes += 1

func _stroke(surface: SurfaceTool, path: PackedVector3Array, side: Vector3, width: float, brightness: float, high: float) -> void:
	for i in range(path.size()-1):
		for corner in [0,1,3,0,3,2]:
			var at: Vector3 = path[i+int(corner/2)]
			var u := float(corner%2)
			var strength := smoothstep(0.5,9.0,at.y)*(1.0-smoothstep(high-5.0,high+1.0,at.y))
			surface.set_uv(Vector2(u,strength*brightness))
			surface.add_vertex(at+side*width*(u*2.0-1.0))
