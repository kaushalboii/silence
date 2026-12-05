extends Node3D
class_name KrakenTentacleBoss

signal weak_point_burned(wp_index: int, world_pos: Vector3)
signal tentacle_severed(world_pos: Vector3)
signal strike_impacted()
signal thrash_spray(world_pos: Vector3)
signal ink_swirl(surface_pos: Vector3, deep_pos: Vector3)

enum State { DORMANT, RISING, WINDING, STRIKING, RETREATING, SUBMERGED_WAIT, SEVERED_THRASH, SEVERED_SINK }
enum WeakKind { UNDERWATER, WATERLINE, AIR }

const TENTACLE_SCRIPT := preload("res://scripts/boss/kraken_tentacle.gd")

const RISE_DURATION := 1.5
const STRIKE_DURATION := 1.0
const RETREAT_DURATION := 1.25
const SUBMERGED_WAIT_DURATION := 1.6
const SEVERED_THRASH_DURATION := 0.95
const SEVERED_SINK_DURATION := 1.70
const WEAK_POINT_HP := 1.6
const WEAK_POINT_HIT_RADIUS := 0.95

var state: State = State.DORMANT
var finished: bool = false
var permanently_severed: bool = false
var side_sign: float = 1.0
var windup_duration: float = 24.0
var wind_remaining: float = 24.0

var _initial_wind: float = 24.0
var _used_initial_wind: bool = false
var _age: float = 0.0
var _phase: float = 0.0
var _state_timer: float = 0.0
var _strike_hit_sent: bool = false
var _red_blend: float = 0.0
var _hit_anim_cooldown: float = 0.0
var _thrash_fx_accum: float = 0.0
var _ink_fx_accum: float = 0.0
var _hit_flash: float = 0.0
var _hit_flash_spike: float = 0.0
var _was_any_burning: bool = false

var _model: KrakenTentacle
var _skeleton: Skeleton3D
var _base_model_pos: Vector3 = Vector3(0.0, -17.5, 0.0)
var _base_rot_y: float = 0.0
var _base_anim_speed: float = 1.0
var _weak_points: Array[Dictionary] = []


func setup_at(
	p_pos: Vector3,
	p_windup_duration: float,
	p_initial_wind: float = -1.0,
	p_idle_speed: float = 1.0,
	start_dormant: bool = true
) -> void:
	side_sign = 1.0 if p_pos.x >= 0.0 else -1.0
	windup_duration = p_windup_duration
	_initial_wind = p_initial_wind if p_initial_wind > 0.0 else p_windup_duration
	wind_remaining = _initial_wind
	_used_initial_wind = false
	_base_anim_speed = p_idle_speed
	_phase = randf_range(0.0, TAU)
	global_position = Vector3(p_pos.x, 0.0, p_pos.z)
	_base_rot_y = atan2(-p_pos.x, -p_pos.z)
	_build_tentacle()
	if _model != null:
		_model.set_base_anim_speed(_base_anim_speed)
	if start_dormant:
		state = State.DORMANT
		visible = false
	else:
		state = State.RISING
		visible = true
		if _model != null:
			_model.play_rise()
	_state_timer = 0.0


func begin_rise() -> void:
	if state != State.DORMANT or permanently_severed or finished:
		return
	state = State.RISING
	_state_timer = 0.0
	visible = true
	if _model != null:
		_model.position = _base_model_pos
		_model.rotation = Vector3(0.0, _base_rot_y, 0.0)
		_model.set_horizon_alpha(1.0)
		_model.play_rise()


func set_prewarm_pose(side_t: float) -> void:
	state = State.WINDING
	visible = true
	_state_timer = 0.0
	wind_remaining = windup_duration * 0.5
	if _model != null:
		_model.play_idle()
	_update_weak_point_visuals(0.0, side_t)


func retreat_on_defeat() -> void:
	if finished or permanently_severed or state == State.DORMANT:
		visible = false
		finished = true
		return
	if state == State.RETREATING or state == State.SUBMERGED_WAIT:
		return
	state = State.RETREATING
	_state_timer = 0.0
	if _model != null:
		_model.play_retreat()


func is_severed() -> bool:
	return permanently_severed or state == State.SEVERED_THRASH or state == State.SEVERED_SINK or finished


func is_attacking_visible() -> bool:
	return visible and not finished and not permanently_severed and state != State.DORMANT and state != State.SUBMERGED_WAIT


