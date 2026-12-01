extends SceneTree
## Regenerate the 8-by-8 slice atlas used by the arena's localized 3D fog.

func _initialize() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 8733
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.067
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.49
	var slices := noise.get_seamless_image_3d(64,64,64,false,0.25,true)
	var atlas := Image.create_empty(512,512,false,Image.FORMAT_L8)
	for index in slices.size():
		var origin := Vector2i((index % 8)*64, (index >> 3)*64)
		atlas.blit_rect(slices[index],Rect2i(0,0,64,64),origin)
	var error := atlas.save_png("res://art/arena/weather/mist_density.png")
	quit(0 if error == OK else 1)
