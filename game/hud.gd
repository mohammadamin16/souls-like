extends Control

const IVORY := Color("#e8ddc3")
const GOLD := Color("#bba578")
const SHADE := Color(0.045,0.038,0.035,0.86)
var serif := SystemFont.new()
var sans := SystemFont.new()
var mode := "ready"
var health := 1.0
var stamina := 1.0
var boss_health := 1.0
var enabled := true
var locked_on := false
var hurt := 0.0
var gamepad := false
var hints := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	serif.font_names = PackedStringArray(["Iowan Old Style", "Palatino", "Georgia"])
	sans.font_names = PackedStringArray(["Avenir Next", "Helvetica Neue", "Arial"])

func caption(at: Vector2, words: String, f: Font, px: int, tint: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(f, at + Vector2(0,2), words, align, width, px, Color(0.035,0.028,0.023,0.92))
	draw_string(f, at, words, align, width, px, tint)

func meter(at: Vector2, length_px: float, height_px: float, value: float, tone: Color) -> void:
	draw_rect(Rect2(at - Vector2.ONE, Vector2(length_px + 2.0, height_px + 2.0)), Color(0.67,0.58,0.41,0.75))
	draw_rect(Rect2(at, Vector2(length_px, height_px)), SHADE)
	var fill := length_px * clampf(value, 0, 1)
	draw_rect(Rect2(at, Vector2(fill,height_px)), tone)
	draw_rect(Rect2(at, Vector2(fill,1)), tone.lightened(0.42))

func controls_text() -> String:
	if gamepad: return "L   Move       R   Look       RB   Strike       B   Dodge       R3   Lock       Back   HUD"
	return "WASD   Move       Mouse   Look       LMB   Strike       Space   Dodge       Q   Lock       H   HUD"

func _draw() -> void:
	if size.x < 10: return
	if hurt > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.43,0.02,0.012,minf(hurt,0.22)))
	if mode == "ready":
		var prompt := "Press A to enter" if gamepad else "Click or press Return to enter"
		var top := size.y*0.66
		draw_polygon(PackedVector2Array([Vector2(0,top),Vector2(size.x,top),size,Vector2(0,size.y)]),
			PackedColorArray([Color.TRANSPARENT,Color.TRANSPARENT,Color(0.02,0.02,0.025,0.25),Color(0.02,0.02,0.025,0.57)]))
		var at := Vector2(52,size.y-79)
		draw_line(at-Vector2(0,57),at+Vector2(133,-57),GOLD,1.0)
		caption(at,"The Hollow Tempest",serif,48,IVORY)
		caption(at+Vector2(1,32),prompt,sans,18,IVORY)
		return
	if mode in ["paused","death","victory"]:
		draw_rect(Rect2(Vector2.ZERO,size), Color(0.035,0.029,0.025,0.43))
		var headline := "Paused"
		var prompt := "Press Escape to resume"
		if mode == "death":
			headline = "You fell"
			prompt = "Press R to retry"
		elif mode == "victory":
			headline = "Tempest stilled"
			prompt = "Press R to face the wyrm again"
		if gamepad: prompt = "Press A to continue"
		center_title(headline, prompt, size.y * 0.51)
		if mode == "paused":
			caption(Vector2(0,size.y*0.51+83),controls_text(),sans,16,IVORY,HORIZONTAL_ALIGNMENT_CENTER,size.x)
		return
	if not enabled: return
	var x := 46.0
	var y := 44.0
	var diamond := PackedVector2Array([Vector2(x,y-9),Vector2(x+7,y),Vector2(x,y+9),Vector2(x-7,y)])
	draw_colored_polygon(diamond,GOLD)
	meter(Vector2(x+17,y-5),183,6,health,Color("#98493e"))
	meter(Vector2(x+17,y+7),129,3,stamina,Color("#858e63"))
	var boss_width := minf(660.0, size.x*0.55)
	var left := (size.x-boss_width)*0.5
	caption(Vector2(left,size.y-51), "Veyr, the Ashen Wyrm", serif, 21, IVORY)
	meter(Vector2(left,size.y-40),boss_width,6,boss_health,Color("#8d4941"))
	if locked_on:
		caption(Vector2(size.x-112, y+3), "Locked", sans, 14, GOLD)
	if hints > 0:
		caption(Vector2(0,size.y-100),controls_text(),sans,15,IVORY,HORIZONTAL_ALIGNMENT_CENTER,size.x)

func center_title(headline: String, prompt: String, y: float) -> void:
	var mid := size.x * 0.5
	var span := 126.0
	for signum_value in [-1.0,1.0]:
		var signum_float := float(signum_value)
		draw_line(Vector2(mid+signum_float*12,y-55),Vector2(mid+signum_float*span,y-55),GOLD,1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(mid,y-60),Vector2(mid+4,y-55),Vector2(mid,y-50),Vector2(mid-4,y-55)]),GOLD)
	caption(Vector2(0,y),headline,serif,50,IVORY,HORIZONTAL_ALIGNMENT_CENTER,size.x)
	caption(Vector2(0,y+35),prompt,sans,18,IVORY,HORIZONTAL_ALIGNMENT_CENTER,size.x)