func get_wake_strength() -> float:
	if finished or not visible:
		return 0.0
	match state:
		State.DORMANT, State.SUBMERGED_WAIT:
			return 0.0
		State.RISING:
			return clampf(_state_timer / RISE_DURATION, 0.2, 1.0)
		State.WINDING, State.STRIKING:
			return 1.0
		State.RETREATING:
			return clampf(1.0 - _state_timer / RETREAT_DURATION, 0.0, 1.0)
		State.SEVERED_THRASH:
			return 1.45
		State.SEVERED_SINK:
			var t := clampf(_state_timer / SEVERED_SINK_DURATION, 0.0, 1.0)
			return 1.25 * (1.0 - t)
		_:
			return 0.0


func get_waterline_surface_pos() -> Vector3:
	if _model != null:
		var wpos: Variant = _model.get_waterline_surface_pos()
		if wpos != null:
			return wpos as Vector3
	return Vector3(global_position.x, 0.0, global_position.z)


func update_tentacle(delta: float, side_t: float) -> void:
	if finished or state == State.DORMANT:
		return
	_age += delta
	_state_timer += delta
	if _hit_anim_cooldown > 0.0:
		_hit_anim_cooldown = maxf(0.0, _hit_anim_cooldown - delta)
	if _hit_flash_spike > 0.0:
		_hit_flash_spike = maxf(0.0, _hit_flash_spike - delta * 6.5)

	var any_burning := false
	for wp in _weak_points:
		if float(wp["tink_cooldown"]) > 0.0:
			wp["tink_cooldown"] = maxf(0.0, float(wp["tink_cooldown"]) - delta)
		if float(wp.get("steam_sfx_cd", 0.0)) > 0.0:
			wp["steam_sfx_cd"] = maxf(0.0, float(wp.get("steam_sfx_cd", 0.0)) - delta)
		if bool(wp["burning"]) and not bool(wp["destroyed"]):
			any_burning = true

	if any_burning and not _was_any_burning:
		_hit_flash_spike = maxf(_hit_flash_spike, 1.55)
	_was_any_burning = any_burning

	if state == State.SEVERED_THRASH:
		var thrash_t := clampf(_state_timer / SEVERED_THRASH_DURATION, 0.0, 1.0)
		var thrash_pulse := pow(0.5 + 0.5 * sin(_age * 28.0 + _phase), 1.6)
		_hit_flash = maxf(_hit_flash_spike, lerpf(0.75, 0.15, thrash_t) * (0.45 + 0.65 * thrash_pulse))
	elif any_burning:
		var sear_pulse := pow(0.5 + 0.5 * sin(_age * 28.0 + _phase), 1.8)
		_hit_flash = maxf(_hit_flash_spike, 0.18 + 0.52 * sear_pulse)
	else:
		_hit_flash = maxf(_hit_flash_spike, move_toward(_hit_flash, 0.0, delta * 9.5))

	if _model != null:
		_model.set_hit_flash(_hit_flash)

	match state:
		State.RISING:
			if _model != null:
				var u := clampf(_state_timer / RISE_DURATION, 0.0, 1.0)
				_model.position.y = lerpf(-26.0, _base_model_pos.y, 1.0 - pow(1.0 - u, 2.2))
			if _state_timer >= RISE_DURATION:
				if _model != null:
					_model.position.y = _base_model_pos.y
				state = State.WINDING
				_state_timer = 0.0
				if not _used_initial_wind:
					_used_initial_wind = true
					wind_remaining = _initial_wind
				else:
					wind_remaining = windup_duration

		State.WINDING:
			wind_remaining = maxf(0.0, wind_remaining - delta)
			if wind_remaining <= 3.0:
				_red_blend = clampf((3.0 - wind_remaining) / 0.55, 0.0, 1.0)
			else:
				_red_blend = 0.0
			if wind_remaining <= 0.0:
				state = State.STRIKING
				_state_timer = 0.0
				_strike_hit_sent = false
				if _model != null:
					_model.play_slam()

		State.STRIKING:
			var t := clampf(_state_timer / STRIKE_DURATION, 0.0, 1.0)
			if t >= 0.54 and not _strike_hit_sent:
				_strike_hit_sent = true
				strike_impacted.emit()
			if t >= 1.0:
				state = State.RETREATING
				_state_timer = 0.0
				if _model != null:
					_model.play_retreat()

		State.RETREATING:
			_red_blend = maxf(0.0, _red_blend - delta * 2.5)
			if _model != null:
				var u := clampf(_state_timer / RETREAT_DURATION, 0.0, 1.0)
				_model.position.y = lerpf(_base_model_pos.y, -31.0, u * u)
			if _state_timer >= RETREAT_DURATION:
				state = State.SUBMERGED_WAIT
				_state_timer = 0.0
				visible = false

		State.SUBMERGED_WAIT:
			if _state_timer >= SUBMERGED_WAIT_DURATION:
				state = State.RISING
				_state_timer = 0.0
				visible = true
				if _model != null:
					_model.position = Vector3(0.0, -26.0, 0.0)
					_model.rotation = Vector3(0.0, _base_rot_y, 0.0)
					_model.set_horizon_alpha(1.0)
					_model.play_rise()

		State.SEVERED_THRASH:
			_red_blend = 0.0
			_thrash_fx_accum += delta * 18.0
			var burst_n := int(_thrash_fx_accum)
			if burst_n > 0:
				_thrash_fx_accum -= float(burst_n)
				var spray_y := randf_range(-1.2, 2.5)
				thrash_spray.emit(global_position + Vector3(0.0, spray_y, 0.0))
			_ink_fx_accum += delta * 6.5
			if _ink_fx_accum >= 1.0:
				_ink_fx_accum -= 1.0
				var surf_p := get_waterline_surface_pos()
				ink_swirl.emit(surf_p + Vector3(0.0, 0.12, 0.0), surf_p + Vector3(0.0, -3.2, 0.0))

			if _state_timer >= SEVERED_THRASH_DURATION:
				state = State.SEVERED_SINK
				_state_timer = 0.0
				_ink_fx_accum = 0.8
				if _model != null:
					_model.play_retreat()

		State.SEVERED_SINK:
			_red_blend = 0.0
			var sink_t := clampf(_state_timer / SEVERED_SINK_DURATION, 0.0, 1.0)
			if _model != null:
				var sink_ease := sink_t * sink_t * (1.85 - 0.85 * sink_t)
				_model.position.y = lerpf(_base_model_pos.y, -36.0, sink_ease)
				_model.position.x = sin(_age * 11.0 + _phase) * 0.45 * (1.0 - sink_t)
				_model.position.z = cos(_age * 9.5 - _phase) * 0.45 * (1.0 - sink_t)
				_model.rotation.y = _base_rot_y + sink_t * 1.15 * side_sign
				_model.rotation.z = sin(_age * 9.0 + _phase) * 0.09 * (1.0 - sink_t)
				_model.rotation.x = 0.0
				var fade_t := 1.0 - clampf((sink_t - 0.68) / 0.32, 0.0, 1.0)
				_model.set_horizon_alpha(fade_t)

			_ink_fx_accum += delta * (10.5 * (1.0 - sink_t * 0.45))
			if _ink_fx_accum >= 1.0:
				_ink_fx_accum -= 1.0
				var deep_y := lerpf(-2.4, -7.2, sink_t)
				var surf_p := get_waterline_surface_pos()
				ink_swirl.emit(surf_p + Vector3(0.0, 0.14, 0.0), surf_p + Vector3(0.0, deep_y, 0.0))

			if sink_t >= 1.0:
				finished = true
				visible = false
				return

	_update_pose_and_shudder()
	_update_weak_point_visuals(delta, side_t)


