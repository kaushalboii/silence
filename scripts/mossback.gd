extends AbyssalCreature
class_name Mossback

const MOSSBACK_GLB := preload("res://assets/models/mossback.glb")
const TEX_ALBEDO := preload("res://assets/textures/mossback_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/mossback_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/mossback_roughness.png")

const EYE_LIGHT_COLOR := Color(1.0, 0.62, 0.14)
const MUSHROOM_LIGHT_COLOR := Color(0.24, 0.96, 0.72)

const LID_TOP_OPEN_RAD := deg_to_rad(68.0)
const LID_BOT_OPEN_RAD := deg_to_rad(-66.0)

var _skeleton: Skeleton3D
var _eye_bones: Array[int] = []
var _lid_top_bones: Array[int] = []
var _lid_bot_bones: Array[int] = []

var _eyes_open: bool = false
var _eyes_allowed: bool = false
var _is_submerged: bool = false

var _eye_halo: MeshInstance3D
var _eye_halo_mat: StandardMaterial3D
var _mushroom_halo: MeshInstance3D
var _mushroom_halo_mat: StandardMaterial3D
var _water_stream_particles: GPUParticles3D
var _stream_timer: float = 0.0

static var _soft_disc_tex: GradientTexture2D = null


static func _get_soft_disc() -> GradientTexture2D:
	if _soft_disc_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.28, Color(1.0, 1.0, 1.0, 0.65))
		grad.add_point(0.68, Color(1.0, 1.0, 1.0, 0.16))
		_soft_disc_tex = GradientTexture2D.new()
		_soft_disc_tex.gradient = grad
		_soft_disc_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_disc_tex.fill_from = Vector2(0.5, 0.5)
		_soft_disc_tex.fill_to = Vector2(0.5, 0.0)
		_soft_disc_tex.width = 48
		_soft_disc_tex.height = 48
	return _soft_disc_tex


func _ready() -> void:
	_init_creature(
		MOSSBACK_GLB,
		"Swim",
		"Attack",
		"Hit",
		1.45,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		2.9,
		Color(0.28, 0.94, 0.76),
		0.82,
		2.25
	)
	set_surface_style(1.45, 0.62, 0.52, 8.5, 0.52, 0.90, 0.85, 0.80, 1.0)
	if _anim_player != null:
		for one_shot in ["Dive", "Surface", "Attack", "Hit"]:
			if _anim_player.has_animation(one_shot):
				_anim_player.get_animation(one_shot).loop_mode = Animation.LOOP_NONE
		for anim_name in ["Swim", "Attack", "Hit"]:
			if _anim_player.has_animation(anim_name):
				var anim := _anim_player.get_animation(anim_name)
				for ti in range(anim.get_track_count() - 1, -1, -1):
					var tpath := String(anim.track_get_path(ti))
					if tpath.contains("Lid") or tpath.contains("Eye_"):
						anim.remove_track(ti)

	var skels := _model_root.find_children("", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skeleton = skels[0] as Skeleton3D
		for side in ["L", "R"]:
			var ei := _skeleton.find_bone("Eye_%s" % side)
			var ti := _skeleton.find_bone("LidTop_%s" % side)
			var bi := _skeleton.find_bone("LidBot_%s" % side)
			if ei != -1:
				_eye_bones.append(ei)
			if ti != -1:
				_lid_top_bones.append(ti)
			if bi != -1:
				_lid_bot_bones.append(bi)

	_mushroom_halo_mat = StandardMaterial3D.new()
	_mushroom_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mushroom_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mushroom_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mushroom_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mushroom_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_mushroom_halo_mat.billboard_keep_scale = true
	_mushroom_halo_mat.albedo_texture = _get_soft_disc()
	_mushroom_halo_mat.albedo_color = Color(MUSHROOM_LIGHT_COLOR.r, MUSHROOM_LIGHT_COLOR.g, MUSHROOM_LIGHT_COLOR.b, 0.14)
	_mushroom_halo_mat.disable_fog = true
	_mushroom_halo_mat.render_priority = 4

	_mushroom_halo = MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(1.0, 1.0)
	_mushroom_halo.mesh = mq
	_mushroom_halo.material_override = _mushroom_halo_mat
	_mushroom_halo.position = Vector3(0.0, 1.85, -0.1)
	_mushroom_halo.scale = Vector3.ONE * 1.75
	_mushroom_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mushroom_halo)

	_eye_halo_mat = StandardMaterial3D.new()
	_eye_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_eye_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_eye_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_eye_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_eye_halo_mat.billboard_keep_scale = true
	_eye_halo_mat.albedo_texture = _get_soft_disc()
	_eye_halo_mat.albedo_color = Color(EYE_LIGHT_COLOR.r, EYE_LIGHT_COLOR.g, EYE_LIGHT_COLOR.b, 0.28)
	_eye_halo_mat.disable_fog = true
	_eye_halo_mat.render_priority = 4

	_eye_halo = MeshInstance3D.new()
	var eq := QuadMesh.new()
	eq.size = Vector2(1.0, 1.0)
	_eye_halo.mesh = eq
	_eye_halo.material_override = _eye_halo_mat
	_eye_halo.position = Vector3(0.0, 1.02, 2.32)
	_eye_halo.scale = Vector3.ONE * 1.35
	_eye_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_eye_halo)

	_setup_water_stream_particles()
	set_eyes_open(true)


