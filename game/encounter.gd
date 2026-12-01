extends Node3D

const Arena := preload("res://art/arena.gd")
const Fighter := preload("res://art/fighter_model.gd")
const Dragon := preload("res://art/dragon_model.gd")
const Lightning := preload("res://game/lightning.gd")
const Interface := preload("res://game/hud.gd")
const SOUNDS := {
	"storm": preload("res://art/sound/storm.wav"),
	"warning": preload("res://art/sound/warning.wav"),
	"thunder": preload("res://art/sound/thunder.wav"),
	"steel": preload("res://art/sound/steel.wav"),
	"swish": preload("res://art/sound/swish.wav"),
	"hurt": preload("res://art/sound/hurt.wav"),
}
const WALK := 6.3
const DODGE_TIME := 0.64
const ATTACK_TIME := 0.73
const HURT_TIME := 0.43
const PLAYER_MAX := 100.0
const BOSS_MAX := 150.0
const START := Vector3(-1.4,0,13.4)
const BOSS_START := Vector3(0,0,-5.5)
# Ground-plane proxies for the trunk, shoulders and four planted feet.
# Each entry stores local X, local Z, and radius.
const BODY := [Vector3(0,0.2,2.55), Vector3(0,-1.8,2.35), Vector3(0,2.65,1.75),
	Vector3(3.42,-3.15,0.91), Vector3(-3.42,-3.15,0.91),
	Vector3(2.6,2.75,0.96), Vector3(-2.6,2.75,0.96)]

var player := CharacterBody3D.new()
var fighter := Fighter.new()
var boss := Dragon.new()
var camera := Camera3D.new()
var lightning := Lightning.new()
var hud := Interface.new()
var wind := AudioStreamPlayer.new()
var mode := "ready"
var player_action := "idle"
var action_time := 0.0
var boss_action := "idle"
var boss_time := 0.0
var boss_duration := 0.0
var boss_delay := 1.0
var health := PLAYER_MAX
var stamina := 100.0
var boss_health := BOSS_MAX
var strike_applied := false
var special_applied := false
var target_marked := false
var lock_on := false
var evasion := Vector3.FORWARD
var attack_direction := Vector3.FORWARD
var yaw := 0.0
var pitch := 0.13
var zoom := 5.3
var hurt_flash := 0.0
var shake := 0.0
var ending_time := 0.0
var hit_cooldown := 0.0
var hint_time := 0.0
var first_attack := true
var next_swipe := false
var gamepad := false

func _ready() -> void:
	bind_controls()
	var arena := Arena.new()
	add_child(arena)
	lightning.illumination_changed.connect(arena.set_strike_light)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var slab := CylinderShape3D.new()
	slab.radius = 39.0
	slab.height = 1
	floor_shape.shape = slab
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.84
	var hull := CollisionShape3D.new()
	hull.shape = capsule
	hull.position.y = 0.94
	player.add_child(hull)
	player.add_child(fighter)
	add_child(player)
	add_child(boss)
	add_child(lightning)
	camera.near = 0.09
	camera.far = 320.0
	camera.fov = 59.0
	add_child(camera)
	camera.current = true
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)
	add_child(wind)
	wind.stream = SOUNDS.storm
	wind.volume_db = -7
	wind.finished.connect(wind.play)
	if DisplayServer.get_name() != "headless": wind.play()
	reset_encounter(false)

func bind_controls() -> void:
	var keys := {"move_up":KEY_W, "move_down":KEY_S, "move_left":KEY_A, "move_right":KEY_D,
		"roll":KEY_SPACE, "strike":KEY_J, "lock":KEY_Q, "overlay":KEY_H,
		"pause_game":KEY_ESCAPE, "enter_game":KEY_ENTER, "retry":KEY_R}
	var buttons := {"roll":JOY_BUTTON_B,"strike":JOY_BUTTON_RIGHT_SHOULDER,"lock":JOY_BUTTON_RIGHT_STICK,
		"overlay":JOY_BUTTON_BACK,"pause_game":JOY_BUTTON_START,"enter_game":JOY_BUTTON_A}
	for action: String in keys:
		InputMap.add_action(action)
		var key := InputEventKey.new()
		key.physical_keycode = keys[action]
		InputMap.action_add_event(action,key)
		if buttons.has(action):
			var pad := InputEventJoypadButton.new()
			pad.button_index = buttons[action]
			InputMap.action_add_event(action,pad)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("strike",click)
	var middle := InputEventMouseButton.new()
	middle.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("lock",middle)