func is_weak_point_burnable(idx: int, is_side_view: bool) -> bool:
	if state != State.WINDING:
		return false
	if idx < 0 or idx >= _weak_points.size():
		return false
	var wp := _weak_points[idx]
	if bool(wp["destroyed"]):
		return false
	var wkind: WeakKind = wp["kind"]
	if wkind == WeakKind.WATERLINE:
		return not is_side_view
	return is_side_view


func is_weak_point_wrong_view(idx: int, is_side_view: bool) -> bool:
	if state != State.WINDING:
		return false
	if idx < 0 or idx >= _weak_points.size():
		return false
	var wp := _weak_points[idx]
	if bool(wp["destroyed"]):
		return false
	return not is_weak_point_burnable(idx, is_side_view)


func get_weak_point_world_pos(idx: int) -> Vector3:
	var node: Node3D = _weak_points[idx]["node"]
	return node.global_position


func get_weak_point_marker_world_pos(idx: int) -> Vector3:
	return get_weak_point_world_pos(idx) + Vector3(0.0, 0.95, 0.0)


func get_weak_point_deflect_spark_pos(idx: int, is_side_view: bool) -> Vector3:
	var wp := _weak_points[idx]
	var wp_pos := get_weak_point_world_pos(idx)
	var wkind: WeakKind = wp["kind"]
	if wkind == WeakKind.UNDERWATER and not is_side_view:
		return Vector3(wp_pos.x, 0.05, wp_pos.z)
	return wp_pos + Vector3(0.0, 0.05, 0.25)


