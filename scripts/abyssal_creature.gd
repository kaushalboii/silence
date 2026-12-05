extends Node3D
class_name AbyssalCreature

signal animation_state_changed(anim_name: String)
signal burn_state_changed(active: bool, progress: float)
signal death_burn_finished

const BURN_SHADER := preload("res://assets/shaders/eel_burn_dissolve.gdshader")

const BURN_DISSOLVE_TIME := 1.45
const BURN_HOLD_TIME := 0.25
const BURN_REFORM_TIME := 1.15

var _model_root: Node3D
var _anim_player: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _burn_materials: Array[ShaderMaterial] = []
var _base_emission_strengths: Array[float] = []
var _bio_halos: Array[Dictionary] = []

var _primary_anim: String = "Swim"
var _secondary_anim: String = "Attack"
var _hit_anim: String = "Hit"
var _current_anim: String = "Swim"

var _burn_noise_scale: float = 3.8
var _burn_active: bool = false
var _burn_phase: float = 0.0
var _burn_amount: float = 0.0
var _death_burn: bool = false
var _death_burn_dur: float = 0.65
var _death_burn_done: bool = false

var _fallback_albedo: Texture2D
var _fallback_emission: Texture2D
var _fallback_roughness: Texture2D
var _default_emission_strength: float = 3.2
var _rim_color: Color = Color(0.28, 0.84, 0.96)
var _rim_strength: float = 0.78
var _rim_power: float = 2.4

var _detail_scale: float = 2.6
var _pattern_strength: float = 0.55
var _scale_ridge_strength: float = 0.45
var _ridge_freq: float = 10.0
var _underside_darken: float = 0.48
var _skin_wetness: float = 0.92
var _clearcoat_strength: float = 0.88
var _bio_halo_strength: float = 0.72
var _bio_glow_scale: float = 1.0
var _is_horizontal_body: float = 1.0

var _base_anim_speed: float = 1.0
var _surge_timer: float = 0.0
var _horizon_alpha: float = 1.0
var _horizon_haze_color: Color = Color(0.055, 0.165, 0.225)
var _hit_flash: float = 0.0

static var _shared_soft_disc_tex: GradientTexture2D = null


static func _get_shared_soft_disc() -> GradientTexture2D:
	if _shared_soft_disc_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.24, Color(1.0, 1.0, 1.0, 0.70))
		grad.add_point(0.62, Color(1.0, 1.0, 1.0, 0.22))
		_shared_soft_disc_tex = GradientTexture2D.new()
		_shared_soft_disc_tex.gradient = grad
		_shared_soft_disc_tex.fill = GradientTexture2D.FILL_RADIAL
		_shared_soft_disc_tex.fill_from = Vector2(0.5, 0.5)
		_shared_soft_disc_tex.fill_to = Vector2(0.5, 0.0)
		_shared_soft_disc_tex.width = 48
		_shared_soft_disc_tex.height = 48
	return _shared_soft_disc_tex


func _init_creature(
	model_scene: PackedScene,
	primary_anim: String,
	secondary_anim: String,
	hit_anim: String = "Hit",
	burn_noise_scale: float = 3.8,
	fallback_albedo: Texture2D = null,
	fallback_emission: Texture2D = null,
	fallback_roughness: Texture2D = null,
	default_emission_strength: float = 3.2,
	rim_color: Color = Color(0.28, 0.84, 0.96),
	rim_strength: float = 0.78,
	rim_power: float = 2.4
) -> void:
	_primary_anim = primary_anim
	_secondary_anim = secondary_anim
	_hit_anim = hit_anim
	_current_anim = primary_anim
	_burn_noise_scale = burn_noise_scale
	_fallback_albedo = fallback_albedo
	_fallback_emission = fallback_emission
	_fallback_roughness = fallback_roughness
	_default_emission_strength = default_emission_strength
	_rim_color = rim_color
	_rim_strength = rim_strength
	_rim_power = rim_power

	if _model_root != null:
		_model_root.queue_free()
	_bio_halos.clear()

	_model_root = model_scene.instantiate() as Node3D
	_model_root.name = "CreatureModel"
	add_child(_model_root)

	_find_animation_player()
	_collect_meshes_and_build_burn_materials()
	play_primary()


