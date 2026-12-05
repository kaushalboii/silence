extends AbyssalCreature
class_name KrakenTentacle

const TENTACLE_GLB := preload("res://assets/models/kraken_tentacle.glb")
const TEX_ALBEDO := preload("res://assets/textures/kraken_tentacle_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/kraken_tentacle_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/kraken_tentacle_roughness.png")


var _skeleton: Skeleton3D
var _spine_bone_indices: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_init_creature(
		TENTACLE_GLB,
		"Idle",
		"Slam",
		"Hit",
		1.45,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		3.8,
		Color(0.80, 0.34, 0.56),
		0.72,
		2.4
	)
	set_surface_style(1.35, 0.65, 0.52, 11.0, 0.42, 0.94, 0.90, 0.84, 0.0)
	if _anim_player != null:
		for one_shot in ["Rise", "Slam", "Hit", "Retreat"]:
			if _anim_player.has_animation(one_shot):
				_anim_player.get_animation(one_shot).loop_mode = Animation.LOOP_NONE
	if _model_root != null:
		var skels := _model_root.find_children("", "Skeleton3D", true, false)
		if not skels.is_empty():
			_skeleton = skels[0] as Skeleton3D
			for b_name in ["Tentacle_05", "Tentacle_06", "Tentacle_07", "Tentacle_08", "Tentacle_09", "Tentacle_10", "Tentacle_11", "Tentacle_12", "Tentacle_13", "Tentacle_14"]:
				var idx := _skeleton.find_bone(b_name)
				if idx != -1:
					_spine_bone_indices.append(idx)


func get_waterline_surface_pos() -> Variant:
	if _skeleton == null or _spine_bone_indices.is_empty() or not is_inside_tree():
		return null
	var xf := _skeleton.global_transform
	var prev_p := xf * _skeleton.get_bone_global_pose(_spine_bone_indices[0]).origin
	for i in range(1, _spine_bone_indices.size()):
		var cur_p := xf * _skeleton.get_bone_global_pose(_spine_bone_indices[i]).origin
		if (prev_p.y <= 0.0 and cur_p.y >= 0.0) or (prev_p.y >= 0.0 and cur_p.y <= 0.0):
			var dy := cur_p.y - prev_p.y
			var t := clampf(-prev_p.y / dy, 0.0, 1.0) if absf(dy) > 0.0001 else 0.5
			var hit := prev_p.lerp(cur_p, t)
			return Vector3(hit.x, 0.0, hit.z)
		prev_p = cur_p
	if prev_p.y > -2.5:
		return Vector3(prev_p.x, 0.0, prev_p.z)
	return null


func play_idle() -> void:
	play_primary()


func play_slam() -> void:
	play_secondary()


func play_rise() -> void:
	_current_anim = "Rise"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Rise"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Rise", 0.06)
	animation_state_changed.emit("Rise")


func play_retreat() -> void:
	_current_anim = "Retreat"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Retreat"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Retreat", 0.08)
	animation_state_changed.emit("Retreat")


func play_thrash() -> void:
	_current_anim = "Thrash"
	_surge_timer = 0.0
	if _anim_player != null:
		_anim_player.speed_scale = _base_anim_speed * 2.35
		if _anim_player.has_animation("Hit"):
			_anim_player.stop()
			_anim_player.play("Hit", 0.03)
		elif _anim_player.has_animation("Slam"):
			_anim_player.stop()
			_anim_player.play("Slam", 0.03)
	animation_state_changed.emit("Thrash")


func _on_animation_finished(anim_name: StringName) -> void:
	var s := String(anim_name)
	if _current_anim == "Thrash" and _anim_player != null:
		var next_anim := "Slam" if s == "Hit" and _anim_player.has_animation("Slam") else ("Hit" if _anim_player.has_animation("Hit") else s)
		_anim_player.speed_scale = _base_anim_speed * 2.35
		_anim_player.play(next_anim, 0.03)
		return
	if s == "Rise" or s == "Slam" or s == "Hit":
		play_primary()