func reset_encounter(start_now: bool) -> void:
	player.position = START
	player.rotation.y = 0
	player.velocity = Vector3.ZERO
	boss.position = BOSS_START
	boss.rotation.y = PI + 0.33
	yaw = -0.035
	pitch = -0.018
	zoom = 5.3
	health = PLAYER_MAX
	stamina = 100
	boss_health = BOSS_MAX
	player_action = "idle"
	boss_action = "idle"
	action_time = 0
	boss_time = 0
	boss_delay = 1.0
	lock_on = false
	first_attack = true
	next_swipe = true
	hurt_flash = 0
	shake = 0
	hit_cooldown = 0
	ending_time = 0
	lightning.reset()
	boss.set_action("idle",0)
	fighter.set_motion(0,"idle",0)
	mode = "ready"
	camera_update(1,true)
	set_game_pause(false)
	if start_now: enter_fight()
	sync_hud()

func enter_fight() -> void:
	mode = "fight"
	hint_time = 7.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton: gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton: gamepad = false
	if mode == "ready":
		if event.is_action_pressed("enter_game") or event.is_action_pressed("strike"):
			enter_fight()
		return
	if mode == "death" or mode == "victory":
		if event.is_action_pressed("retry") or event.is_action_pressed("enter_game"): reset_encounter(true)
		return
	if event.is_action_pressed("pause_game") or (mode == "paused" and event.is_action_pressed("enter_game")):
		set_game_pause(mode == "fight")
		return
	if mode != "fight": return
	if event.is_action_pressed("lock"): lock_on = not lock_on
	if event.is_action_pressed("overlay"): hud.enabled = not hud.enabled
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if not lock_on: yaw -= event.relative.x * 0.0033
		pitch = clampf(pitch + event.relative.y * 0.0026, -0.16, 0.91)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = clampf(zoom - 0.4, 3.5, 8.5)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = clampf(zoom + 0.4, 3.5, 8.5)
	if event.is_action_pressed("roll"): begin_roll()
	elif event.is_action_pressed("strike"): begin_strike()

func set_game_pause(value: bool) -> void:
	for node: Node in [boss,fighter,lightning]: node.set_process(not value)
	if value:
		mode = "paused"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif mode == "paused":
		mode = "fight"
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "fight":
		set_game_pause(true)

func _physics_process(dt: float) -> void:
	if mode == "fight":
		hit_cooldown = maxf(0, hit_cooldown - dt)
		hint_time = maxf(0, hint_time-dt)
		var stick := right_stick()
		if not lock_on: yaw -= stick.x * dt * 2.6
		pitch = clampf(pitch + stick.y * dt * 1.65,-0.16,0.91)
		lightning.advance(dt)
		update_player(dt)
		if mode == "fight": update_boss(dt)
		camera_update(dt)
	elif mode in ["death","victory"]:
		ending_time += dt
		if mode == "death": fighter.set_motion(0,"death",clampf(ending_time/1.2,0,1))
		if mode == "victory": boss.set_action("death",clampf(ending_time/2.4,0,1))
	shake = maxf(0,shake - dt*0.52)
	hurt_flash = maxf(0,hurt_flash-dt*0.62)
	sync_hud()

func stick_axis(horizontal: JoyAxis, vertical: JoyAxis) -> Vector2:
	var pads := Input.get_connected_joypads()
	if pads.is_empty(): return Vector2.ZERO
	var v := Vector2(Input.get_joy_axis(pads[0],horizontal),Input.get_joy_axis(pads[0],vertical))
	return v.limit_length(1.0) * inverse_lerp(0.18,1.0,minf(v.length(),1.0)) if v.length() > 0.18 else Vector2.ZERO

func right_stick() -> Vector2:
	return stick_axis(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)

