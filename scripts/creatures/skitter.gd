extends AbyssalCreature
class_name Skitter

const SKITTER_GLB := preload("res://assets/models/skitter.glb")
const TEX_ALBEDO := preload("res://assets/textures/skitter_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/skitter_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/skitter_roughness.png")

const EYE_LIGHT_COLOR := Color(0.28, 0.92, 1.0)
const WATER_Y := 0.0

const MAX_RIPPLES := 24

const FOOT_CONFIGS := [
	{"bone": "Foot_F_L", "len": 0.186, "group": "F"},
	{"bone": "Foot_F_R", "len": 0.186, "group": "F"},
	{"bone": "Foot_M_L", "len": 0.227, "group": "M"},
	{"bone": "Foot_M_R", "len": 0.227, "group": "M"},
	{"bone": "Foot_R_L", "len": 0.280, "group": "R"},
	{"bone": "Foot_R_R", "len": 0.280, "group": "R"},
]

var _skeleton: Skeleton3D
var _foot_bones: Array[Dictionary] = []

var _ripple_mm: MultiMeshInstance3D
var _ripples: Array[Dictionary] = []
var _prev_anim_pos: float = -1.0
var _prev_anim_name: String = ""
var _paused_mode: bool = false

static var _shared_ripple_mesh: PlaneMesh = null
static var _shared_ripple_mat: StandardMaterial3D = null


func _ready() -> void:
	_init_creature(
		SKITTER_GLB,
		"Skate",
		"Attack",
		"Hit",
		2.4,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		3.1,
		Color(0.38, 0.92, 1.0),
		0.84,
		2.2
	)
	set_surface_style(2.6, 0.52, 0.55, 11.0, 0.50, 0.88, 0.85, 0.82, 1.0)
	_add_bio_halo(Vector3(0.0, 0.56, 0.84), 0.68, EYE_LIGHT_COLOR, 0.40)
	if _anim_player != null:
		if _anim_player.has_animation("Skate"):
			_anim_player.get_animation("Skate").loop_mode = Animation.LOOP_LINEAR
		if _anim_player.has_animation("Pause"):
			_anim_player.get_animation("Pause").loop_mode = Animation.LOOP_LINEAR
		for one_shot in ["Attack", "Hit"]:
			if _anim_player.has_animation(one_shot):
				_anim_player.get_animation(one_shot).loop_mode = Animation.LOOP_NONE

	var skels := _model_root.find_children("", "Skeleton3D", true, false)
	if not skels.is_empty():
		_skeleton = skels[0] as Skeleton3D
		for cfg in FOOT_CONFIGS:
			var b_idx := _skeleton.find_bone(cfg["bone"])
			if b_idx != -1:
				_foot_bones.append({
					"idx": b_idx,
					"len": cfg["len"],
					"group": cfg["group"],
					"name": cfg["bone"],
				})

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
	_ripple_mm.name = "SkitterWaterRipples"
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


func _water_wave_height(x: float, z: float, t: float) -> float:
	var w1 := sin(x * 0.55 + t * 0.8) * cos(z * 0.50 - t * 0.65)
	var w2 := sin((x + z) * 0.95 - t * 1.15)
	return WATER_Y + w1 * 0.045 + w2 * 0.020


func _get_foot_world_pos(foot_info: Dictionary) -> Vector3:
	if _skeleton == null:
		return global_position
	var pose := _skeleton.get_bone_global_pose(foot_info["idx"])
	var local_tip := pose.origin + pose.basis.y * float(foot_info["len"])
	return _skeleton.global_transform * local_tip


func spawn_push_ripples(groups: Array[String], start_rad: float = 0.07, end_rad: float = 0.36, lifetime: float = 0.62, alpha: float = 0.78) -> void:
	if _skeleton == null or _ripple_mm == null or _burn_active:
		return
	for fi in _foot_bones:
		if fi["group"] in groups:
			var wp := _get_foot_world_pos(fi)
			_spawn_single_ripple(Vector2(wp.x, wp.z), start_rad, end_rad, lifetime, alpha)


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


