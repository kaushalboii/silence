extends AbyssalCreature
class_name GloomRay

const RAY_GLB := preload("res://assets/models/gloom_ray.glb")
const TEX_ALBEDO := preload("res://assets/textures/gloom_ray_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/gloom_ray_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/gloom_ray_roughness.png")

const WATER_Y := 0.0
const MAX_RIPPLES := 20

var _skeleton: Skeleton3D
var _body_root_bone: int = -1
var _wing_l: Array[int] = []
var _wing_r: Array[int] = []
var _tail_bones: Array[int] = []

var _wing_phase: float = 0.0
var _speed_mult: float = 1.0
var _side_t: float = 0.0
var _emerge_alpha: float = 1.0
var _prev_tip_l_y: float = -1.0
var _prev_tip_r_y: float = -1.0
var _tip_l_cd: float = 0.0
var _tip_r_cd: float = 0.0

var _ripple_mm: MultiMeshInstance3D
var _ripples: Array[Dictionary] = []

static var _shared_ripple_mesh: PlaneMesh = null
static var _shared_ripple_mat: StandardMaterial3D = null


func _ready() -> void:
	_wing_phase = randf_range(0.0, TAU)
	_init_creature(
		RAY_GLB,
		"Fly",
		"Dive",
		"Hit",
		2.2,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		3.1,
		Color(0.36, 0.88, 1.0),
		0.86,
		2.15
	)
	set_surface_style(2.2, 0.64, 0.46, 9.5, 0.58, 0.95, 0.92, 0.84, 1.0)
	_add_bio_halo(Vector3(0.0, 0.42, -1.08), 0.72, Color(0.24, 0.92, 1.0), 0.34)
	if _anim_player != null:
		for anim_name in ["Fly"]:
			if _anim_player.has_animation(anim_name):
				var anim := _anim_player.get_animation(anim_name)
				for ti in range(anim.get_track_count() - 1, -1, -1):
					var tpath := String(anim.track_get_path(ti))
					if tpath.contains("Wing_") or tpath.contains("Tail_") or tpath.contains("Body_Root"):
						anim.remove_track(ti)

	var skels := _model_root.find_children("", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skeleton = skels[0] as Skeleton3D
		_body_root_bone = _skeleton.find_bone("Body_Root")
		for bname in ["Wing_L1", "Wing_L2", "Wing_L3"]:
			var idx := _skeleton.find_bone(bname)
			if idx != -1:
				_wing_l.append(idx)
		for bname in ["Wing_R1", "Wing_R2", "Wing_R3"]:
			var idx := _skeleton.find_bone(bname)
			if idx != -1:
				_wing_r.append(idx)
		for bname in ["Tail_01", "Tail_02", "Tail_03", "Tail_04"]:
			var idx := _skeleton.find_bone(bname)
			if idx != -1:
				_tail_bones.append(idx)

	_setup_ripples()


func _setup_ripples() -> void:
	if _shared_ripple_mesh == null:
		_shared_ripple_mesh = PlaneMesh.new()
		_shared_ripple_mesh.size = Vector2(2.0, 2.0)
	if _shared_ripple_mat == null:
		_shared_ripple_mat = StandardMaterial3D.new()
		_shared_ripple_mat.albedo_texture = Creature._get_white_foam_tex()
		_shared_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shared_ripple_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_shared_ripple_mat.vertex_color_use_as_albedo = true
		_shared_ripple_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared_ripple_mat.render_priority = 2

	_ripple_mm = MultiMeshInstance3D.new()
	_ripple_mm.name = "GloomRaySurfaceRipples"
	_ripple_mm.top_level = true
	_ripple_mm.global_transform = Transform3D.IDENTITY
	_ripple_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = MAX_RIPPLES
	mm.mesh = _shared_ripple_mesh
	_ripple_mm.multimesh = mm
	_ripple_mm.material_override = _shared_ripple_mat
	add_child(_ripple_mm)

	var zero_xf := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	for i in range(MAX_RIPPLES):
		_ripples.append({"active": false})
		mm.set_instance_transform(i, zero_xf)
		mm.set_instance_color(i, Color(0.84, 0.96, 1.0, 0.0))


func set_swim_state(side_t: float, speed_mult: float, emerge_alpha: float) -> void:
	_side_t = clampf(side_t, 0.0, 1.0)
	_speed_mult = clampf(speed_mult, 0.5, 2.0)
	_emerge_alpha = clampf(emerge_alpha, 0.0, 1.0)


func _process(delta: float) -> void:
	super._process(delta)
	_tip_l_cd = maxf(0.0, _tip_l_cd - delta)
	_tip_r_cd = maxf(0.0, _tip_r_cd - delta)
	_update_wing_wave(delta)
	_check_wingtip_ripples()
	_update_ripples(delta)


func _update_wing_wave(delta: float) -> void:
	if _skeleton == null:
		return
	if _current_anim == "Dive":
		return

	# Muscular wave-like manta beat with arching body & tail humps breaching the surface
	_wing_phase += delta * 2.25 * _speed_mult
	var up_bias_scale := lerpf(1.0, -0.12, _side_t)
	var amp_scale := lerpf(1.0, 0.56, _side_t)

	var seg_bias := [0.06, 0.13, 0.16]
	var seg_amp := [0.18, 0.28, 0.34]
	var seg_lag := [0.0, 0.68, 1.36]

	for i in range(mini(_wing_l.size(), 3)):
		var idx := _wing_l[i]
		var ang: float = seg_bias[i] * up_bias_scale + seg_amp[i] * amp_scale * sin(_wing_phase - seg_lag[i])
		var rest_q := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(idx, rest_q * Quaternion(Vector3.RIGHT, ang))

	for i in range(mini(_wing_r.size(), 3)):
		var idx := _wing_r[i]
		var ang: float = seg_bias[i] * up_bias_scale + seg_amp[i] * amp_scale * sin(_wing_phase - seg_lag[i])
		var rest_q := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(idx, rest_q * Quaternion(Vector3.RIGHT, ang))

	for i in range(_tail_bones.size()):
		var idx := _tail_bones[i]
		var t_ang := 0.24 * sin(_wing_phase * 1.15 - float(i) * 0.95)
		var rest_q := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
		_skeleton.set_bone_pose_rotation(idx, rest_q * Quaternion(Vector3.RIGHT, t_ang))

	if _body_root_bone != -1 and _current_anim != "Hit":
		var rest_q := _skeleton.get_bone_rest(_body_root_bone).basis.get_rotation_quaternion()
		var pitch := -0.09 * cos(_wing_phase)
		_skeleton.set_bone_pose_rotation(_body_root_bone, rest_q * Quaternion(Vector3.RIGHT, pitch))


func _get_wingtip_world_pos(tip_idx: int) -> Vector3:
	if _skeleton == null or not _skeleton.is_inside_tree():
		return global_position
	var pose := _skeleton.get_bone_global_pose(tip_idx)
	var local_tip := pose.origin + pose.basis.y * 0.42
	return _skeleton.global_transform * local_tip


func _check_wingtip_ripples() -> void:
	if _skeleton == null or not is_inside_tree() or _burn_active or _emerge_alpha < 0.15:
		return
	if _side_t > 0.85:
		return

	if _wing_l.size() >= 3:
		var tip_l := _get_wingtip_world_pos(_wing_l[2])
		var crossed_up := _prev_tip_l_y < 0.08 and tip_l.y >= 0.08
		var crossed_down := _prev_tip_l_y >= 0.18 and tip_l.y < 0.18
		if (crossed_up or crossed_down or (tip_l.y >= 0.18 and _tip_l_cd <= 0.0)) and _tip_l_cd <= 0.0:
			_spawn_single_ripple(Vector2(tip_l.x, tip_l.z), 0.70, 2.75, 1.15, 0.78)
			_tip_l_cd = 0.26
		_prev_tip_l_y = tip_l.y

	if _wing_r.size() >= 3:
		var tip_r := _get_wingtip_world_pos(_wing_r[2])
		var crossed_up := _prev_tip_r_y < 0.08 and tip_r.y >= 0.08
		var crossed_down := _prev_tip_r_y >= 0.18 and tip_r.y < 0.18
		if (crossed_up or crossed_down or (tip_r.y >= 0.18 and _tip_r_cd <= 0.0)) and _tip_r_cd <= 0.0:
			_spawn_single_ripple(Vector2(tip_r.x, tip_r.z), 0.70, 2.75, 1.15, 0.78)
			_tip_r_cd = 0.26
		_prev_tip_r_y = tip_r.y


func _spawn_single_ripple(xz: Vector2, start_rad: float, end_rad: float, lifetime: float, alpha: float) -> void:
	var slot := -1
	var oldest_age := -1.0
	for i in range(MAX_RIPPLES):
		if not _ripples[i]["active"]:
			slot = i
			break
		if _ripples[i]["age"] > oldest_age:
			oldest_age = _ripples[i]["age"]
			slot = i
	if slot == -1:
		return

	_ripples[slot] = {
		"active": true,
		"xz": xz,
		"rot": randf_range(0.0, TAU),
		"age": 0.0,
		"lifetime": lifetime,
		"start_rad": start_rad,
		"end_rad": end_rad,
		"alpha": alpha,
	}


func _water_wave_height(x: float, z: float, t: float) -> float:
	var w1 := sin(x * 0.55 + t * 0.8) * cos(z * 0.50 - t * 0.65)
	var w2 := sin((x + z) * 0.95 - t * 1.15)
	return WATER_Y + w1 * 0.045 + w2 * 0.020


func _update_ripples(delta: float) -> void:
	if _ripple_mm == null:
		return
	var above_alpha := clampf(1.0 - _side_t * 1.15, 0.0, 1.0)
	var vis := is_visible_in_tree() and not _death_burn_done and above_alpha > 0.02 and _horizon_alpha > 0.01
	_ripple_mm.visible = vis
	if not vis:
		return
	var mm := _ripple_mm.multimesh
	var t_now := Time.get_ticks_msec() * 0.001
	var zero_xf := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)

	for i in range(MAX_RIPPLES):
		var r := _ripples[i]
		if not r["active"]:
			continue
		r["age"] += delta
		var life: float = r["lifetime"]
		if r["age"] >= life:
			r["active"] = false
			mm.set_instance_transform(i, zero_xf)
			mm.set_instance_color(i, Color(0.84, 0.96, 1.0, 0.0))
			continue

		var u: float = clampf(r["age"] / life, 0.0, 1.0)
		var ease_out := 1.0 - pow(1.0 - u, 2.0)
		var rad: float = lerpf(r["start_rad"], r["end_rad"], ease_out)
		var fade_in := smoothstep(0.0, 0.14, u)
		var fade_out := pow(1.0 - u, 1.4)
		var a: float = r["alpha"] * fade_in * fade_out * above_alpha * _emerge_alpha * _horizon_alpha

		var xz: Vector2 = r["xz"]
		var wy := _water_wave_height(xz.x, xz.y, t_now) + 0.12
		var b := Basis(Vector3.UP, float(r.get("rot", 0.0))).scaled(Vector3(rad, 1.0, rad))
		var xf := Transform3D(b, Vector3(xz.x, wy, xz.y))
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, Color(0.86, 0.96, 1.0, a))