func move_direction() -> Vector3:
	var input := Input.get_vector("move_left","move_right","move_up","move_down") + stick_axis(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	return Vector3(input.x,0,input.y).limit_length(1.0).rotated(Vector3.UP,yaw)

func face(v: Vector3) -> float:
	return atan2(-v.x,-v.z)

func begin_roll() -> void:
	if player_action != "idle" or stamina < 22: return
	evasion = move_direction()
	if evasion.length_squared() < 0.04: evasion = -player.basis.z
	evasion = evasion.normalized()
	player.rotation.y = face(evasion)
	stamina -= 22
	player_action = "roll"
	action_time = 0
	play_sound("swish",-8,0.78)

func begin_strike() -> void:
	if player_action != "idle" or stamina < 15: return
	stamina -= 15
	player_action = "attack"
	action_time = 0
	strike_applied = false
	attack_direction = -player.basis.z
	if lock_on:
		attack_direction = (boss.position - player.position).slide(Vector3.UP).normalized()
		player.rotation.y = face(attack_direction)
	play_sound("swish",-5,1.15)

func update_player(dt: float) -> void:
	action_time += dt
	var move := move_direction()
	var planar := Vector3.ZERO
	var anim := player_action
	var progress := 0.0
	match player_action:
		"roll":
			progress = minf(1,action_time/DODGE_TIME)
			planar = evasion * (4.0+6.9*sin(progress*PI))
			if progress >= 1: player_action = "idle"
		"attack":
			progress = minf(1,action_time/ATTACK_TIME)
			planar = attack_direction * 2.0 * maxf(0,1.0-progress*2.0)
			if not strike_applied and progress >= 0.42:
				strike_applied = true
				try_hit_boss()
			if mode == "victory":
				anim = "idle"
				progress = 0.0
			if progress >= 1: player_action = "idle"
		"hit":
			progress = minf(1,action_time/HURT_TIME)
			if progress >= 1: player_action = "idle"
		_:
			stamina = minf(100,stamina + 24.0*dt)
			planar = move * WALK
			if move.length_squared() > 0.01:
				player.rotation.y = lerp_angle(player.rotation.y,face(move),1-exp(-18.0*dt))
				anim = "move"
	player.velocity = Vector3(planar.x, -1.8, planar.z)
	player.move_and_slide()
	var p := player.position
	p.y = 0.0
	var flat := Vector2(p.x,p.z).limit_length(32.0)
	player.position = Vector3(flat.x,0,flat.y)
	resolve_body()
	fighter.set_motion(move.length() if anim == "move" else 0.0,anim,progress)

func resolve_body() -> void:
	var p := boss.to_local(player.position)
	var flat := Vector2(p.x,p.z)
	for proxy: Vector3 in BODY:
		var center := Vector2(proxy.x,proxy.y)
		var out := flat-center
		var safe_radius := proxy.z + 0.36
		if out.length_squared() < safe_radius*safe_radius:
			if out.is_zero_approx(): out = Vector2(0,-1)
			flat = center + out.normalized()*safe_radius
	player.position = boss.to_global(Vector3(flat.x,0,flat.y))

func try_hit_boss() -> void:
	# Sample the sword swing along its forward arc, against the same body used for movement.
	var local_p := boss.to_local(player.position)
	var local_dir := boss.basis.inverse() * attack_direction
	var from := Vector2(local_p.x,local_p.z)
	var direction := Vector2(local_dir.x,local_dir.z).normalized()
	for proxy: Vector3 in BODY:
		var center := Vector2(proxy.x,proxy.y)
		var proj := clampf((center-from).dot(direction),0.42,2.3)
		if (from + direction*proj).distance_to(center) <= proxy.z + 0.40:
			boss_health = maxf(0,boss_health-15)
			shake = 0.085
			play_sound("steel",-4,randf_range(0.86,1.1))
			if boss_health <= 0:
				end_fight(true)
			elif boss_action == "idle" and int(boss_health)%45 == 0:
				begin_boss("stagger",0.66)
			return

func begin_boss(action: String, duration: float) -> void:
	boss_action = action
	boss_duration = duration
	boss_time = 0
	special_applied = false
	target_marked = false

func update_boss(dt: float) -> void:
	var toward := (player.position-boss.position).slide(Vector3.UP)
	if boss_action == "idle":
		boss.rotation.y = rotate_toward(boss.rotation.y,face(toward),dt*0.72)
		boss.set_action("idle",0)
		boss_delay -= dt
		if boss_delay <= 0.0:
			if not first_attack and next_swipe and toward.length() < 8.6:
				begin_boss("swipe",1.95)
				next_swipe = false
			else:
				begin_boss("lightning",2.8)
				next_swipe = true
			first_attack = false
		return
	boss_time += dt
	var t := clampf(boss_time/boss_duration,0,1)
	boss.set_action(boss_action,t)
	if boss_action == "lightning":
		if not target_marked and t >= 0.22:
			target_marked = true
			lightning.mark(player.position,boss_duration*0.38)
			play_sound("warning",-7)
		if not special_applied and t >= 0.60:
			special_applied = true
			play_sound("thunder",-2)
			var distance := player.position.distance_to(lightning.position)
			shake = maxf(shake, 0.22*clampf(1.0-distance/15.0,0.05,1))
			if distance <= Lightning.RADIUS + 0.12: damage_player(29)
	elif boss_action == "swipe" and t >= 0.39 and t <= 0.65:
		if not target_marked:
			target_marked = true
			play_sound("swish",-3,0.62)
		var claw: Vector3 = boss.get_strike_origin()
		var foot_distance := Vector2(claw.x-player.position.x,claw.z-player.position.z).length()
		if not special_applied and foot_distance < 2.25 and claw.y < 4.0:
			if damage_player(22): special_applied = true
	if t >= 1.0:
		boss_action = "idle"
		boss_delay = 0.72 if toward.length() < 8.6 else 0.9

func damage_player(amount: float) -> bool:
	if mode != "fight" or hit_cooldown > 0: return false
	var roll_fraction := action_time/DODGE_TIME
	if player_action == "roll" and roll_fraction >= 0.075 and roll_fraction <= 0.72: return false
	health = maxf(0,health-amount)
	hit_cooldown = 0.58
	hurt_flash = 0.2
	shake = 0.24
	play_sound("hurt",-3)
	player_action = "hit"
	action_time = 0
	if health <= 0: end_fight(false)
	return true

func end_fight(won: bool) -> void:
	mode = "victory" if won else "death"
	ending_time = 0
	lightning.reset()
	if won:
		player_action = "idle"
		fighter.set_motion(0,"idle",0)
	else: boss.set_action("idle",0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func camera_update(dt: float, snap := false) -> void:
	if lock_on:
		var target_yaw := face(boss.position-player.position)
		yaw = lerp_angle(yaw,target_yaw,1-exp(-5.6*dt))
	var pivot := player.position + Vector3.UP*2.32 + Vector3.RIGHT.rotated(Vector3.UP,yaw)*0.54
	var back := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	var target_pos := pivot + back*zoom
	var flat := Vector2(target_pos.x,target_pos.z).limit_length(33.2)
	target_pos.x = flat.x
	target_pos.z = flat.y
	target_pos.y = maxf(0.48,target_pos.y)
	var look := pivot - back*4.1
	if lock_on:
		var close := clampf(1.0-player.position.distance_to(boss.position)/16.0,0,1)
		look.y += 0.75+close*1.8
	var amount := 1.0 if snap else 1.0-exp(-17.0*dt)
	camera.position = clear_camera_arm(pivot,camera.position.lerp(target_pos,amount))
	if camera.position.distance_squared_to(look)>0.05: camera.look_at(look,Vector3.UP)
	camera.h_offset = randf_range(-1,1)*shake*0.36
	camera.v_offset = randf_range(-1,1)*shake*0.25

# Shorten the camera arm when the player orbits into the dragon at melee range.
func clear_camera_arm(pivot: Vector3, desired: Vector3) -> Vector3:
	var ray := pivot.direction_to(desired)
	var reach := pivot.distance_to(desired)
	for center: Vector3 in [Vector3(0,3.20,-1.15),Vector3(0,3.05,1.45)]:
		var offset := pivot - boss.to_global(center)
		var radius := 2.25
		var projection := offset.dot(ray)
		var d := projection*projection - (offset.length_squared()-radius*radius)
		if d > 0:
			var entry := -projection - sqrt(d)
			if entry >= 0 and entry < reach:
				reach = maxf(0.48,entry-0.14)
	return pivot+ray*reach

func play_sound(id: String, volume: float, rate := 1.0) -> void:
	if DisplayServer.get_name() == "headless": return
	var sound := AudioStreamPlayer.new()
	sound.stream = SOUNDS[id]
	sound.volume_db = volume
	sound.pitch_scale = rate
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func sync_hud() -> void:
	hud.mode = mode
	hud.health = health/PLAYER_MAX
	hud.boss_health = boss_health/BOSS_MAX
	hud.stamina = stamina/100
	hud.locked_on = lock_on
	hud.hurt = hurt_flash
	hud.gamepad = gamepad or (mode == "ready" and not Input.get_connected_joypads().is_empty())
	hud.hints = hint_time
	hud.queue_redraw()