func step_weak_point_deflection(idx: int, deflected: bool, delta: float) -> Dictionary:
	var wp := _weak_points[idx]
	if not deflected:
		wp["was_deflected"] = false
		wp["spark_accum"] = 0.0
		return {"tink": false, "sparks": 0}

	var tink := false
	if float(wp["tink_cooldown"]) <= 0.0:
		wp["tink_cooldown"] = 0.6
		tink = true

	var sparks := 0
	if not bool(wp["was_deflected"]):
		wp["was_deflected"] = true
		sparks = 3
	else:
		var acc := float(wp["spark_accum"]) + delta * 32.0
		sparks = int(acc)
		wp["spark_accum"] = acc - float(sparks)
	return {"tink": tink, "sparks": sparks}


func get_weak_point_count() -> int:
	return _weak_points.size()


func get_weak_point_hit_radius() -> float:
	return WEAK_POINT_HIT_RADIUS


func is_weak_point_burning(idx: int) -> bool:
	if idx >= 0 and idx < _weak_points.size():
		return bool(_weak_points[idx]["burning"])
	return false


func can_play_steam_sfx(idx: int) -> bool:
	if idx < 0 or idx >= _weak_points.size():
		return false
	var wp := _weak_points[idx]
	if float(wp.get("steam_sfx_cd", 0.0)) <= 0.0:
		wp["steam_sfx_cd"] = 0.42
		return true
	return false


func step_weak_point_steam(idx: int, rate: float, delta: float) -> int:
	if idx < 0 or idx >= _weak_points.size():
		return 0
	var wp := _weak_points[idx]
	var acc := float(wp.get("steam_accum", 0.0)) + delta * rate
	var n := int(acc)
	wp["steam_accum"] = acc - float(n)
	return n


func set_weak_point_burning(idx: int, burning: bool) -> void:
	if idx >= 0 and idx < _weak_points.size():
		_weak_points[idx]["burning"] = burning
		if not burning:
			_weak_points[idx]["steam_accum"] = 0.0
		if burning and state == State.WINDING and _model != null and _hit_anim_cooldown <= 0.0:
			_hit_anim_cooldown = 0.72
			_model.play_hit()


func apply_weak_point_damage(idx: int, amount: float) -> Dictionary:
	var result := {"destroyed": false, "severed": false, "pos": Vector3.ZERO}
	if state != State.WINDING or idx < 0 or idx >= _weak_points.size():
		return result
	var wp := _weak_points[idx]
	if bool(wp["destroyed"]):
		return result

	wp["hp"] = float(wp["hp"]) - amount
	if float(wp["hp"]) <= 0.0:
		wp["hp"] = 0.0
		wp["destroyed"] = true
		wp["burning"] = false
		(wp["orb"] as MeshInstance3D).visible = false
		(wp["core"] as MeshInstance3D).visible = false
		(wp["scar"] as MeshInstance3D).visible = true
		var wpos := (wp["node"] as Node3D).global_position
		result["destroyed"] = true
		result["pos"] = wpos
		_hit_flash_spike = maxf(_hit_flash_spike, 1.85)
		weak_point_burned.emit(idx, wpos)

		var all_gone := true
		for other in _weak_points:
			if not bool(other["destroyed"]):
				all_gone = false
				break
		if all_gone:
			permanently_severed = true
			state = State.SEVERED_THRASH
			_state_timer = 0.0
			_thrash_fx_accum = 1.0
			_ink_fx_accum = 1.0
			_hit_flash_spike = maxf(_hit_flash_spike, 2.2)
			result["severed"] = true
			for other_wp in _weak_points:
				(other_wp["node"] as Node3D).visible = false
			if _model != null:
				_model.play_thrash()
			thrash_spray.emit(global_position + Vector3(0.0, 0.5, 0.0))
			ink_swirl.emit(global_position + Vector3(0.0, 0.14, 0.0), global_position + Vector3(0.0, -3.0, 0.0))
			tentacle_severed.emit(get_mid_world_pos())
		elif _model != null:
			_hit_anim_cooldown = 0.55
			_model.play_hit()
	return result


