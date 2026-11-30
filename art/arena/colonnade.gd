extends Node3D
## Shared carved pier meshes, perimeter masonry courses and votive braziers.

const STONEWORK := preload("res://art/arena/colonnade/storm_piers.glb")
const RELIEF := preload("res://art/arena/colonnade/carved_serpents.png")
const EMBERS := preload("res://art/arena/colonnade/ember_flame.gdshader")

func build(material: Material) -> void:
	var stonework: Node3D = STONEWORK.instantiate()
	if material is ShaderMaterial:
		material.set_shader_parameter("carving", RELIEF)
	var posts: Array[Vector3] = []
	for child in stonework.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = material
		if String(child.name).begins_with("Votive post"):
			posts.append(child.position + Vector3.UP * 2.29)
	add_child(stonework)
	var flame_material := ShaderMaterial.new()
	flame_material.shader = EMBERS
	var face := QuadMesh.new()
	face.size = Vector2(.90, .90)
	face.material = flame_material
	var flames := MultiMesh.new()
	flames.transform_format = MultiMesh.TRANSFORM_3D
	flames.mesh = face
	flames.instance_count = posts.size()
	for index in posts.size():
		flames.set_instance_transform(index, Transform3D(Basis.IDENTITY, posts[index]))
	var censers := MultiMeshInstance3D.new()
	censers.name = "Censer flames"
	censers.multimesh = flames
	censers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(censers)
