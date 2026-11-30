extends Node3D
## Original two-headed boss. +Y is up, local -Z faces the player.

const WYRM := preload("res://art/dragon/ash_wyrm.glb")
const HIDE := preload("res://art/dragon/hide.gdshader")

const SAIL := preload("res://art/dragon/wing.gdshader")

var _chest: Node3D
var _claw: Node3D
var _claw_tip: Node3D
var _tail: Node3D
var _tail_tip: Node3D
var _necks: Array[Node3D] = []
var _arches: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _jaws: Array[Node3D] = []
var _wings: Array[Node3D] = []
var _base_height := 0.0
var _clock := 0.0
var _action := "idle"
var _phase := 0.0


func _ready() -> void:
	var rig: Node3D = WYRM.instantiate()
	add_child(rig)
	_chest = rig.find_child("Chest", true, false)
	_claw = rig.find_child("ArmR", true, false)
	_claw_tip = rig.find_child("StrikeTip", true, false)
	_tail = rig.find_child("TailBase", true, false)
	_tail_tip = rig.find_child("TailTip", true, false)
	_base_height = _chest.position.y
	for side in ["L", "R"]:
		_necks.append(rig.find_child("NeckBase" + side, true, false))
		_arches.append(rig.find_child("NeckArch" + side, true, false))
		_heads.append(rig.find_child("Skull" + side, true, false))
		_jaws.append(rig.find_child("Jaw" + side, true, false))
		_wings.append(rig.find_child("Wing" + side, true, false))
	var hide := ShaderMaterial.new()
	hide.shader = HIDE
	var sail := ShaderMaterial.new()
	sail.shader = SAIL
	for child in rig.find_children("*", "MeshInstance3D", true, false):
		var surface := child as MeshInstance3D
		for index in surface.mesh.get_surface_count():
			var material := surface.mesh.surface_get_material(index)
			if material and material.resource_name == "Scale":
				surface.set_surface_override_material(index, hide)
			elif material and material.resource_name == "Sail":
				surface.set_surface_override_material(index, sail)


func set_action(action: String, progress: float) -> void:
	_action = action
	_phase = clampf(progress, 0.0, 1.0)


func get_strike_origin() -> Vector3:
	if not _claw_tip:
		return to_global(Vector3(3.6, 0.4, -4.5))
	return _claw_tip.global_position


func _process(delta: float) -> void:
	_clock += delta
	var charge := 0.0
	var recoil := 0.0
	var windup := 0.0
	var sweep := 0.0
	var collapse := 0.0
	match _action:
		"lightning":
			charge = smoothstep(0.0, 0.46, _phase) * (1.0 - smoothstep(0.62, 0.81, _phase))
			recoil = sin(PI * smoothstep(0.57, 0.93, _phase))
		"swipe":
			windup = smoothstep(0.0, 0.40, _phase) * (1.0 - smoothstep(0.42, 0.57, _phase))
			sweep = smoothstep(0.40, 0.59, _phase) * (1.0 - smoothstep(0.65, 1.0, _phase))
		"stagger":
			recoil = sin(PI * _phase)
		"death":
			collapse = smoothstep(0.0, 0.91, _phase)
	var rest := 1.0 - collapse
	var breath := sin(_clock * 1.14) * rest
	_chest.position.y = _base_height + 0.07 * breath + 0.14 * charge - 1.28 * collapse
	_chest.rotation = Vector3(-0.025 * charge + 0.06 * recoil, -0.13 * windup + 0.16 * sweep, -0.13 * collapse)
	_tail.rotation.y = (0.06 * sin(_clock * 0.68) + 0.08 * windup) * rest
	_tail_tip.rotation.y = 0.14 * sin(_clock * 0.70 - 1.2) * rest
	_claw.rotation = Vector3(0.72 * windup + 0.27 * sweep, -0.88 * windup + 1.12 * sweep, 0.25 * windup)
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var sway := sin(_clock * (0.60 + 0.08 * i) + i * 2.64) * rest
		_necks[i].rotation = Vector3(0.026 * breath - 0.16 * charge + 0.11 * recoil - 0.68 * collapse,
			0.055 * sway + side * 0.11 * charge, side * (0.035 * sway + 0.06 * charge - 0.20 * collapse))
		_arches[i].rotation = Vector3(0.055 * sway + 0.26 * charge - 0.22 * recoil - 0.52 * collapse,
			-0.064 * sway + side * 0.06 * sweep, side * 0.07 * breath)
		_heads[i].rotation = Vector3(-0.04 + 0.042 * sway + 0.25 * charge - 0.22 * recoil,
			-side * (0.32 if i == 0 else 0.23) + sway * 0.115, -side * (0.06 + sway * 0.04))
		_jaws[i].rotation.x = -0.07 - (0.03 + breath * 0.02) * rest - 0.41 * charge - 0.10 * windup - 0.17 * recoil
		var folded := 0.25 if i == 1 else 0.13
		_wings[i].rotation = Vector3(0.032 * sway, -side * (folded * (1.0 - charge) + 0.032 * sway),
			side * (-0.10 + 0.027 * breath + 0.21 * charge + 0.065 * windup - 0.23 * collapse))