func get_countdown_fraction() -> float:
	match state:
		State.RISING:
			return clampf(_state_timer / RISE_DURATION, 0.0, 1.0)
		State.WINDING:
			return clampf(wind_remaining / maxf(0.01, windup_duration), 0.0, 1.0)
		_:
			return 0.0


func is_warning_red() -> bool:
	return state == State.WINDING and wind_remaining <= 3.0


func get_mid_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 0.5, 0.0)


func get_ash_positions() -> Array[Vector3]:
	return [
		global_position + Vector3(0.0, -5.0, 0.0),
		global_position + Vector3(0.0, 0.5, 0.0),
		global_position + Vector3(0.0, 6.0, 0.0),
	]


func _build_tentacle() -> void:
	_model = TENTACLE_SCRIPT.new() as KrakenTentacle
	# Scale 12.06m tall model up to ~30.75m spanning y=-17.5..+13.25
	_model.scale = Vector3(2.2, 2.55, 2.2)
	_model.position = _base_model_pos
	# Face +Z (suckers & Slam whip) inward toward lighthouse at (0, 0, 0)
	_model.rotation.y = _base_rot_y
	add_child(_model)

	var skels := _model.find_children("", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skeleton = skels[0] as Skeleton3D

	_create_weak_point(WeakKind.UNDERWATER, "Tentacle_06", Vector3(0.0, -5.6, 0.95))
	_create_weak_point(WeakKind.WATERLINE, "Tentacle_09", Vector3(0.0, 0.25, 0.80))
	_create_weak_point(WeakKind.AIR, "Tentacle_11", Vector3(0.0, 5.8, 0.65))


func _create_weak_point(wkind: WeakKind, bone_name: String, fallback_offset: Vector3) -> void:
	var wp_node := Node3D.new()
	wp_node.position = fallback_offset
	add_child(wp_node)

	var bone_idx := _skeleton.find_bone(bone_name) if _skeleton != null else -1

	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(1.0, 0.26, 0.68)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(1.0, 0.16, 0.58)
	orb_mat.emission_energy_multiplier = 2.4
	orb_mat.roughness = 0.25

	var orb := MeshInstance3D.new()
	var osp := SphereMesh.new()
	osp.radius = 0.54
	osp.height = 1.08
	osp.radial_segments = 12
	osp.rings = 8
	orb.mesh = osp
	orb.material_override = orb_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wp_node.add_child(orb)

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.84, 0.94)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.62, 0.86)
	core_mat.emission_energy_multiplier = 3.2
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core := MeshInstance3D.new()
	var csp := SphereMesh.new()
	csp.radius = 0.28
	csp.height = 0.56
	csp.radial_segments = 10
	csp.rings = 6
	core.mesh = csp
	core.material_override = core_mat
	core.position = Vector3(0.0, 0.0, 0.24)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wp_node.add_child(core)

	var scar_mat := StandardMaterial3D.new()
	scar_mat.albedo_color = Color(0.08, 0.05, 0.08)
	scar_mat.roughness = 0.95

	var scar := MeshInstance3D.new()
	var scm := SphereMesh.new()
	scm.radius = 0.28
	scm.height = 0.22
	scar.mesh = scm
	scar.material_override = scar_mat
	scar.rotation.x = PI * 0.5
	scar.visible = false
	scar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wp_node.add_child(scar)

	_weak_points.append({
		"kind": wkind,
		"bone_idx": bone_idx,
		"base_pos": fallback_offset,
		"node": wp_node,
		"orb": orb,
		"orb_mat": orb_mat,
		"core": core,
		"core_mat": core_mat,
		"scar": scar,
		"hp": WEAK_POINT_HP,
		"destroyed": false,
		"burning": false,
		"tink_cooldown": 0.0,
		"spark_accum": 0.0,
		"was_deflected": false,
	})