func set_surface_style(
	detail_scale: float,
	pattern_strength: float,
	scale_ridge_strength: float,
	ridge_freq: float,
	underside_darken: float,
	skin_wetness: float = 0.92,
	clearcoat_strength: float = 0.88,
	bio_halo_strength: float = 0.72,
	is_horizontal_body: float = 1.0
) -> void:
	_detail_scale = detail_scale
	_pattern_strength = pattern_strength
	_scale_ridge_strength = scale_ridge_strength
	_ridge_freq = ridge_freq
	_underside_darken = underside_darken
	_skin_wetness = skin_wetness
	_clearcoat_strength = clearcoat_strength
	_bio_halo_strength = bio_halo_strength
	_is_horizontal_body = is_horizontal_body
	for sm in _burn_materials:
		sm.set_shader_parameter("detail_scale", _detail_scale)
		sm.set_shader_parameter("pattern_strength", _pattern_strength)
		sm.set_shader_parameter("scale_ridge_strength", _scale_ridge_strength)
		sm.set_shader_parameter("ridge_freq", _ridge_freq)
		sm.set_shader_parameter("underside_darken", _underside_darken)
		sm.set_shader_parameter("skin_wetness", _skin_wetness)
		sm.set_shader_parameter("clearcoat_strength", _clearcoat_strength)
		sm.set_shader_parameter("bio_halo_strength", _bio_halo_strength * _bio_glow_scale)
		sm.set_shader_parameter("is_horizontal_body", _is_horizontal_body)