func _setup_water_stream_particles() -> void:
	_water_stream_particles = GPUParticles3D.new()
	_water_stream_particles.name = "ShellWaterStream"
	_water_stream_particles.amount = 28
	_water_stream_particles.lifetime = 0.85
	_water_stream_particles.emitting = false
	_water_stream_particles.visibility_aabb = AABB(Vector3(-2.5, -2.5, -2.5), Vector3(5.0, 5.0, 5.0))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.15
	pm.direction = Vector3(0.0, -0.8, 0.2)
	pm.spread = 38.0
	pm.initial_velocity_min = 0.45
	pm.initial_velocity_max = 1.25
	pm.gravity = Vector3(0.0, -4.8, 0.0)
	pm.scale_min = 0.03
	pm.scale_max = 0.07
	pm.color = Color(0.42, 0.82, 0.96, 0.55)
	_water_stream_particles.process_material = pm

	var drop := SphereMesh.new()
	drop.radius = 0.5
	drop.height = 1.3
	drop.radial_segments = 6
	drop.rings = 3
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color(0.45, 0.84, 0.98, 0.50)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = dmat
	_water_stream_particles.draw_pass_1 = drop
	_water_stream_particles.position = Vector3(0.0, 0.65, 0.05)
	add_child(_water_stream_particles)


func _process(delta: float) -> void:
	super._process(delta)

	if _stream_timer > 0.0:
		_stream_timer = maxf(0.0, _stream_timer - delta)
		if (_stream_timer == 0.0 or _horizon_alpha <= 0.01) and _water_stream_particles != null:
			_water_stream_particles.emitting = false

	_apply_eye_bone_state()

	var h_vis := _horizon_alpha > 0.01
	if _eye_halo != null:
		_eye_halo.visible = h_vis
	if _mushroom_halo != null:
		_mushroom_halo.visible = h_vis

	if not _burn_active:
		var target_eye_a := (0.56 if _eyes_allowed else 0.34) if not _is_submerged else 0.0
		if _current_anim == "Surface" and _anim_player != null:
			var pos := _anim_player.current_animation_position
			target_eye_a = (0.56 if _eyes_allowed else 0.34) if pos >= 0.45 else 0.0
		elif _current_anim == "Dive":
			target_eye_a = 0.0
		target_eye_a *= _horizon_alpha
		if _eye_halo_mat != null:
			var c := _eye_halo_mat.albedo_color
			c.a = lerpf(c.a, target_eye_a, minf(1.0, delta * 10.0)) if h_vis else 0.0
			_eye_halo_mat.albedo_color = c

		if _mushroom_halo_mat != null:
			var target_mush_a := (0.05 if _is_submerged else 0.36) * _horizon_alpha
			var mc := _mushroom_halo_mat.albedo_color
			mc.a = lerpf(mc.a, target_mush_a, minf(1.0, delta * 4.0)) if h_vis else 0.0
			_mushroom_halo_mat.albedo_color = mc