func _update_pose_and_shudder() -> void:
	if _model == null:
		return
	if state == State.SEVERED_THRASH:
		var t := clampf(_state_timer / SEVERED_THRASH_DURATION, 0.0, 1.0)
		var env := 1.0 - t * 0.22
		var whip_x := sin(_age * 34.0 + _phase) * 1.15 + cos(_age * 52.0) * 0.45
		var whip_z := cos(_age * 29.0 - _phase) * 0.95
		_model.position = _base_model_pos + Vector3(whip_x * env, sin(_age * 24.0) * 0.55, whip_z * env)
		_model.rotation.y = _base_rot_y + sin(_age * 18.0 + _phase) * 0.65 * env
		_model.rotation.z = sin(_age * 26.0 - _phase) * 0.16 * env
		_model.rotation.x = cos(_age * 22.0 + _phase) * 0.12 * env
		return
	if state == State.SEVERED_SINK or state == State.RISING or state == State.RETREATING:
		return
	var offset := Vector3.ZERO
	if _red_blend > 0.01:
		var sh_amp := 0.24 * _red_blend
		offset.x = sin(_age * 60.0 + _phase) * sh_amp
		offset.z = cos(_age * 48.0 - _phase) * sh_amp * 0.7
	_model.position = _base_model_pos + offset
	_model.rotation = Vector3(0.0, _base_rot_y, 0.0)


func _update_weak_point_visuals(_delta: float, _side_t: float) -> void:
	var show_wps := state == State.WINDING or state == State.RISING
	var inward_xz := Vector3(sin(_base_rot_y), 0.0, cos(_base_rot_y))

	for i in _weak_points.size():
		var wp := _weak_points[i]
		var wp_node: Node3D = wp["node"]
		var bone_idx: int = wp["bone_idx"]
		var base_p: Vector3 = wp["base_pos"]
		if _skeleton != null and bone_idx != -1 and is_inside_tree():
			var bone_local_p := _skeleton.get_bone_global_pose(bone_idx).origin
			var bone_world_p := _skeleton.global_transform * bone_local_p
			wp_node.global_position = bone_world_p + inward_xz * base_p.z
		else:
			wp_node.position = Vector3(inward_xz.x * base_p.z, base_p.y, inward_xz.z * base_p.z)
		wp_node.visible = show_wps or (bool(wp["destroyed"]) and state != State.SEVERED_THRASH and state != State.SEVERED_SINK)

		if bool(wp["destroyed"]):
			continue

		var orb: MeshInstance3D = wp["orb"]
		var orb_mat: StandardMaterial3D = wp["orb_mat"]
		var core: MeshInstance3D = wp["core"]
		var core_mat: StandardMaterial3D = wp["core_mat"]

		var pulse := 0.5 + 0.5 * sin(_age * 5.5 + float(i) * 2.1)
		if bool(wp["burning"]):
			var b_pulse := 0.5 + 0.5 * sin(_age * 46.0 + float(i))
			var s := 1.15 + 0.16 * b_pulse
			orb.scale = Vector3.ONE * s
			core.scale = Vector3.ONE * s
			orb_mat.albedo_color = Color(1.0, 0.55, 0.25)
			orb_mat.emission = Color(1.0, 0.45, 0.12)
			orb_mat.emission_energy_multiplier = 2.8 + b_pulse * 2.0
			core_mat.albedo_color = Color(1.0, 0.96, 0.86)
			core_mat.emission = Color(1.0, 0.85, 0.55)
			core_mat.emission_energy_multiplier = 3.8
		elif _red_blend > 0.01:
			var w_pulse := 0.5 + 0.5 * sin(_age * 28.0 + float(i))
			var s := 0.98 + 0.18 * w_pulse
			orb.scale = Vector3.ONE * s
			core.scale = Vector3.ONE * s
			orb_mat.albedo_color = Color(1.0, 0.22, 0.30)
			orb_mat.emission = Color(1.0, 0.12, 0.20)
			orb_mat.emission_energy_multiplier = 2.5 + w_pulse * 1.4
			core_mat.albedo_color = Color(1.0, 0.88, 0.88)
			core_mat.emission = Color(1.0, 0.45, 0.45)
			core_mat.emission_energy_multiplier = 3.4 + w_pulse
		else:
			var s := 0.94 + 0.14 * pulse
			orb.scale = Vector3.ONE * s
			core.scale = Vector3.ONE * (0.95 + 0.12 * pulse)
			orb_mat.albedo_color = Color(1.0, 0.26, 0.68)
			orb_mat.emission = Color(1.0, 0.16, 0.58)
			orb_mat.emission_energy_multiplier = 2.1 + pulse * 0.9
			core_mat.albedo_color = Color(1.0, 0.84, 0.94)
			core_mat.emission = Color(1.0, 0.62, 0.86)
			core_mat.emission_energy_multiplier = 3.0 + pulse * 0.8
