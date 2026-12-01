extends Node3D
## Raised fragments of the carved courses. They use the floor's world-space
## texture atlas, so the carving runs across the tops and turns over the lips.

const MAX_HEIGHT := 0.063 # Keep the lightning telegraph visible over every lip.
const SECTOR_AXIS := -0.6435011 # atan2(-.6, .8)
var surface := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func build(floor_material: ShaderMaterial) -> void:
	rng.seed = 40193
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# These widths follow the ornamental beds in the floor shader.
	for bay: int in [2,3,4]:
		var radius := bay*6.98-.83
		var theta := SECTOR_AXIS-.71+rng.randf_range(0.0,.055)
		var end := SECTOR_AXIS+.68
		var index := 0
		while theta < end:
			var length_m := rng.randf_range(1.08,2.76)
			var next := minf(theta + length_m/radius, end)
			# Some stones have settled flush into the original pavement.
			if (index+bay)%7 != 3 and (next-theta)*radius > .38:
				var side_fade := smoothstep(0.0,.15,minf(theta-(SECTOR_AXIS-.72),end-next))
				var lift := lerpf(.018,rng.randf_range(.041,.061),side_fade)
				_slab(radius+.055,radius+1.215,theta+.018/radius,next-.022/radius,lift)
			theta = next+rng.randf_range(.010,.10)/radius
			index+=1

	# Isolated tilted fragments in the broad inset-framed course.
	for ang: float in [-1.10,-.77,-.48,-.19]:
		var bay := rng.randi_range(2,3)
		var inner := bay*6.98-.83+3.47
		var start := ang+rng.randf_range(-.025,.025)
		_slab(inner+.10,inner+1.80,start,start+1.60/inner,rng.randf_range(.034,.054))

	var stones := MeshInstance3D.new()
	stones.name = "Lifted processional stones"
	stones.mesh = surface.commit()
	stones.material_override = floor_material
	stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(stones)

func _slab(inner: float, outer: float, start: float, end: float, lift: float) -> void:
	# A clipped polygon fits inside its bed. Chipped corners differ in shape
	# between adjoining stones and reveal the recessed bed on the lower plane.
	var length_m := (end-start)*inner
	var width := outer-inner
	var corner := minf(.21,minf(length_m,width)*.22)
	var k0 := rng.randf_range(.01,corner)
	var k1 := rng.randf_range(.018,corner)
	var k2 := rng.randf_range(.015,corner)
	var k3 := rng.randf_range(.02,corner)
	var mid := length_m * rng.randf_range(.28,.67)
	var chip := rng.randf_range(.025,.16)
	var outline := PackedVector2Array([
		Vector2(k0,0),Vector2(mid-.13,0),Vector2(mid,.013+chip),
		Vector2(mid+.14,.006),Vector2(length_m-k1,0),Vector2(length_m,k1*.70),
		Vector2(length_m,width-k2),Vector2(length_m-k2*.7,width),Vector2(length_m*.66,width),
		Vector2(length_m*.29,width-.011),Vector2(k3,width),Vector2(0,width-k3*.65),
		Vector2(0,k0*.75)
	])
	var tilt := rng.randf_range(-.035,.035)
	var belly := rng.randf_range(-.009,.011)
	var center_uv := Vector2(length_m*.5,width*.5)
	var center := _point(inner,start,center_uv,clampf(lift+belly,.014,MAX_HEIGHT))
	var caps := PackedVector3Array()
	var shoulders := PackedVector3Array()
	var feet := PackedVector3Array()
	for uv: Vector2 in outline:
		var inward := (center_uv-uv).normalized()
		var h := clampf(lift+tilt*(uv.x/length_m-.5)+rng.randf_range(-.009,.006),.015,MAX_HEIGHT)
		var lip_width := minf(h*.70,rng.randf_range(.018,.049))
		caps.append(_point(inner,start,uv+inward*lip_width,h))
		shoulders.append(_point(inner,start,uv,h-lip_width*.75))
		feet.append(_point(inner,start,uv+inward*.005,-.019))
	for i in outline.size():
		var j := (i+1)%outline.size()
		_tri(center,caps[j],caps[i],true)
		_tri(caps[i],caps[j],shoulders[j])
		_tri(caps[i],shoulders[j],shoulders[i])
		_tri(shoulders[i],shoulders[j],feet[j])
		_tri(shoulders[i],feet[j],feet[i])

func _point(inner: float, start: float, local: Vector2, height: float) -> Vector3:
	var angle := start+local.x/inner
	var radius := inner+local.y
	return Vector3(radius*cos(angle),height,radius*sin(angle))

func _tri(a: Vector3, b: Vector3, c: Vector3, top := false) -> void:
	# Godot's front faces are clockwise. Floor grain overlays these geometric normals.
	var n := (c-a).cross(b-a).normalized()
	if top and n.y < 0.0:
		var swap := b
		b = c
		c = swap
		n = -n
	for p in [a,b,c]:
		surface.set_normal(n)
		surface.add_vertex(p)