func _apply_eye_bone_state() -> void:
	if _skeleton == null:
		return

	var want_open := not _is_submerged
	if _current_anim == "Surface" and _eyes_allowed:
		return
	if _current_anim == "Dive":
		return

	var eye_scl := Vector3.ONE if want_open else Vector3(0.08, 0.08, 0.08)

	for idx in _lid_top_bones:
		var rest_q := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		var q := rest_q * Quaternion(Vector3.BACK, LID_TOP_OPEN_RAD) if want_open else rest_q
		_skeleton.set_bone_pose_rotation(idx, q)
	for idx in _lid_bot_bones:
		var rest_q := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		var q := rest_q * Quaternion(Vector3.BACK, LID_BOT_OPEN_RAD) if want_open else rest_q
		_skeleton.set_bone_pose_rotation(idx, q)
	for idx in _eye_bones:
		_skeleton.set_bone_pose_scale(idx, eye_scl)


func set_eyes_allowed(allowed: bool) -> void:
	_eyes_allowed = allowed
	if not _is_submerged and _current_anim == "Swim":
		_eyes_open = true


func set_eyes_open(open: bool) -> void:
	_eyes_open = open
	if open:
		_eyes_allowed = true
	_apply_eye_bone_state()


func is_submerged() -> bool:
	return _is_submerged


func play_primary() -> void:
	_is_submerged = false
	super.play_primary()


func play_secondary() -> void:
	_is_submerged = false
	super.play_secondary()


func play_hit() -> void:
	_is_submerged = false
	super.play_hit()


func play_swim() -> void:
	play_primary()


func play_attack() -> void:
	play_secondary()


func play_surface(allow_eyes: bool = true) -> void:
	_is_submerged = false
	_eyes_allowed = allow_eyes
	_eyes_open = allow_eyes
	_current_anim = "Surface"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Surface"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Surface", 0.08)
	if _water_stream_particles != null and _horizon_alpha > 0.01:
		_water_stream_particles.emitting = true
		_stream_timer = 1.45
	animation_state_changed.emit("Surface")


func play_dive() -> void:
	_is_submerged = true
	_eyes_open = false
	_current_anim = "Dive"
	_surge_timer = 0.0
	if _water_stream_particles != null:
		_water_stream_particles.emitting = false
		_stream_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Dive"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Dive", 0.08)
	animation_state_changed.emit("Dive")


func _on_horizon_alpha_changed() -> void:
	var h_vis := _horizon_alpha > 0.01
	if _eye_halo != null:
		_eye_halo.visible = h_vis
	if _mushroom_halo != null:
		_mushroom_halo.visible = h_vis
	if not h_vis and _water_stream_particles != null:
		_water_stream_particles.emitting = false


func _on_burn_updated(active: bool, progress: float) -> void:
	if _mushroom_halo_mat != null:
		if not active:
			_mushroom_halo_mat.albedo_color = Color(MUSHROOM_LIGHT_COLOR.r, MUSHROOM_LIGHT_COLOR.g, MUSHROOM_LIGHT_COLOR.b, 0.36 * _horizon_alpha)
		else:
			var mc := MUSHROOM_LIGHT_COLOR.lerp(Color(1.0, 0.42, 0.10), progress)
			mc.a = lerpf(0.36, 0.0, progress) * _horizon_alpha
			_mushroom_halo_mat.albedo_color = mc
	if _eye_halo_mat != null and active:
		var ec := _eye_halo_mat.albedo_color
		ec.a = lerpf(ec.a, 0.0, progress) * _horizon_alpha
		_eye_halo_mat.albedo_color = ec


func _on_animation_finished(anim_name: StringName) -> void:
	var s := String(anim_name)
	if s == "Surface":
		_eyes_open = _eyes_allowed
		play_primary()
	elif s == "Attack" or s == "Hit":
		play_primary()