func _process(delta: float) -> void:
	super._process(delta)
	_check_animation_push_ripples()
	_update_ripples(delta)


func _check_animation_push_ripples() -> void:
	if _anim_player == null or not _anim_player.is_playing():
		return
	var cur := String(_anim_player.current_animation)
	var pos := _anim_player.current_animation_position
	if cur != _prev_anim_name:
		_prev_anim_pos = -0.001
		_prev_anim_name = cur

	var wrapped := pos < _prev_anim_pos
	if cur == "Skate":
		if _crossed_time(_prev_anim_pos, pos, 0.03, wrapped):
			spawn_push_ripples(["M"], 0.08, 0.40, 0.62, 0.85)
		if _crossed_time(_prev_anim_pos, pos, 0.09, wrapped):
			spawn_push_ripples(["R"], 0.07, 0.34, 0.56, 0.72)
	elif cur == "Pause":
		if _crossed_time(_prev_anim_pos, pos, 0.22, wrapped):
			_spawn_foot_by_name("Foot_F_L", 0.055, 0.25, 0.45, 0.55)
		if _crossed_time(_prev_anim_pos, pos, 0.52, wrapped):
			_spawn_foot_by_name("Foot_M_R", 0.055, 0.27, 0.45, 0.55)
		if _crossed_time(_prev_anim_pos, pos, 0.78, wrapped):
			_spawn_foot_by_name("Foot_R_L", 0.055, 0.24, 0.45, 0.50)
	elif cur == "Attack":
		if _crossed_time(_prev_anim_pos, pos, 0.04, false):
			spawn_push_ripples(["R"], 0.08, 0.42, 0.65, 0.85)
		if _crossed_time(_prev_anim_pos, pos, 0.36, false):
			spawn_push_ripples(["M"], 0.08, 0.46, 0.68, 0.90)
	elif cur == "Hit":
		if _crossed_time(_prev_anim_pos, pos, 0.05, false):
			spawn_push_ripples(["F", "M", "R"], 0.075, 0.40, 0.62, 0.85)

	_prev_anim_pos = pos


func _spawn_foot_by_name(bone_name: String, start_rad: float, end_rad: float, lifetime: float, alpha: float) -> void:
	if _burn_active:
		return
	for fi in _foot_bones:
		if fi["name"] == bone_name:
			var wp := _get_foot_world_pos(fi)
			_spawn_single_ripple(Vector2(wp.x, wp.z), start_rad, end_rad, lifetime, alpha)
			return


func _crossed_time(prev_t: float, cur_t: float, target_t: float, wrapped: bool) -> bool:
	if wrapped:
		return cur_t >= target_t or prev_t < target_t
	return prev_t < target_t and cur_t >= target_t


func _update_ripples(delta: float) -> void:
	if _ripple_mm == null:
		return
	var vis := is_visible_in_tree() and not _death_burn_done and _horizon_alpha > 0.01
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
		var fade_out := pow(1.0 - u, 1.35)
		var a: float = r["alpha"] * fade_in * fade_out * _horizon_alpha

		var xz: Vector2 = r["xz"]
		var wy := _water_wave_height(xz.x, xz.y, t_now) + 0.12
		var b := Basis(Vector3.UP, float(r.get("rot", 0.0))).scaled(Vector3(rad, 1.0, rad))
		var xf := Transform3D(b, Vector3(xz.x, wy, xz.y))
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, Color(0.86, 0.96, 1.0, a))


func play_skate() -> void:
	_paused_mode = false
	play_primary()


func play_pause() -> void:
	_paused_mode = true
	_current_anim = "Pause"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Pause"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.play("Pause", 0.12)
	animation_state_changed.emit("Pause")


func play_attack() -> void:
	_paused_mode = false
	play_secondary()


func _on_animation_finished(anim_name: StringName) -> void:
	var s := String(anim_name)
	if s == "Attack" or s == "Hit":
		if _paused_mode:
			play_pause()
		else:
			play_primary()
