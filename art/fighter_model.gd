extends Node3D

const FIGHTER := preload("res://art/fighter/ash_warden.glb")

var _speed := 0.0
var _target_speed := 0.0
var _action := "idle"
var _progress := 0.0
var _clock := 0.0
var _stride := 0.0
var _attack_side := 1.0
var _model: Node3D
var _pelvis: Node3D
var _chest: Node3D
var _head: Node3D
var _mantle: MeshInstance3D
var _shoulders: Array[Node3D] = []
var _elbows: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _hips: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _feet: Array[Node3D] = []


func _ready() -> void:
	_model = FIGHTER.instantiate()
	add_child(_model)
	_pelvis = _model.find_child("Pelvis", true, false)
	_chest = _model.find_child("Chest", true, false)
	_head = _model.find_child("Helm", true, false)
	_mantle = _model.find_child("Mantle", true, false)
	for side in ["L", "R"]:
		_shoulders.append(_model.find_child("Shoulder" + side, true, false))
		_elbows.append(_model.find_child("Elbow" + side, true, false))
		_hands.append(_model.find_child("Hand" + side, true, false))
		_hips.append(_model.find_child("Hip" + side, true, false))
		_knees.append(_model.find_child("Knee" + side, true, false))
		_feet.append(_model.find_child("Foot" + side, true, false))
	_animate()


func set_motion(speed_fraction: float, action: String, progress: float) -> void:
	_target_speed = clampf(speed_fraction, 0.0, 1.0)
	if action == "attack" and (_action != "attack" or progress + 0.15 < _progress):
		_attack_side = -_attack_side
	_action = action
	_progress = clampf(progress, 0.0, 1.0)


func _process(delta: float) -> void:
	_clock += delta
	_speed = lerpf(_speed, _target_speed, 1.0 - exp(-11.0 * delta))
	_stride += delta * lerpf(4.0, 10.5, _speed)
	_animate()


func _animate() -> void:
	var roll := _progress if _action == "roll" else 0.0
	var tuck := sin(PI * roll)
	var fall := smoothstep(0.0, 0.82, _progress) if _action == "death" else 0.0
	var recoil := sin(PI * _progress) if _action == "hit" else 0.0
	var attack := _action == "attack"
	var windup := 0.0
	var slash := 0.0
	if attack:
		windup = smoothstep(0.0, 0.29, _progress) * (1.0 - smoothstep(0.29, 0.49, _progress))
		slash = smoothstep(0.29, 0.52, _progress) * (1.0 - smoothstep(0.65, 1.0, _progress))
	var gait := _speed * (1.0 - tuck) * (1.0 - fall)
	var step_wave := sin(_stride)
	var breath := sin(_clock * 1.85)
	# The roll turns about the center of mass. The capsule remains with the controller.
	_pelvis.position = Vector3(
		step_wave * gait * 0.018,
		0.905 + breath * 0.005 - absf(step_wave) * gait * 0.040 - 0.20 * pow(sin(TAU * roll), 2) + 0.065 * tuck - fall * 0.70,
		0.0
	)
	_pelvis.rotation = Vector3(-TAU * roll + fall * 1.39, 0.06 * step_wave * gait, -fall * 0.29)
	_chest.rotation = Vector3(
		-0.075 - gait * 0.15 - tuck * 0.55 + recoil * 0.35 - fall * 0.11,
		0.065 - 0.13 * step_wave * gait + (windup * 0.78 - slash * 0.89) * _attack_side,
		slash * _attack_side * 0.19
	)
	_head.rotation = Vector3(0.10 + gait * 0.12 + tuck * 0.38, -0.06 + 0.03 * sin(_clock * 0.63) - _chest.rotation.y * 0.4, recoil * 0.18)
	_mantle.set_blend_shape_value(0, 0.46 + 0.42 * sin(_clock * 1.33) + 0.08 * gait * step_wave)
	_mantle.set_blend_shape_value(1, clampf(gait * 0.78 + tuck * 0.98, 0.0, 1.0))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var step_signed := step_wave * side
		var knee_bend := 0.15 + (0.30 - 0.67 * step_signed) * gait + tuck * 1.44 + fall * 0.31
		knee_bend = maxf(0.06, knee_bend)
		_hips[i].rotation = Vector3(0.05 + side * 0.12 + 0.75 * step_signed * gait + tuck * 1.35 + fall * side * 0.17, side * 0.045, side * (0.057 + fall * 0.12))
		_knees[i].rotation = Vector3(-knee_bend, 0, 0)
		_feet[i].rotation.x = knee_bend * 0.44 - 0.31 * step_signed * gait + tuck * 0.24
		var leading := 1.0 if side == _attack_side else 0.23
		_shoulders[i].rotation = Vector3(
			0.01 - side * 0.09 - step_signed * 0.43 * gait + tuck * 0.66 + windup * 1.49 * leading + slash * 0.58 * leading + recoil * 0.15,
			-side * windup * 0.59 * leading + side * slash * 1.42 * leading,
			side * (0.16 + windup * leading * 0.80 + recoil * 0.18 + fall * 0.54)
		)
		_elbows[i].rotation = Vector3(0.30 - side * 0.13 + gait * 0.16 + tuck * 1.06 + windup * 0.61 * leading - slash * 0.21 * leading, side * .08, 0)
		_hands[i].rotation = Vector3(
			0.18 + side * 0.16 + windup * 0.76 * leading - slash * 0.34 * leading,
			-side * (0.60 + windup * 0.32 * leading - slash * 0.48 * leading),
			side * (0.61 + slash * 0.54 * leading)
		)
