extends SceneTree

var game
var held := {}
var hits := 0
var rolls := 0
var swings := 0
var min_range := INF
var max_range := 0.0

func _initialize() -> void:
	run.call_deferred()

func key(code: Key, down: bool) -> void:
	if held.get(code, false) == down: return
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	held[code] = down

func tap(code: Key) -> void:
	key(code, true)
	key(code, false)

func run() -> void:
	game = load("res://game/encounter.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	print("SPAWN position=", game.player.position, " boss=", game.boss.position, " mode=", game.mode)
	tap(KEY_ENTER)
	await physics_frame
	tap(KEY_Q)
	var last_hp: float = game.health
	var last_boss_hp: float = game.boss_health
	var last_boss_action := ""
	var dodge_used := false
	for frame in 4200:
		await physics_frame
		if game.mode != "fight":
			if game.boss_health != last_boss_hp: hits += 1
			print("END mode=%s elapsed=%.2fs HP=%.0f/100 boss=%.0f/150 attack_inputs=%d hits=%d rolls=%d hit center distance=%.2f–%.2fm" % [game.mode,frame/60., game.health,game.boss_health,swings,hits,rolls,min_range,max_range])
			var result := 0 if game.mode == "victory" and rolls > 0 else 1
			game.queue_free()
			game = null
			for f in 12: await process_frame
			quit(result)
			return
		var distance: float = game.boss.position.distance_to(game.player.position)
		if game.boss_health != last_boss_hp:
			min_range=minf(distance,min_range); max_range=maxf(distance,max_range)
			hits += 1
			print("HIT #%d at %.2fs distance %.2fm target_hp=%.0f action_t=%.3fs" % [hits,frame/60.,distance,game.boss_health,game.action_time])
			last_boss_hp = game.boss_health
		if game.health != last_hp:
			print("HURT %.2fs hp %.0f attack %s" % [frame/60.,game.health,game.boss_action])
			last_hp = game.health
		if game.boss_action != last_boss_action:
			last_boss_action = game.boss_action
			dodge_used=false
		var dangerous_lightning: bool = game.boss_action == "lightning" and game.target_marked and not game.special_applied and game.player.position.distance_to(game.lightning.position) < 3
		var threat_time: float = game.boss_time / maxf(.001,game.boss_duration)
		key(KEY_W,distance > 4.95)
		if dangerous_lightning and threat_time >= .50 and not dodge_used and game.player_action == "idle" and game.stamina >= 22:
			key(KEY_W,false)
			key(KEY_D,true)
			tap(KEY_SPACE)
			dodge_used = true
			rolls += 1
			print("ROLL at %.2fs lightning_fraction %.2f hp=%.0f" % [frame/60.,threat_time,game.health])
			key(KEY_D,false)
		elif distance <= 5.65 and game.player_action == "idle" and game.stamina >= 40:
			if not (game.boss_action == "lightning" and threat_time > .22 and threat_time < .62):
				tap(KEY_J)
				swings += 1
		if frame%600 == 0:
			print("STATUS t=%.0fs distance=%.1f mode=%s lock=%s" % [frame/60.,distance,game.mode,game.lock_on])
	print("Timed out ",game.mode,game.boss_health,game.player.position)
	quit(1)
