extends Node3D

const Colonnade := preload("res://art/arena/colonnade.gd")
const DistantLightning := preload("res://art/arena/weather/distant_lightning.gd")
const Weather := preload("res://art/arena/weather.gd")
const STONE := preload("res://art/arena/architecture.gdshader")
const FLOOR := preload("res://art/arena/floor.gdshader")
const SKY := preload("res://art/arena/storm.gdshader")
const ROCK := preload("res://art/arena/weathered_rock.jpg")
const NORMAL := preload("res://art/arena/weathered_rock_normal.jpg")
const ROUGH := preload("res://art/arena/weathered_rock_rough.jpg")
const CLOUDS := preload("res://art/arena/cloud_cover.jpg")
const CARVING := preload("res://art/arena/pavement_carving.png")
const FRACTURE := preload("res://art/arena/pavement_fracture.png")

func _ready() -> void:
	_environment()
	var surface := _stone_material(FLOOR)
	surface.set_shader_parameter("carving",CARVING)
	surface.set_shader_parameter("fracture",FRACTURE)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(70,70)
	floor_mesh.material = surface
	var floor_instance := MeshInstance3D.new()
	floor_instance.name = "Processional pavement"
	floor_instance.mesh = floor_mesh
	floor_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_instance)

	var ring := Colonnade.new()
	ring.name = "Carved perimeter"
	add_child(ring)
	ring.build(_stone_material(STONE))
	add_child(Weather.new())

func _stone_material(shader: Shader) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	result.set_shader_parameter("rock",ROCK)
	result.set_shader_parameter("stone_normal",NORMAL)
	result.set_shader_parameter("stone_rough",ROUGH)
	return result

func _environment() -> void:
	var cloud_material := ShaderMaterial.new()
	cloud_material.shader = SKY
	cloud_material.set_shader_parameter("clouds",CLOUDS)
	var sky := Sky.new()
	sky.sky_material = cloud_material
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b3b0a0")
	env.ambient_light_energy = 0.31
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 9.0
	env.fog_depth_end = 124.0
	env.fog_depth_curve = 1.35
	env.fog_density = 0.77
	env.fog_light_color = Color("#847f6b")
	env.fog_light_energy = .78
	env.fog_sky_affect = 0.03
	env.fog_sun_scatter = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.name = "Break in the clouds"
	key.light_color = Color("#f8e4c4")
	key.light_energy = 0.83
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 78
	key.directional_shadow_blend_splits = true
	key.shadow_opacity = 0.54
	add_child(key)
	key.look_at_from_position(Vector3(27,24,-35),Vector3.ZERO)
	var fill := DirectionalLight3D.new()
	fill.name = "Reflected storm light"
	fill.light_color = Color("#c2c6bd")
	fill.light_energy = 0.48
	add_child(fill)
	fill.look_at_from_position(Vector3(-25,16,28),Vector3.ZERO)

	var lightning := DistantLightning.new()
	lightning.name = "Lightning beyond the ring"
	add_child(lightning)
	lightning.setup(cloud_material,fill)
