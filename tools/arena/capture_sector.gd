extends SceneTree

## Run with --disable-render-loop --fixed-fps 30 --script <this file>
## -- <frame directory> <shared-bolt.bin>. Use the same bolt file for both builds.
## A synchronous draw at each physics tick avoids dropped or duplicated frames
## when a desktop compositor throttles an offscreen capture window.
const FPS := 30
const FRAMES := 300
const MARK_FRAME := 114
const IMPACT_DELAY := 1.30
const STRIKE := Vector3(19.4,0,-10.0)
const OUTWARD := Vector3(0.8,0,-0.6)
const TANGENT := Vector3(0.6,0,0.8)

var game
var driver: Walker
var trace: FileAccess
var recorded_branches: Array[PackedVector3Array]
var output: String

func _initialize() -> void:
	Engine.physics_ticks_per_second = FPS
	call_deferred("start")

func start() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		printerr("Expected output directory and shared-bolt.bin after --")
		quit(2)
		return
	output = args[0]
	trace = FileAccess.open(output.path_join("trace.csv"), FileAccess.WRITE)
	if trace == null:
		printerr("Cannot write trace ", args[0])
		quit(2)
		return
	var bolt_file := FileAccess.open(args[1],FileAccess.READ)
	if bolt_file == null:
		printerr("Cannot read the recorded game lightning geometry ",args[1])
		quit(2)
		return
	recorded_branches.assign(bolt_file.get_var())
	bolt_file.close()
	trace.store_line("frame,player_x,player_z,camera_x,camera_y,camera_z,lightning_time")
	game = load("res://game/encounter.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.fighter.set_process(false)
	game.wind.stop()
	game.hud.hide()
	game.boss.hide()
	var distant := game.find_child("Lightning beyond the ring",true,false) as Node
	if distant:
		distant.set_process(false)
	game.player.position = Vector3(8.0,0,-12.8)
	game.player.rotation.y = game.face(OUTWARD)
	game.yaw = -0.98
	game.pitch = 0.061
	game.zoom = 5.3
	game.camera_update(1.0,true)
	driver = Walker.new()
	driver.capture = self
	root.add_child(driver)

class Walker extends Node:
	var capture
	var frame := 0

	func _physics_process(delta: float) -> void:
		if frame == FRAMES:
			set_physics_process(false)
			capture.finish()
			return
		capture.step(frame,delta)
		frame += 1

func step(frame: int, dt: float) -> void:
	var t := float(frame)/FPS
	# A partial stick deflection on the original movement controller doubles as
	# a repeatable tracking shot. The fighter moves across the carved rings.
	var forward := 0.73 + 0.29*cos(t*0.61)
	var side := 1.42 + 0.28*sin(t*0.52)
	var speed := (OUTWARD*forward + TANGENT*side) * smoothstep(0.0,1.0,t) * (1.0-smoothstep(8.3,9.7,t))
	game.yaw = -0.98 + 0.026*sin(t*0.55)
	var local := speed.rotated(Vector3.UP, -game.yaw)
	var stick := Vector2(local.x,local.z)
	if stick.length() > 0.001:
		var deadzone := InputMap.action_get_deadzone("move_right")
		stick = stick.normalized() * lerpf(deadzone,1.0,stick.length()/game.WALK)
	Input.action_press("move_left",maxf(0,-stick.x))
	Input.action_press("move_right",maxf(0,stick.x))
	Input.action_press("move_up",maxf(0,-stick.y))
	Input.action_press("move_down",maxf(0,stick.y))
	game.update_player(dt)
	game.camera_update(dt)
	game.fighter._process(dt)

	if frame == MARK_FRAME:
		game.lightning.mark(STRIKE,IMPACT_DELAY)
		# Replay a branch sample recorded from the original game effect, so
		# noise from a new random arc cannot mask the material comparison.
		game.lightning.branches.assign(recorded_branches)
	elif game.lightning.timer >= 0.0:
		var previous: float = game.lightning.timer
		game.lightning.advance(dt)
		if previous < IMPACT_DELAY and game.lightning.timer >= IMPACT_DELAY:
			print("Strike frame ",frame," at ",STRIKE,"; player ",game.player.position)
	var c: Vector3 = game.camera.global_position
	var p: Vector3 = game.player.position
	trace.store_line("%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f" % [frame,p.x,p.z,c.x,c.y,c.z,game.lightning.timer])

	RenderingServer.force_draw(false,dt)
	var path := output.path_join("walk-%03d.jpg" % frame)
	var error := root.get_texture().get_image().save_jpg(path,0.97)
	if error != OK:
		printerr("Could not save frame ",frame," / ",error)
		quit(1)

func finish() -> void:
	trace.flush()
	trace.close()
	game.wind.stop()
	print("Captured ",FRAMES," frames at ",FPS," fps")
	quit()