func _add_bio_halo(
	halo_pos: Vector3,
	halo_size: float,
	col: Color,
	base_alpha: float = 0.45,
	bone_name: String = "",
	bone_offset: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hmat.billboard_keep_scale = true
	hmat.albedo_texture = _get_shared_soft_disc()
	hmat.albedo_color = Color(col.r, col.g, col.b, base_alpha * _horizon_alpha * _bio_glow_scale)
	hmat.disable_fog = true
	hmat.render_priority = 4

	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	mi.mesh = q
	mi.material_override = hmat
	mi.scale = Vector3.ONE * halo_size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = _horizon_alpha > 0.01

	var attached_to_bone := false
	if bone_name != "" and _model_root != null:
		var skels := _model_root.find_children("", "Skeleton3D", true, false)
		if not skels.is_empty():
			var skel := skels[0] as Skeleton3D
			var b_idx := skel.find_bone(bone_name)
			if b_idx != -1:
				var ba := BoneAttachment3D.new()
				ba.bone_name = bone_name
				skel.add_child(ba)
				mi.position = bone_offset
				ba.add_child(mi)
				attached_to_bone = true

	if not attached_to_bone:
		mi.position = halo_pos
		add_child(mi)

	_bio_halos.append({
		"node": mi,
		"mat": hmat,
		"color": col,
		"base_alpha": base_alpha,
		"base_scale": halo_size,
	})
	return mi


func _find_animation_player() -> void:
	var found := _model_root.find_children("", "AnimationPlayer", true, false)
	if found.is_empty():
		push_error("%s: No AnimationPlayer found in model" % name)
		return
	_anim_player = found[0] as AnimationPlayer
	if not _anim_player.animation_finished.is_connected(_on_animation_finished):
		_anim_player.animation_finished.connect(_on_animation_finished)

	if _anim_player.has_animation(_primary_anim):
		_anim_player.get_animation(_primary_anim).loop_mode = Animation.LOOP_LINEAR
	if _secondary_anim != _primary_anim and _anim_player.has_animation(_secondary_anim):
		_anim_player.get_animation(_secondary_anim).loop_mode = Animation.LOOP_NONE
	if _anim_player.has_animation(_hit_anim):
		_anim_player.get_animation(_hit_anim).loop_mode = Animation.LOOP_NONE


func _collect_meshes_and_build_burn_materials() -> void:
	_meshes.clear()
	_burn_materials.clear()
	_base_emission_strengths.clear()
	var found := _model_root.find_children("", "MeshInstance3D", true, false)
	for node in found:
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_meshes.append(mi)
		var surf_count := mi.mesh.get_surface_count()
		for s_idx in range(surf_count):
			var orig_mat := mi.get_active_material(s_idx)
			var sm := ShaderMaterial.new()
			sm.shader = BURN_SHADER

			var alb_tex: Texture2D = _fallback_albedo
			var emi_tex: Texture2D = _fallback_emission
			var rgh_tex: Texture2D = _fallback_roughness
			var emi_strength: float = _default_emission_strength

			if orig_mat is StandardMaterial3D:
				var std := orig_mat as StandardMaterial3D
				if std.albedo_texture != null:
					alb_tex = std.albedo_texture
				if std.emission_texture != null:
					emi_tex = std.emission_texture
				if std.roughness_texture != null:
					rgh_tex = std.roughness_texture
				if std.emission_enabled and std.emission_energy_multiplier > 0.1:
					emi_strength = maxf(emi_strength, std.emission_energy_multiplier)

			if alb_tex != null:
				sm.set_shader_parameter("albedo_tex", alb_tex)
			if emi_tex != null:
				sm.set_shader_parameter("emission_tex", emi_tex)
			if rgh_tex != null:
				sm.set_shader_parameter("roughness_tex", rgh_tex)
			sm.set_shader_parameter("emission_strength", emi_strength * _bio_glow_scale)
			sm.set_shader_parameter("noise_scale", _burn_noise_scale)
			sm.set_shader_parameter("burn_amount", 0.0)
			sm.set_shader_parameter("rim_color", Vector3(_rim_color.r, _rim_color.g, _rim_color.b))
			sm.set_shader_parameter("rim_strength", _rim_strength * _bio_glow_scale)
			sm.set_shader_parameter("rim_power", _rim_power)
			sm.set_shader_parameter("horizon_alpha", _horizon_alpha)
			sm.set_shader_parameter("horizon_haze_color", Vector3(_horizon_haze_color.r, _horizon_haze_color.g, _horizon_haze_color.b))
			sm.set_shader_parameter("detail_scale", _detail_scale)
			sm.set_shader_parameter("pattern_strength", _pattern_strength)
			sm.set_shader_parameter("scale_ridge_strength", _scale_ridge_strength)
			sm.set_shader_parameter("ridge_freq", _ridge_freq)
			sm.set_shader_parameter("underside_darken", _underside_darken)
			sm.set_shader_parameter("skin_wetness", _skin_wetness)
			sm.set_shader_parameter("clearcoat_strength", _clearcoat_strength)
			sm.set_shader_parameter("bio_halo_strength", _bio_halo_strength * _bio_glow_scale)
			sm.set_shader_parameter("is_horizontal_body", _is_horizontal_body)
			sm.set_shader_parameter("hit_flash", _hit_flash)
			mi.set_surface_override_material(s_idx, sm)
			_burn_materials.append(sm)
			_base_emission_strengths.append(emi_strength)


func set_hit_flash(flash: float) -> void:
	var clamped_f := clampf(flash, 0.0, 2.5)
	if is_equal_approx(clamped_f, _hit_flash):
		return
	_hit_flash = clamped_f
	for sm in _burn_materials:
		sm.set_shader_parameter("hit_flash", _hit_flash)


var _horizon_params_initialized: bool = false


func set_horizon_alpha(alpha: float, haze_col: Color = Color(0.055, 0.165, 0.225)) -> void:
	var clamped_a := clampf(alpha, 0.0, 1.0)
	var new_vis := false if _death_burn_done else (clamped_a > 0.005)
	if visible != new_vis:
		visible = new_vis
	if _horizon_params_initialized and is_equal_approx(clamped_a, _horizon_alpha) and haze_col.is_equal_approx(_horizon_haze_color):
		return
	_horizon_params_initialized = true
	_horizon_alpha = clamped_a
	_horizon_haze_color = haze_col
	var haze_v := Vector3(haze_col.r, haze_col.g, haze_col.b)
	for sm in _burn_materials:
		sm.set_shader_parameter("horizon_alpha", _horizon_alpha)
		sm.set_shader_parameter("horizon_haze_color", haze_v)
	_sync_bio_halos()
	_on_horizon_alpha_changed()


func _sync_bio_halos() -> void:
	var h_vis := (not _death_burn_done) and (_horizon_alpha > 0.01) and (_bio_glow_scale > 0.005)
	for bh in _bio_halos:
		var node: MeshInstance3D = bh["node"]
		var mat: StandardMaterial3D = bh["mat"]
		var col: Color = bh["color"]
		var base_a: float = float(bh["base_alpha"])
		node.visible = h_vis
		if _burn_active:
			var burn_col := col.lerp(Color(1.0, 0.45, 0.12), _burn_amount)
			burn_col.a = lerpf(base_a, 0.0, _burn_amount) * _horizon_alpha * _bio_glow_scale
			mat.albedo_color = burn_col
		else:
			mat.albedo_color = Color(col.r, col.g, col.b, base_a * _horizon_alpha * _bio_glow_scale)


func set_bio_glow_scale(scale_01: float) -> void:
	var clamped_g := clampf(scale_01, 0.0, 1.0)
	if is_equal_approx(clamped_g, _bio_glow_scale):
		return
	_bio_glow_scale = clamped_g
	for i in _burn_materials.size():
		var sm := _burn_materials[i]
		var base_emi := _base_emission_strengths[i] if i < _base_emission_strengths.size() else _default_emission_strength
		sm.set_shader_parameter("emission_strength", base_emi * _bio_glow_scale)
		sm.set_shader_parameter("bio_halo_strength", _bio_halo_strength * _bio_glow_scale)
		sm.set_shader_parameter("rim_strength", _rim_strength * _bio_glow_scale)
	_sync_bio_halos()


func _on_horizon_alpha_changed() -> void:
	pass


func _process(delta: float) -> void:
	if _surge_timer > 0.0:
		_surge_timer = maxf(0.0, _surge_timer - delta)
		if _surge_timer == 0.0 and _anim_player != null:
			_anim_player.speed_scale = _base_anim_speed

	if not _burn_active:
		return

	if _death_burn:
		if _death_burn_done:
			return
		_burn_phase += delta
		var t := clampf(_burn_phase / maxf(0.05, _death_burn_dur), 0.0, 1.0)
		_burn_amount = smoothstep(0.0, 1.0, t)
		for sm in _burn_materials:
			sm.set_shader_parameter("burn_amount", _burn_amount)
		_sync_bio_halos()
		_on_burn_updated(true, _burn_amount)
		burn_state_changed.emit(true, _burn_amount)
		if t >= 1.0:
			_death_burn_done = true
			visible = false
			death_burn_finished.emit()
		return

	_burn_phase += delta
	var total_dur := BURN_DISSOLVE_TIME + BURN_HOLD_TIME + BURN_REFORM_TIME
	if _burn_phase >= total_dur:
		_set_burn_enabled(false)
		_burn_amount = 0.0
		_sync_bio_halos()
		_on_burn_updated(false, 0.0)
		burn_state_changed.emit(false, 0.0)
		return

	if _burn_phase < BURN_DISSOLVE_TIME:
		var t := _burn_phase / BURN_DISSOLVE_TIME
		_burn_amount = smoothstep(0.0, 1.0, t)
	elif _burn_phase < BURN_DISSOLVE_TIME + BURN_HOLD_TIME:
		_burn_amount = 1.0
	else:
		var t := (_burn_phase - BURN_DISSOLVE_TIME - BURN_HOLD_TIME) / BURN_REFORM_TIME
		_burn_amount = 1.0 - smoothstep(0.0, 1.0, t)

	for sm in _burn_materials:
		sm.set_shader_parameter("burn_amount", _burn_amount)
	_sync_bio_halos()
	_on_burn_updated(true, _burn_amount)
	burn_state_changed.emit(true, _burn_amount)


func set_base_anim_speed(spd: float, random_phase: float = -1.0) -> void:
	_base_anim_speed = spd
	if _anim_player != null:
		_anim_player.speed_scale = spd
		if random_phase >= 0.0 and _anim_player.has_animation(_primary_anim):
			var dur := _anim_player.get_animation(_primary_anim).length
			_anim_player.seek(fmod(random_phase, maxf(dur, 0.01)), true)


func play_primary() -> void:
	_current_anim = _primary_anim
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation(_primary_anim):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.play(_primary_anim, 0.14)
	animation_state_changed.emit(_primary_anim)


func play_secondary() -> void:
	_current_anim = _secondary_anim
	if _secondary_anim == _primary_anim:
		_surge_timer = 0.65
		if _anim_player != null and _anim_player.has_animation(_primary_anim):
			_anim_player.speed_scale = _base_anim_speed * 1.65
			_anim_player.play(_primary_anim, 0.08)
	else:
		_surge_timer = 0.0
		if _anim_player != null and _anim_player.has_animation(_secondary_anim):
			_anim_player.speed_scale = _base_anim_speed
			_anim_player.stop()
			_anim_player.play(_secondary_anim, 0.06)
	animation_state_changed.emit(_secondary_anim)


func play_hit() -> void:
	_current_anim = _hit_anim
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation(_hit_anim):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play(_hit_anim, 0.04)
	animation_state_changed.emit(_hit_anim)


func start_death_burn(duration: float = 0.65) -> void:
	_death_burn = true
	_death_burn_done = false
	_death_burn_dur = maxf(0.1, duration)
	_burn_phase = 0.0
	_burn_amount = 0.02
	_set_burn_enabled(true)
	for sm in _burn_materials:
		sm.set_shader_parameter("burn_amount", _burn_amount)
	_sync_bio_halos()
	_on_burn_updated(true, _burn_amount)
	burn_state_changed.emit(true, _burn_amount)


func is_death_burn_done() -> bool:
	return _death_burn_done


func trigger_burn() -> void:
	_death_burn = false
	_death_burn_done = false
	if _burn_active:
		_set_burn_enabled(false)
		_burn_amount = 0.0
		_sync_bio_halos()
		_on_burn_updated(false, 0.0)
		burn_state_changed.emit(false, 0.0)
	else:
		_burn_phase = 0.0
		_burn_amount = 0.02
		_set_burn_enabled(true)
		for sm in _burn_materials:
			sm.set_shader_parameter("burn_amount", _burn_amount)
		_sync_bio_halos()
		_on_burn_updated(true, _burn_amount)
		burn_state_changed.emit(true, _burn_amount)


func is_burning() -> bool:
	return _burn_active


func get_current_anim() -> String:
	return _current_anim


func set_rim_style(rim_col: Color, rim_str: float, rim_pow: float = 2.4) -> void:
	_rim_color = rim_col
	_rim_strength = rim_str
	_rim_power = rim_pow
	for sm in _burn_materials:
		sm.set_shader_parameter("rim_color", Vector3(_rim_color.r, _rim_color.g, _rim_color.b))
		sm.set_shader_parameter("rim_strength", _rim_strength * _bio_glow_scale)
		sm.set_shader_parameter("rim_power", _rim_power)


func _set_burn_enabled(enabled: bool) -> void:
	_burn_active = enabled
	var mat_idx := 0
	for mi in _meshes:
		var surf_count := mi.mesh.get_surface_count()
		for s_idx in range(surf_count):
			if mat_idx < _burn_materials.size():
				var sm := _burn_materials[mat_idx]
				mi.set_surface_override_material(s_idx, sm)
				if not enabled:
					sm.set_shader_parameter("burn_amount", 0.0)
			mat_idx += 1


func _on_burn_updated(_active: bool, _progress: float) -> void:
	pass


func _on_animation_finished(anim_name: StringName) -> void:
	if String(anim_name) == _secondary_anim or String(anim_name) == _hit_anim:
		if String(anim_name) != _primary_anim:
			play_primary()
