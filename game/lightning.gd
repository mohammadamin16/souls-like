extends Node3D

## Local ground and fog lighting, on the same clock as the visible strike.
signal illumination_changed(world_position: Vector3, intensity: float)

var lines := MeshInstance3D.new()
var flash := OmniLight3D.new()
var timer := -1.0
var warning := 1.05
const RADIUS := 2.85
var ground_material := StandardMaterial3D.new()
var arc_material := ShaderMaterial.new()
var ground_glow := ShaderMaterial.new()
var branches: Array[PackedVector3Array] = []

func _ready() -> void:
	add_child(lines)
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ground_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ground_material.albedo_color = Color(1, 0.30, 0.09, 0.68)
	arc_material.shader = preload("res://game/arc.gdshader")
	ground_glow.shader = preload("res://game/scorch.gdshader")
	var glow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (RADIUS * 2.0 / 0.74)
	glow.mesh = plane
	glow.material_override = ground_glow
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position.y = -0.015
	add_child(glow)
	add_child(flash)
	flash.light_color = Color(1, 0.17, 0.055)
	flash.omni_range = 16.0
	flash.position.y = 1.8
	reset()

func reset() -> void:
	timer = -1.0
	visible = false
	lines.mesh = null
	flash.light_energy = 0.0
	illumination_changed.emit(global_position,0.0)

func mark(point: Vector3, delay: float) -> void:
	global_position = Vector3(point.x, 0.09, point.z)
	warning = delay
	timer = 0.0
	visible = true
	branches.clear()
	var random := RandomNumberGenerator.new()
	random.randomize()
	var main := PackedVector3Array([Vector3.ZERO])
	var x := 0.0
	var z := 0.0
	for i in range(1, 47):
		x = x * 0.83 + random.randf_range(-0.30,0.33)
		z = z * 0.83 + random.randf_range(-0.26,0.26)
		main.append(Vector3(x+i*0.060,i*0.52,z))
	branches.append(main)
	for i in [2,4,8,13,18,25,32,39]:
		var spur := PackedVector3Array([main[i]])
		var direction := Vector3(random.randf_range(-0.5,0.5),0.34,random.randf_range(-0.5,0.5))
		for k in range(random.randi_range(4,12)):
			spur.append(spur[-1]+direction+Vector3(random.randf_range(-0.17,0.17),random.randf_range(-0.10,0.4),random.randf_range(-0.17,0.17)))
		branches.append(spur)
	draw_effect()

func advance(delta: float) -> void:
	if timer < 0.0: return
	timer += delta
	if timer >= warning + 0.42:
		reset()
		return
	draw_effect()

func draw_effect() -> void:
	var mesh_now := ImmediateMesh.new()
	var progress := clampf(timer / warning, 0, 1)
	var after := maxf(0, timer - warning)
	var burst := timer >= warning
	mesh_now.surface_begin(Mesh.PRIMITIVE_TRIANGLES, ground_material)
	for i in range(80):
		var a := TAU * i / 80.0
		var b := TAU * (i + 1) / 80.0
		var axis_a := Vector3(cos(a), 0, sin(a))
		var axis_b := Vector3(cos(b), 0, sin(b))
		var wide := 0.010 + progress * 0.014
		if burst: wide *= 0.65
		if i % 8 < 4:
			quad(mesh_now, axis_a * (RADIUS - wide), axis_a * RADIUS, axis_b * RADIUS, axis_b * (RADIUS - wide))
		if i % 4 < 2:
			var inner := RADIUS * (0.19 + 0.77 * progress)
			quad(mesh_now, axis_a * inner, axis_a * (inner + 0.034), axis_b * (inner + 0.034), axis_b * inner)
	for i in range(11):
		var ang := i * 2.39996
		var axis := Vector3(cos(ang), 0, sin(ang))
		var tangent := Vector3(-axis.z, 0, axis.x)
		var root := axis * RADIUS * (0.73 + 0.12 * sin(i * 0.8))
		var mid := root * 0.62 + tangent * 0.13
		quad(mesh_now, root, root + tangent * 0.04, mid + tangent * 0.05, mid)
		quad(mesh_now, mid, mid + tangent * 0.05, root * (0.46 - 0.33 * progress) - tangent * 0.13, root * (0.46 - 0.33 * progress) - tangent * 0.16)
	mesh_now.surface_end()
	ground_glow.set_shader_parameter("charge",progress)
	ground_glow.set_shader_parameter("impact",exp(-after*9.0) if burst else 0.0)
	if burst:
		mesh_now.surface_begin(Mesh.PRIMITIVE_TRIANGLES,arc_material)
		var eye := get_viewport().get_camera_3d()
		for j in branches.size():
			var pts := branches[j]
			var width := (0.16 if j == 0 else 0.054) * maxf(0.06,1.0-after/0.41)
			var edges: Array[Vector3] = []
			for i in pts.size():
				var tangent := pts[mini(i+1,pts.size()-1)]-pts[maxi(0,i-1)]
				var view := eye.global_position-(global_position+pts[i]) if eye else Vector3.BACK
				edges.append(tangent.cross(view).normalized()*width)
			for i in range(pts.size()-1):
				var a := pts[i]-edges[i]
				var b := pts[i]+edges[i]
				var c := pts[i+1]+edges[i+1]
				var d := pts[i+1]-edges[i+1]
				quad(mesh_now,a,b,c,d,true)
		mesh_now.surface_end()
	flash.light_energy = 8.0 * exp(-after * 9.0) if burst else 0.3 + 1.3 * progress * progress
	lines.mesh = mesh_now
	var illumination := 0.035 * progress * progress
	if burst:
		illumination = 0.72 * exp(-after*13.0) + 0.28 * exp(-after*5.5)
		illumination *= 1.0-smoothstep(0.30,0.42,after)
	illumination_changed.emit(global_position,illumination)

func quad(target: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, mapped := false) -> void:
	var vertices := [a,b,c,a,c,d]
	const CROSS_SECTION := [0,1,1,0,1,0]
	for i in 6:
		if mapped: target.surface_set_uv(Vector2(CROSS_SECTION[i],0.0))
		target.surface_add_vertex(vertices[i])
