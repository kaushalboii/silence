extends Node3D
class_name Creature

enum Type {
	DRIFTER = 0,
	LURKER = 1,
	EEL = 1,
	MOTH = 2,
	EMBER_MOTH = 3,
	MOSSBACK = 4,
	SKITTER = 5,
	GLOOM_RAY = 6,
	ABYSSAL_MAW = 7,
}

const SHADOW_EEL_SCRIPT := preload("res://scripts/creatures/shadow_eel.gd")
const LANTERN_ANGLER_SCRIPT := preload("res://scripts/creatures/lantern_angler.gd")
const GLOOM_RAY_SCRIPT := preload("res://scripts/creatures/gloom_ray.gd")
const EMBER_MOTH_SCRIPT := preload("res://scripts/creatures/ember_moth.gd")
const MOSSBACK_SCRIPT := preload("res://scripts/creatures/mossback.gd")
const SKITTER_SCRIPT := preload("res://scripts/creatures/skitter.gd")
const ABYSSAL_MAW_SCRIPT := preload("res://scripts/creatures/abyssal_maw.gd")

var kind: Type = Type.DRIFTER
var hp: float = 0.6
var max_hp: float = 0.6
var speed: float = 1.4
var hit_radius: float = 0.9
var is_burning_now: bool = false
var is_illuminated_now: bool = false
var dying: bool = false
var dead: bool = false
var reached_target: bool = false
var deflect_tink_cooldown: float = 0.0
var deflect_spark_accum: float = 0.0
var was_deflected: bool = false

var _target_pos: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _phase: float = 0.0
var _curve_amp: float = 1.6
var _curve_freq: float = 1.7
var _dying_timer: float = 0.0
var _dawn_sinking: bool = false
var _dawn_retreat_dir: Vector3 = Vector3.ZERO
var _dawn_retreat_t: float = 0.0
var tutorial_harmless: bool = false
var speed_scale: float = 1.0

# Natural pathing, speed variance & light-recoil state
var _base_kind_speed: float = 1.4
var _noise_seed: float = 0.0
var _flank_bias: float = 0.0
var _current_velocity: Vector3 = Vector3.ZERO
var _current_speed: float = 0.0
var _smoothed_heading: Vector3 = Vector3.FORWARD
var _anim_phase: float = 0.0
var _anim_sub_phase: float = 0.0

var _recoil_timer: float = 0.0
var _recoil_cooldown: float = 0.0
var _recoil_dir: Vector3 = Vector3.ZERO
var _flinch_roll_sign: float = 1.0
var _hit_anim_cooldown: float = 0.0

# Attack / Dive on reaching island
var _attacking: bool = false
var _attack_timer: float = 0.0
var _attack_impact_time: float = 0.32
var _attack_end_time: float = 0.62
var _attack_impacted: bool = false
var _attack_impact_sent: bool = false

var smoulder_accum: float = 0.0
var steam_accum: float = 0.0
var steam_sfx_cooldown: float = 0.0
var was_burning_hit: bool = false

const EMERGE_EYES_DURATION := 0.55
const EMERGE_BODY_FADE_DURATION := 0.55
const RECOIL_DURATION := 0.45
const RECOIL_COOLDOWN := 1.65
const SIDE_HORIZON_FADE_WIDTH := 4.5

# Visual node refs
var _body_root: Node3D
var _visual: AbyssalCreature
var _body_mats: Array[ShaderMaterial] = []
var _body_part_mats: Array[ShaderMaterial] = []
var _body_visual_nodes: Array[Node3D] = []
var _burn_blend: float = 0.0
var _beam_lit_blend: float = 0.0
var _hit_flash: float = 0.0
var _hit_flash_spike: float = 0.0
var _closeness_01: float = 0.0
var _emerge_reveal_boost: float = 0.0
var _emerge_body_alpha: float = 0.0
var _emerge_eye_alpha: float = 0.25
var _horizon_alpha: float = 1.0
var _eff_horizon_vis: float = 1.0

# Drifter / Surface (Shadow Eel, Mossback, Skitter, Gloom Ray)
var _drifter_wake: MeshInstance3D
var _drifter_wake_mat: StandardMaterial3D
var _surface_shadow: MeshInstance3D
var _surface_shadow_mat: StandardMaterial3D
var _drifter_heading: Vector3 = Vector3.FORWARD
var _drifter_scurve_freq: float = 1.65
var _drifter_scurve_amp: float = 1.05
var _drifter_dive_cooldown: float = 4.0
var _drifter_dive_timer: float = 0.0
var _drifter_dive_duration: float = 1.5
var _drifter_dive_depth_t: float = 0.0
var _drifter_dive_angle_shift: float = 0.0
var _drifter_submerged: bool = false
var _dive_ripple_mm: MultiMesh
var _dive_ripple_mmi: MultiMeshInstance3D
var _dive_ripple_mat: StandardMaterial3D
var _dive_ripples: Array[Dictionary] = []
var _dive_ripple_emit_accum: float = 0.0
var _wake_ripple_emit_accum: float = 0.0

# Mossback specifics (4s surfaced, 3s submerged)
const MOSSBACK_SURFACE_DUR := 4.0
const MOSSBACK_DIVE_DUR := 3.0
const MOSSBACK_EYE_OPEN_DIST := 9.5
var _mossback_phase: String = "surface"
var _mossback_timer: float = 0.0
var _mossback_submerged: bool = false

# Skitter specifics (fast darts + brief pauses)
var _skitter_state: String = "dart"
var _skitter_timer: float = 0.35
var _skitter_dir: Vector3 = Vector3.FORWARD

# Lurker (underwater Lantern Angler) specifics
enum LurkerState { CRUISE = 0, HOVER = 1, LUNGE = 2 }
var _lurker_surface_ghost: Node3D
var _lurker_ghost_shadow_mesh: MeshInstance3D
var _lurker_ghost_shadow_mat: StandardMaterial3D
var _lurker_ghost_lure_mat: StandardMaterial3D
var _lurker_surface_hit: Vector3 = Vector3.ZERO
var _lurker_state: int = LurkerState.CRUISE
var _lurker_state_timer: float = 2.0
var _lurker_speed_mult: float = 0.85
var _lurker_zigzag_freq: float = 1.2
var _lurker_zigzag_amp: float = 1.65

# Flying (original Moth & Ember Moth) specifics
enum MothState { FLIGHT = 0, PAUSE = 1, DART = 2 }
var _left_wing: Node3D
var _right_wing: Node3D
var _moth_wing_mats: Array[ShaderMaterial] = []
var _moth_eye_mats: Array[ShaderMaterial] = []
var _moth_eye_halos: Array[MeshInstance3D] = []
var _moth_eye_halo_mats: Array[StandardMaterial3D] = []
var _moth_shadow: MeshInstance3D
var _moth_shadow_mat: StandardMaterial3D
var _moth_flutter_seed: float = 0.0
var _moth_state: int = MothState.FLIGHT
var _moth_state_timer: float = 1.0
var _moth_orbit_dir: float = 1.0
var _moth_orbit_strength: float = 1.0
var _moth_speed_mult: float = 1.0
var _moth_dart_dir: Vector3 = Vector3.ZERO
var _moth_flutter_pos_phase: float = 0.0

# Shared static caches
static var _path_noise: FastNoiseLite = null
static var _dive_ripple_tex: ImageTexture = null
static var _white_foam_tex: ImageTexture = null
static var _soft_disc_tex: GradientTexture2D = null
static var _rim_shader: Shader = null
static var _moth_wing_shader: Shader = null
static var _moth_wing_tex: ImageTexture = null
static var _drifter_wake_tex: ImageTexture = null
static var _lurker_ghost_tex: ImageTexture = null
static var _ray_shadow_tex: ImageTexture = null
static var _eel_shadow_tex: ImageTexture = null
static var _mossback_shadow_tex: ImageTexture = null
static var _skitter_shadow_tex: ImageTexture = null

static var _moth_body_mesh: ArrayMesh = null
static var _moth_wing_l_mesh: ArrayMesh = null
static var _moth_wing_r_mesh: ArrayMesh = null
static var _moth_antenna_mesh: ArrayMesh = null


static func _get_soft_disc_tex() -> GradientTexture2D:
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
		_soft_disc_tex.width = 64
		_soft_disc_tex.height = 64
	return _soft_disc_tex


static func _get_drifter_wake_tex() -> ImageTexture:
	if _drifter_wake_tex != null:
		return _drifter_wake_tex
	var w := 128
	var h := 192
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 4041
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.095
	noise.fractal_octaves = 3

	for py in h:
		var v := float(py) / float(h - 1)
		var along := clampf((v - 0.06) / 0.94, 0.0, 1.0)
		var arm_x := 0.14 + along * 0.34
		var arm_width := 0.070 + along * 0.095
		var len_fade := smoothstep_f(0.02, 0.12, v) * (1.0 - smoothstep_f(0.66, 1.0, v))
		# Diagonal churning foam waves breaking outward off each hump (prow, hump 1, hump 2, rear)
		for px in w:
			var u := float(px) / float(w - 1)
			var dx := absf(u - 0.5)
			var n := 0.5 + 0.5 * noise.get_noise_2d(float(px) * 1.9, float(py) * 1.3)
			var n2 := 0.5 + 0.5 * noise.get_noise_2d(float(px) * 4.2 + 31.0, float(py) * 2.8)
			var turb := smoothstep_f(0.32, 0.76, n * 0.55 + n2 * 0.45 + 0.06)

			# Outer V-arms flaring from bow & humps
			var arm_dist := absf(dx - arm_x)
			var arm := (1.0 - smoothstep_f(arm_width * 0.12, arm_width * (0.95 + n * 0.55), arm_dist)) * turb
			var inner_arm_x := arm_x * 0.66
			var inner_arm := (1.0 - smoothstep_f(0.012, arm_width * 0.68, absf(dx - inner_arm_x))) * 0.75 * turb

			# Breaking surf chevrons flaring outward from each breaching hump
			var hump_foam := 0.0
			for hv in [0.18, 0.36, 0.54, 0.72]:
				var chevron_v: float = float(hv) + maxf(0.0, dx - 0.10) * 0.48
				var dv := absf(v - chevron_v)
				if dv < 0.065:
					var crest := 1.0 - smoothstep_f(0.008, 0.065, dv)
					var flank_span := smoothstep_f(0.08, 0.17, dx) * (1.0 - smoothstep_f(0.28, 0.44, dx))
					hump_foam = maxf(hump_foam, crest * flank_span * (0.45 + 0.55 * turb))

			# Heavy churning bow wave pushed ahead of monster prow
			var bow_curve_v := 0.048 + dx * dx * 1.35
			var bow := (1.0 - smoothstep_f(0.0, 0.055, absf(v - bow_curve_v))) * (1.0 - smoothstep_f(0.18, 0.40, dx)) * (0.45 + 0.55 * turb)
			var bow2 := (1.0 - smoothstep_f(0.0, 0.045, absf(v - (bow_curve_v + 0.052)))) * (1.0 - smoothstep_f(0.14, 0.34, dx)) * 0.55 * turb

			# Keep center body shadow area clear of mist ahead of stern so 2x dark shadow stays bold!
			var stern_t := smoothstep_f(0.62, 0.88, v)
			var center_clear := lerpf(smoothstep_f(0.11, 0.24, dx), 1.0, stern_t)
			var stern_boil := stern_t * (1.0 - smoothstep_f(0.04, 0.22, dx)) * (1.0 - smoothstep_f(0.78, 0.99, v)) * turb * 0.82

			var edge_u := 1.0 - smoothstep_f(0.38, 0.495, dx)
			var edge_v := smoothstep_f(0.01, 0.04, v) * (1.0 - smoothstep_f(0.78, 0.99, v))
			var body_foam := (maxf(maxf(arm, inner_arm), hump_foam) * center_clear + stern_boil) * len_fade
			var alpha := clampf((body_foam + (bow + bow2) * 0.96) * edge_u * edge_v, 0.0, 0.96)
			var bright := clampf(0.86 + 0.14 * (arm + bow * 0.4 + hump_foam * 0.35), 0.82, 1.0)
			img.set_pixel(px, py, Color(bright * 0.88, bright * 0.96, bright, alpha))

	_drifter_wake_tex = ImageTexture.create_from_image(img)
	return _drifter_wake_tex


static func _get_white_foam_tex() -> ImageTexture:
	if _white_foam_tex != null:
		return _white_foam_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 6209
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.11
	noise.fractal_octaves = 3
	for py in sz:
		var v := (float(py) + 0.5) / float(sz) * 2.0 - 1.0
		for px in sz:
			var u := (float(px) + 0.5) / float(sz) * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var n := 0.5 + 0.5 * noise.get_noise_2d(float(px) * 1.5, float(py) * 1.5)
			var n2 := 0.5 + 0.5 * noise.get_noise_2d(float(px) * 3.1 + 19.0, float(py) * 3.1)
			var warped_r := r + (n - 0.5) * 0.34 + (n2 - 0.5) * 0.16
			var surf_cloud := (1.0 - smoothstep_f(0.12, 0.86, warped_r))
			var lacy := smoothstep_f(0.22, 0.72, n * 0.58 + n2 * 0.42 + 0.14)
			var hard_edge := 1.0 - smoothstep_f(0.76, 0.98, r)
			var alpha := clampf(surf_cloud * lacy * hard_edge * 0.92, 0.0, 0.94)
			img.set_pixel(px, py, Color(0.88, 0.96, 1.0, alpha))
	_white_foam_tex = ImageTexture.create_from_image(img)
	return _white_foam_tex


static func _get_eel_shadow_tex() -> ImageTexture:
	if _eel_shadow_tex != null:
		return _eel_shadow_tex
	var w := 96
	var h := 144
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		var v := float(py) / float(h - 1) # 0=head, 1=tail
		var center_u := 0.5 + 0.10 * sin(v * 9.5)
		var env := smoothstep_f(0.02, 0.14, v) * (1.0 - smoothstep_f(0.76, 0.99, v))
		var hw := lerpf(0.28, 0.56, smoothstep_f(0.04, 0.24, v)) * (1.0 - 0.48 * smoothstep_f(0.52, 0.98, v))
		for px in w:
			var u := float(px) / float(w - 1)
			var dx := absf(u - center_u) * 2.0
			var a := (1.0 - smoothstep_f(hw * 0.48, maxf(0.05, hw * 1.45), dx)) * env * 0.98
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	_eel_shadow_tex = ImageTexture.create_from_image(img)
	return _eel_shadow_tex


static func _get_mossback_shadow_tex() -> ImageTexture:
	if _mossback_shadow_tex != null:
		return _mossback_shadow_tex
	var w := 112
	var h := 112
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		var v := float(py) / float(h - 1)
		for px in w:
			var u := float(px) / float(w - 1)
			var dx := absf(u - 0.5) * 2.0
			var dy := (v - 0.48) * 2.0
			var shell_r := sqrt(dx * dx * 0.96 + dy * dy * 0.88)
			var shell_a := 1.0 - smoothstep_f(0.54, 0.92, shell_r)
			# Broad front flipper shadows
			var fl_d := Vector2((dx - 0.68) * 1.40, (v - 0.38) * 2.5).length()
			var fl_a := 1.0 - smoothstep_f(0.24, 0.62, fl_d)
			# Rear flipper shadows
			var rl_d := Vector2((dx - 0.48) * 1.70, (v - 0.78) * 2.3).length()
			var rl_a := 1.0 - smoothstep_f(0.18, 0.52, rl_d)
			var a := maxf(shell_a, maxf(fl_a * 0.88, rl_a * 0.80))
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	_mossback_shadow_tex = ImageTexture.create_from_image(img)
	return _mossback_shadow_tex


static func _get_skitter_shadow_tex() -> ImageTexture:
	if _skitter_shadow_tex != null:
		return _skitter_shadow_tex
	var w := 112
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		var v := float(py) / float(h - 1)
		for px in w:
			var u := float(px) / float(w - 1)
			var dx := absf(u - 0.5) * 2.0
			var dy := (v - 0.50) * 2.0
			# Thick central body shadow (~2x body width) + splayed leg-shadow lobes
			var core_r := sqrt(dx * dx * 1.35 + dy * dy * 0.88)
			var core_a := 1.0 - smoothstep_f(0.42, 0.82, core_r)
			var leg_lobe := 0.0
			for lv in [0.24, 0.48, 0.74]:
				var ld := Vector2((dx - 0.68) * 1.30, (v - lv) * 3.6).length()
				leg_lobe = maxf(leg_lobe, (1.0 - smoothstep_f(0.20, 0.56, ld)) * 0.72)
			var a := maxf(core_a, leg_lobe)
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	_skitter_shadow_tex = ImageTexture.create_from_image(img)
	return _skitter_shadow_tex


static func _get_ray_shadow_tex() -> ImageTexture:
	if _ray_shadow_tex != null:
		return _ray_shadow_tex
	var w := 112
	var h := 112
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		var v := float(py) / float(h - 1) # 0 = nose, 1 = tail
		for px in w:
			var u := float(px) / float(w - 1)
			var dx := absf(u - 0.5) * 2.0 # 0..1
			var body_hw := 0.0
			if v >= 0.04 and v <= 0.74:
				var m := (v - 0.04) / 0.70
				if m < 0.44:
					body_hw = lerpf(0.16, 0.98, pow(m / 0.44, 0.65))
				else:
					body_hw = lerpf(0.98, 0.22, pow((m - 0.44) / 0.56, 0.88))
			elif v > 0.74 and v <= 0.98:
				var tm := (v - 0.74) / 0.24
				body_hw = lerpf(0.20, 0.06, tm)
			var a := 0.0
			if body_hw > 0.01:
				a = (1.0 - smoothstep_f(body_hw * 0.52, body_hw, dx)) * (0.98 if v < 0.74 else 0.76)
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	_ray_shadow_tex = ImageTexture.create_from_image(img)
	return _ray_shadow_tex


static func _get_lurker_ghost_tex() -> ImageTexture:
	if _lurker_ghost_tex != null:
		return _lurker_ghost_tex
	var w := 96
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		var v := float(py) / float(h - 1)
		for px in w:
			var u := float(px) / float(w - 1)
			var dx := absf(u - 0.5) * 2.0
			var body_v := (v - 0.22) / 0.72
			var half_w := 0.0
			if body_v >= 0.0 and body_v <= 1.0:
				half_w = sin(pow(body_v, 0.62) * PI) * 0.68
				if body_v > 0.82:
					half_w = maxf(half_w, (body_v - 0.82) / 0.18 * 0.42)
			var body_alpha := 1.0 - smoothstep_f(half_w * 0.55, maxf(0.02, half_w), dx) if half_w > 0.01 else 0.0
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(body_alpha * 0.85, 0.0, 1.0)))
	_lurker_ghost_tex = ImageTexture.create_from_image(img)
	return _lurker_ghost_tex


static func _get_dive_ripple_tex() -> ImageTexture:
	if _dive_ripple_tex != null:
		return _dive_ripple_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for py in sz:
		var v := (float(py) + 0.5) / float(sz) * 2.0 - 1.0
		for px in sz:
			var u := (float(px) + 0.5) / float(sz) * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var outer := (1.0 - smoothstep_f(0.02, 0.14, absf(r - 0.80))) * 0.92
			var inner := (1.0 - smoothstep_f(0.02, 0.12, absf(r - 0.52))) * 0.52
			var alpha := clampf(maxf(outer, inner) * (1.0 - smoothstep_f(0.88, 1.0, r)), 0.0, 1.0)
			img.set_pixel(px, py, Color(0.80, 0.94, 1.0, alpha))
	_dive_ripple_tex = ImageTexture.create_from_image(img)
	return _dive_ripple_tex


static func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _get_path_noise() -> FastNoiseLite:
	if _path_noise == null:
		_path_noise = FastNoiseLite.new()
		_path_noise.seed = 9187
		_path_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_path_noise.frequency = 0.28
		_path_noise.fractal_octaves = 2
	return _path_noise


func _sample_path_noise(t_offset: float, rate: float = 0.25) -> float:
	return _get_path_noise().get_noise_2d(_age * rate + _noise_seed + t_offset, _noise_seed * 0.37)


func is_surface_type() -> bool:
	return kind == Type.DRIFTER or kind == Type.MOSSBACK or kind == Type.SKITTER or kind == Type.GLOOM_RAY


func is_flying_type() -> bool:
	return kind == Type.MOTH or kind == Type.EMBER_MOTH


func is_underwater_type() -> bool:
	return kind == Type.LURKER


func setup(p_kind: Type, spawn_pos: Vector3, target_pos: Vector3) -> void:
	kind = p_kind
	global_position = spawn_pos
	_target_pos = target_pos
	_phase = randf_range(0.0, TAU)
	_anim_phase = _phase
	_anim_sub_phase = randf_range(0.0, TAU)
	_noise_seed = randf_range(0.0, 10000.0)
	_flank_bias = randf_range(-1.0, 1.0)
	_moth_flutter_seed = randf_range(0.0, TAU)
	_moth_flutter_pos_phase = _moth_flutter_seed
	_body_root = Node3D.new()
	add_child(_body_root)

	match kind:
		Type.DRIFTER:
			hp = 0.6
			max_hp = 0.6
			_base_kind_speed = 1.4
			speed = _base_kind_speed * randf_range(0.75, 1.25)
			hit_radius = 0.95
			_attack_impact_time = 0.38
			_attack_end_time = 0.78
			_drifter_scurve_freq = randf_range(1.45, 2.15)
			_drifter_scurve_amp = randf_range(0.85, 1.35)
			_drifter_dive_cooldown = randf_range(3.2, 6.2)
			var init_dir := Vector3(-spawn_pos.x, 0.0, -spawn_pos.z)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.FORWARD
			_drifter_heading = _smoothed_heading
			_build_shadow_eel()

		Type.LURKER:
			hp = 1.2
			max_hp = 1.2
			_base_kind_speed = 1.2
			speed = _base_kind_speed * randf_range(0.75, 1.25)
			hit_radius = 0.85
			_attack_impact_time = 0.32
			_attack_end_time = 0.60
			_lurker_state = LurkerState.CRUISE
			_lurker_state_timer = randf_range(1.6, 2.8)
			_lurker_speed_mult = 0.85
			_lurker_zigzag_freq = randf_range(0.95, 1.45)
			_lurker_zigzag_amp = randf_range(1.25, 2.05)
			var init_dir := (target_pos - spawn_pos)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.UP
			_build_lantern_angler()

		Type.MOTH:
			hp = 0.4
			max_hp = 0.4
			_base_kind_speed = 1.9
			speed = _base_kind_speed * randf_range(0.75, 1.25)
			hit_radius = 0.9
			_curve_amp = randf_range(1.4, 2.5)
			_curve_freq = randf_range(1.3, 2.1)
			_moth_state = MothState.FLIGHT
			_moth_state_timer = randf_range(0.7, 1.5)
			_moth_orbit_dir = 1.0 if randf() < 0.5 else -1.0
			_moth_orbit_strength = randf_range(0.90, 1.35)
			_moth_speed_mult = 1.0
			var init_dir := (target_pos - spawn_pos)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.FORWARD
			_build_moth()

		Type.EMBER_MOTH:
			hp = 0.22
			max_hp = 0.22
			_base_kind_speed = 2.15
			speed = _base_kind_speed * randf_range(0.85, 1.20)
			hit_radius = 0.75
			_attack_impact_time = 0.24
			_attack_end_time = 0.46
			_curve_amp = randf_range(1.6, 2.8)
			_curve_freq = randf_range(1.6, 2.4)
			_moth_state = MothState.FLIGHT
			_moth_state_timer = randf_range(0.5, 1.1)
			_moth_orbit_dir = 1.0 if randf() < 0.5 else -1.0
			_moth_orbit_strength = randf_range(0.95, 1.45)
			_moth_speed_mult = 1.0
			var init_dir := (target_pos - spawn_pos)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.FORWARD
			_build_ember_moth()

		Type.MOSSBACK:
			hp = 1.8 # 3x Shadow Eel health
			max_hp = 1.8
			_base_kind_speed = 0.58
			speed = _base_kind_speed * randf_range(0.88, 1.12)
			hit_radius = 1.45
			_attack_impact_time = 0.42
			_attack_end_time = 0.80
			_mossback_phase = "surface"
			_mossback_timer = randf_range(0.0, 1.2)
			_mossback_submerged = false
			var init_dir := Vector3(-spawn_pos.x, 0.0, -spawn_pos.z)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.FORWARD
			_drifter_heading = _smoothed_heading
			_build_mossback()

		Type.SKITTER:
			hp = 0.3 # 0.5x Shadow Eel health
			max_hp = 0.3
			_base_kind_speed = 5.2
			speed = _base_kind_speed * randf_range(0.90, 1.16)
			hit_radius = 0.55
			_attack_impact_time = 0.32
			_attack_end_time = 0.60
			_skitter_state = "dart"
			_skitter_timer = randf_range(0.14, 0.28)
			var init_dir := Vector3(-spawn_pos.x, 0.0, -spawn_pos.z)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.FORWARD
			_skitter_dir = _smoothed_heading
			_drifter_heading = _smoothed_heading
			_build_skitter()

		Type.GLOOM_RAY:
			hp = 0.4
			max_hp = 0.4
			_base_kind_speed = 1.65
			speed = _base_kind_speed * randf_range(0.82, 1.18)
			hit_radius = 1.05
			_attack_impact_time = 0.40
			_attack_end_time = 0.78
			var init_dir := Vector3(-spawn_pos.x, 0.0, -spawn_pos.z)
			_smoothed_heading = init_dir.normalized() if init_dir.length_squared() > 0.001 else Vector3.FORWARD
			_drifter_heading = _smoothed_heading
			_build_gloom_ray()

	_current_speed = speed
	_current_velocity = _smoothed_heading * speed
	_orient_body_root(_smoothed_heading, Vector3.UP)
	_update_emergence_state(0.0)


func set_flank_bias(bias: float) -> void:
	_flank_bias = clampf(bias, -1.25, 1.25)


func is_submerged() -> bool:
	if kind == Type.DRIFTER:
		return _drifter_submerged
	if kind == Type.MOSSBACK:
		return _mossback_submerged
	return false


func get_current_velocity() -> Vector3:
	return _current_velocity


func get_size_scale() -> float:
	match kind:
		Type.SKITTER:
			return 0.55
		Type.EMBER_MOTH:
			return 0.65
		Type.MOTH:
			return 0.95
		Type.GLOOM_RAY:
			return 1.10
		Type.DRIFTER:
			return 1.15
		Type.LURKER:
			return 1.35
		Type.MOSSBACK:
			return 1.75
	return 1.0


func get_ember_tint() -> Color:
	if kind == Type.EMBER_MOTH:
		return Color(1.0, 0.58, 0.16)
	if kind == Type.MOSSBACK:
		return Color(0.95, 0.68, 0.22)
	return Color(1.0, 0.55, 0.18)


func get_kill_pos() -> Vector3:
	if is_inside_tree() and _body_root:
		var p := _body_root.global_position
		if is_surface_type():
			return p + Vector3(0.0, 2.35 if kind == Type.MOSSBACK else 0.55, 0.0)
		return p
	return global_position


func consume_attack_impact() -> bool:
	if _attack_impacted and not _attack_impact_sent:
		_attack_impact_sent = true
		return true
	return false


func has_attack_impacted() -> bool:
	return _attack_impact_sent


func on_beam_hit(beam_dir: Vector3, lamp_pos: Vector3) -> void:
	if dying or dead or _dawn_sinking or is_submerged():
		return
	if _visual != null and not _attacking and _hit_anim_cooldown <= 0.0 and _visual.get_current_anim() != "Surface":
		_hit_anim_cooldown = 0.75
		_visual.play_hit()

	if _recoil_cooldown > 0.0 or _recoil_timer > 0.0:
		return

	_recoil_timer = RECOIL_DURATION
	_recoil_cooldown = RECOIL_COOLDOWN
	_flinch_roll_sign = 1.0 if randf() < 0.5 else -1.0

	var to_c := global_position - lamp_pos
	var b_dir := beam_dir.normalized() if beam_dir.length_squared() > 0.001 else Vector3.RIGHT

	if is_surface_type():
		to_c = Vector3(global_position.x, 0.0, global_position.z)
		var b_xz := Vector3(b_dir.x, 0.0, b_dir.z)
		if b_xz.length_squared() < 0.001:
			b_xz = to_c
		b_xz = b_xz.normalized()
		var away_xz := to_c.normalized() if to_c.length_squared() > 0.001 else b_xz
		var out_beam := to_c - b_xz * to_c.dot(b_xz)
		var side_vec := Vector3(-b_xz.z, 0.0, b_xz.x) * _flinch_roll_sign
		if out_beam.length() < 0.45:
			out_beam = side_vec
		else:
			out_beam = (out_beam.normalized() + side_vec * 0.45).normalized()
		_recoil_dir = (out_beam * 0.80 + away_xz * 0.60).normalized()
	elif kind == Type.LURKER:
		var away := (global_position - _target_pos)
		away.z *= 0.25
		if away.length_squared() < 0.001:
			away = Vector3(signf(global_position.x), -0.5, 0.0)
		away = away.normalized()
		var out_beam := to_c - b_dir * to_c.dot(b_dir)
		out_beam.z *= 0.25
		var side_vec := Vector3(-b_dir.y, b_dir.x, 0.0)
		if side_vec.length_squared() < 0.01:
			side_vec = Vector3.RIGHT
		side_vec = side_vec.normalized() * _flinch_roll_sign
		if out_beam.length() < 0.45:
			out_beam = side_vec
		else:
			out_beam = (out_beam.normalized() + side_vec * 0.4).normalized()
		var rdir := (out_beam * 0.78 + away * 0.62)
		if global_position.y > -2.0 and rdir.y > 0.0:
			rdir.y = -0.35
		_recoil_dir = rdir.normalized()
		if _lurker_state == LurkerState.HOVER:
			_lurker_state = LurkerState.CRUISE
			_lurker_state_timer = randf_range(1.2, 2.2)
	else:
		# Flying (original Moth / Ember Moth): 3D lateral + away recoil
		var away := to_c.normalized() if to_c.length_squared() > 0.001 else Vector3.UP
		var out_beam := to_c - b_dir * to_c.dot(b_dir)
		var side_vec := b_dir.cross(Vector3.UP)
		if side_vec.length_squared() < 0.01:
			side_vec = Vector3.RIGHT
		side_vec = side_vec.normalized() * _flinch_roll_sign
		if out_beam.length() < 0.45:
			out_beam = (side_vec + Vector3(0.0, 0.35, 0.0)).normalized()
		else:
			out_beam = (out_beam.normalized() + side_vec * 0.35).normalized()
		var rdir := (out_beam * 0.78 + away * 0.62)
		if global_position.y < 2.6 and rdir.y < 0.0:
			rdir.y = 0.35
		_recoil_dir = rdir.normalized()
		if _moth_state == MothState.PAUSE:
			_moth_state = MothState.FLIGHT
			_moth_state_timer = randf_range(0.6, 1.2)


func skip_emergence() -> void:
	_age = EMERGE_EYES_DURATION + EMERGE_BODY_FADE_DURATION + 0.1
	_emerge_reveal_boost = 0.0
	_update_emergence_state(0.0)
	if kind == Type.MOTH:
		_update_moth_eye_glow()


func get_danger_close_01(lamp_pos: Vector3, rock_radius_fn: Callable) -> float:
	if dying or dead or _dawn_sinking:
		return 0.0
	if is_surface_type():
		var dist := Vector2(global_position.x, global_position.z).length()
		return 1.0 - smoothstep_f(5.2, 11.5, dist)
	elif kind == Type.LURKER:
		var dist_to_target := global_position.distance_to(_target_pos)
		var xz_dist := Vector2(global_position.x, global_position.z).length()
		var rock_r: float = rock_radius_fn.call(global_position.y)
		var clearance := maxf(0.0, xz_dist - rock_r)
		var d := minf(dist_to_target, clearance)
		return 1.0 - smoothstep_f(1.5, 7.5, d)
	else:
		var dist_lamp := global_position.distance_to(lamp_pos)
		return 1.0 - smoothstep_f(2.2, 8.5, dist_lamp)


func get_approach_audio_strength() -> float:
	if dying or dead or _dawn_sinking:
		return 0.0
	var fade_in := smoothstep_f(0.0, 0.45, _age)
	return lerpf(0.08, 1.0, pow(_closeness_01, 1.35)) * fade_in


func get_warning_color() -> Color:
	match kind:
		Type.DRIFTER:
			return Color(0.28, 0.96, 0.56)
		Type.MOSSBACK:
			return Color(0.24, 0.96, 0.72)
		Type.SKITTER:
			return Color(0.36, 0.92, 1.0)
		Type.GLOOM_RAY:
			return Color(0.36, 0.88, 1.0)
		Type.MOTH:
			return Color(1.0, 0.84, 0.44)
		Type.EMBER_MOTH:
			return Color(1.0, 0.68, 0.28)
		Type.LURKER:
			return Color(0.22, 0.92, 1.0)
	return Color(1.0, 0.84, 0.44)


func get_warning_world_pos() -> Vector3:
	if kind == Type.LURKER:
		return get_eel_center_world_pos()
	return global_position


func get_side_horizon_alpha() -> float:
	return _horizon_alpha


func get_effective_side_vis() -> float:
	return _eff_horizon_vis


func _compute_horizon_visibility(side_t: float, top_down_x_edge: float) -> void:
	if top_down_x_edge > 0.0:
		_horizon_alpha = smoothstep_f(0.0, SIDE_HORIZON_FADE_WIDTH, top_down_x_edge - absf(global_position.x))
	else:
		_horizon_alpha = 1.0
	_eff_horizon_vis = lerpf(1.0, _horizon_alpha, smoothstep_f(0.0, 0.35, side_t))


func _apply_horizon_visibility() -> void:
	var vis_ok := _eff_horizon_vis > 0.005
	if kind == Type.DRIFTER:
		_body_root.visible = (not _drifter_submerged) and vis_ok
	else:
		_body_root.visible = vis_ok
	if _visual != null:
		var haze_col := Color(0.055, 0.165, 0.225)
		if is_flying_type():
			haze_col = Color(0.055, 0.095, 0.155)
		elif is_underwater_type():
			haze_col = Color(0.045, 0.195, 0.295)
		_visual.set_horizon_alpha(_eff_horizon_vis, haze_col)


func _update_emergence_state(delta: float) -> void:
	if is_burning_now or dying:
		_emerge_reveal_boost = minf(3.0, _emerge_reveal_boost + delta * 4.5)
	var eff_age := _age + _emerge_reveal_boost
	var eye_t := smoothstep_f(0.0, EMERGE_EYES_DURATION, eff_age)
	var body_t := smoothstep_f(EMERGE_EYES_DURATION, EMERGE_EYES_DURATION + EMERGE_BODY_FADE_DURATION, eff_age)
	_emerge_body_alpha = body_t
	_emerge_eye_alpha = lerpf(0.22, 0.78, eye_t) if body_t <= 0.001 else lerpf(0.78, 1.0, body_t)
	if kind == Type.MOTH:
		var eff_body := body_t * _eff_horizon_vis
		var body_visible := eff_body > 0.005
		for node in _body_visual_nodes:
			if is_instance_valid(node):
				node.visible = body_visible
		for mat in _body_part_mats:
			mat.set_shader_parameter("body_vis", eff_body)
		for wmat in _moth_wing_mats:
			wmat.set_shader_parameter("emerge_alpha", eff_body)


func _begin_attack(target_dir: Vector3) -> void:
	_attacking = true
	_attack_timer = 0.0
	_attack_impacted = false
	_attack_impact_sent = false
	_current_velocity = Vector3.ZERO
	_current_speed = 0.0
	if target_dir.length_squared() > 0.001:
		_smoothed_heading = target_dir.normalized()
		_orient_body_root(_smoothed_heading, Vector3.FORWARD if absf(_smoothed_heading.y) > 0.92 else Vector3.UP)
	if _visual != null:
		_visual.play_secondary()


func update_creature(delta: float, side_t: float, lamp_pos: Vector3, rock_radius_fn: Callable, cam_pos: Vector3 = Vector3.ZERO, top_down_x_edge: float = -1.0) -> void:
	if dead:
		return
	var resolved_cam_pos := cam_pos
	if resolved_cam_pos == Vector3.ZERO and is_inside_tree():
		var cam := get_viewport().get_camera_3d()
		if cam:
			resolved_cam_pos = cam.global_position

	_age += delta
	if deflect_tink_cooldown > 0.0:
		deflect_tink_cooldown = maxf(0.0, deflect_tink_cooldown - delta)
	if _recoil_cooldown > 0.0:
		_recoil_cooldown = maxf(0.0, _recoil_cooldown - delta)
	if _hit_anim_cooldown > 0.0:
		_hit_anim_cooldown = maxf(0.0, _hit_anim_cooldown - delta)
	if steam_sfx_cooldown > 0.0:
		steam_sfx_cooldown = maxf(0.0, steam_sfx_cooldown - delta)
	if _hit_flash_spike > 0.0:
		_hit_flash_spike = maxf(0.0, _hit_flash_spike - delta * 8.5)

	if not dying and not _dawn_sinking:
		if is_burning_now:
			if not was_burning_hit:
				var sz := get_size_scale()
				_hit_flash_spike = maxf(_hit_flash_spike, lerpf(0.92, 1.25, clampf((sz - 0.5) / 1.3, 0.0, 1.0)))
			var sear_pulse := pow(0.5 + 0.5 * sin(_age * 28.0 + _phase), 1.8)
			_hit_flash = maxf(_hit_flash_spike, 0.14 + 0.46 * sear_pulse)
		else:
			_hit_flash = maxf(_hit_flash_spike, move_toward(_hit_flash, 0.0, delta * 9.5))
		was_burning_hit = is_burning_now
	else:
		was_burning_hit = false

	_compute_horizon_visibility(side_t, top_down_x_edge)

	if _dawn_sinking:
		_dawn_retreat_t += delta
		var fade_t := clampf(1.0 - _dawn_retreat_t / 2.2, 0.0, 1.0)
		_emerge_eye_alpha = minf(_emerge_eye_alpha, fade_t)
		var out_xz := Vector3(_dawn_retreat_dir.x, 0.0, _dawn_retreat_dir.z)
		if out_xz.length_squared() < 0.001:
			out_xz = Vector3(1.0, 0.0, -0.3).normalized()
		else:
			out_xz = out_xz.normalized()

		if is_flying_type():
			var flee_vel := out_xz * 9.2 + Vector3.UP * 6.4
			global_position += flee_vel * delta
			_current_velocity = flee_vel
			_current_speed = flee_vel.length()
			_smoothed_heading = _smoothed_heading.lerp(flee_vel.normalized(), minf(1.0, delta * 7.5)).normalized()
			_orient_body_root(_smoothed_heading, Vector3.UP)
			if kind == Type.MOTH:
				_animate_moth(delta * 1.45)
			scale = scale * maxf(0.0, 1.0 - delta * 0.72)
			if scale.x < 0.06 or _dawn_retreat_t > 3.2:
				dead = true
		elif is_surface_type():
			var flee_vel := out_xz * 5.2 + Vector3.DOWN * 5.4
			global_position += flee_vel * delta
			_current_velocity = flee_vel
			_current_speed = flee_vel.length()
			_drifter_heading = _smoothed_heading.lerp(flee_vel.normalized(), minf(1.0, delta * 6.5)).normalized()
			_smoothed_heading = _drifter_heading
			_orient_body_root(_smoothed_heading, Vector3.UP)
			if kind == Type.GLOOM_RAY and _visual != null:
				(_visual as GloomRay).set_swim_state(side_t, 1.4, fade_t * _eff_horizon_vis)
			if global_position.y < -25.0 or _dawn_retreat_t > 3.5:
				dead = true
		else:
			var flee_vel := out_xz * 4.4 + Vector3.DOWN * 6.2
			global_position += flee_vel * delta
			_current_velocity = flee_vel
			_current_speed = flee_vel.length()
			_smoothed_heading = _smoothed_heading.lerp(flee_vel.normalized(), minf(1.0, delta * 6.5)).normalized()
			_orient_body_root(_smoothed_heading, Vector3.BACK if absf(_smoothed_heading.y) > 0.98 else Vector3.UP)
			if global_position.y < -27.0 or _dawn_retreat_t > 3.5:
				dead = true

		_hit_flash = 0.0
		if _visual != null:
			_visual.set_hit_flash(0.0)
		_compute_horizon_visibility(side_t, top_down_x_edge)
		_apply_horizon_visibility()
		if kind == Type.MOTH:
			for mat in _body_part_mats:
				mat.set_shader_parameter("body_vis", fade_t * _eff_horizon_vis)
				mat.set_shader_parameter("hit_flash", 0.0)
			for wmat in _moth_wing_mats:
				wmat.set_shader_parameter("emerge_alpha", fade_t * _eff_horizon_vis)
				wmat.set_shader_parameter("hit_flash", 0.0)
			_update_moth_eye_glow()
		_update_overlays(delta, side_t, resolved_cam_pos)
		return

	if dying:
		_dying_timer += delta
		_hit_flash = maxf(_hit_flash_spike, lerpf(1.35, 0.0, clampf(_dying_timer / 0.24, 0.0, 1.0)))
		if _visual == null:
			# Original MOTH shrink & burn-flicker death
			var shrink_t := clampf(1.0 - _dying_timer / 0.35, 0.0, 1.0)
			_body_root.scale = Vector3.ONE * shrink_t
			if kind == Type.MOTH:
				_animate_moth(delta)
			_update_emergence_state(delta)
			if kind == Type.MOTH:
				_apply_moth_burn_flicker(true)
			_apply_horizon_visibility()
			_update_overlays(delta, side_t, resolved_cam_pos)
			if _dying_timer >= 0.35:
				dead = true
			return
		_visual.set_hit_flash(_hit_flash)
		var fade_t := clampf(1.0 - _dying_timer / 0.65, 0.0, 1.0)
		if _drifter_wake_mat:
			var wc := _drifter_wake_mat.albedo_color
			wc.a = (0.42 if kind == Type.GLOOM_RAY else 0.76) * fade_t * _eff_horizon_vis
			_drifter_wake_mat.albedo_color = wc
		_update_emergence_state(delta)
		_apply_horizon_visibility()
		_update_overlays(delta, side_t, resolved_cam_pos)
		var burn_done := _visual.is_death_burn_done()
		if burn_done or _dying_timer >= 0.72:
			dead = true
		return

	if _attacking:
		_attack_timer += delta
		if not _attack_impacted and _attack_timer >= _attack_impact_time:
			_attack_impacted = true
		if _attack_timer >= _attack_end_time:
			reached_target = true
			return
		_update_emergence_state(delta)
		if _visual != null:
			_visual.set_hit_flash(_hit_flash)
		elif kind == Type.MOTH:
			_apply_moth_burn_flicker(is_burning_now)
		_apply_horizon_visibility()
		_update_overlays(delta, side_t, resolved_cam_pos)
		return

	var recoiling := _recoil_timer > 0.0
	var recoil_t := 0.0
	if recoiling:
		_recoil_timer = maxf(0.0, _recoil_timer - delta)
		recoil_t = 1.0 - (_recoil_timer / RECOIL_DURATION)

	match kind:
		Type.DRIFTER:
			_update_drifter_movement(delta, recoiling, recoil_t, side_t, resolved_cam_pos)
		Type.MOSSBACK:
			_update_mossback_movement(delta, recoiling, recoil_t, side_t, resolved_cam_pos)
		Type.SKITTER:
			_update_skitter_movement(delta, recoiling, recoil_t, side_t, resolved_cam_pos)
		Type.GLOOM_RAY:
			_update_gloom_ray_movement(delta, recoiling, recoil_t, side_t, resolved_cam_pos)
		Type.LURKER:
			_update_lurker_movement(delta, recoiling, recoil_t, rock_radius_fn, side_t, resolved_cam_pos)
		Type.MOTH, Type.EMBER_MOTH:
			_update_moth_movement(delta, recoiling, recoil_t, lamp_pos, side_t, resolved_cam_pos)

	if reached_target:
		return

	_compute_horizon_visibility(side_t, top_down_x_edge)
	_update_emergence_state(delta)
	if _visual != null:
		_visual.set_hit_flash(_hit_flash)
	elif kind == Type.MOTH:
		_apply_moth_burn_flicker(is_burning_now)
	_apply_horizon_visibility()
	_update_overlays(delta, side_t, resolved_cam_pos)


func _update_drifter_movement(delta: float, recoiling: bool, recoil_t: float, side_t: float, resolved_cam_pos: Vector3) -> void:
	var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
	var dist := to_center.length()
	var radial_in := to_center.normalized() if dist > 0.001 else Vector3.FORWARD
	_closeness_01 = clampf(1.0 - (dist - 4.6) / 28.0, 0.0, 1.0)

	if not _drifter_submerged and dist <= 4.6:
		if tutorial_harmless:
			var out_dir := -radial_in
			global_position = Vector3(out_dir.x * 4.65, 0.08 + 0.04 * sin(_age * 3.1 + _phase), out_dir.z * 4.65)
			_current_speed = 0.45 * speed * speed_scale
			_current_velocity = Vector3.ZERO
			_smoothed_heading = _smoothed_heading.lerp(radial_in, minf(1.0, delta * 5.0)).normalized()
			_drifter_heading = _smoothed_heading
			_orient_body_root(_smoothed_heading, Vector3.UP)
			_update_emergence_state(delta)
			_update_overlays(delta, side_t, resolved_cam_pos)
			return
		_begin_attack(radial_in)
		return

	# Periodic dive trigger (1 to 2 seconds submerged)
	if _drifter_dive_timer <= 0.0:
		_drifter_dive_cooldown -= delta
		if (not tutorial_harmless) and (not is_burning_now) and (not recoiling) and _age >= EMERGE_EYES_DURATION + EMERGE_BODY_FADE_DURATION + 1.0 and dist >= 11.5 and _drifter_dive_cooldown <= 0.0:
			_drifter_dive_duration = randf_range(1.10, 2.02)
			_drifter_dive_timer = _drifter_dive_duration
			_drifter_dive_cooldown = randf_range(3.8, 6.4)
			_drifter_dive_angle_shift = (1.0 if randf() < 0.5 else -1.0) * randf_range(0.55, 0.95)

	if _drifter_dive_timer > 0.0:
		if dist <= 6.8 and _drifter_dive_timer > 0.22:
			_drifter_dive_timer = 0.22
		_drifter_dive_timer = maxf(0.0, _drifter_dive_timer - delta)
		var elapsed := _drifter_dive_duration - _drifter_dive_timer
		var dive_in_t := clampf(elapsed / 0.16, 0.0, 1.0)
		var rise_out_t := clampf(_drifter_dive_timer / 0.18, 0.0, 1.0)
		_drifter_dive_depth_t = minf(dive_in_t, rise_out_t)
	else:
		_drifter_dive_depth_t = maxf(0.0, _drifter_dive_depth_t - delta * 5.0)

	_drifter_submerged = _drifter_dive_depth_t > 0.35
	_body_root.visible = (not _drifter_submerged) and (_eff_horizon_vis > 0.005)

	var move_vec := Vector3.ZERO
	if recoiling and not _drifter_submerged:
		var recoil_curve := pow(1.0 - recoil_t, 1.25)
		var recoil_spd := speed * 2.65 * recoil_curve * (0.45 if tutorial_harmless else 1.0)
		move_vec = _recoil_dir * recoil_spd * speed_scale
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = maxf(move_vec.length(), speed * 1.15)
		_smoothed_heading = _smoothed_heading.lerp(radial_in, minf(1.0, delta * 3.5)).normalized()
	else:
		var tangent := Vector3(-radial_in.z, 0.0, radial_in.x)
		var homing_t := smoothstep_f(4.8, 13.5, dist)
		var noise_curve := _sample_path_noise(0.0, 0.22) * 0.85
		var flank_curve := _flank_bias * 0.52 * smoothstep_f(6.5, 22.0, dist)
		var tut_damp := 0.35 if tutorial_harmless else 1.0

		var steer_lat := 0.0
		var spd_mult := 1.0
		if _drifter_dive_timer > 0.0:
			steer_lat = (_drifter_dive_angle_shift * 1.45 + noise_curve * 0.25) * homing_t
			spd_mult = 1.42
		else:
			_anim_phase += delta * 6.2
			var scurve := sin(_anim_phase * 0.27 + _phase) * _drifter_scurve_amp * 0.52
			steer_lat = (noise_curve + flank_curve + scurve) * homing_t * tut_damp
			spd_mult = 1.0 + 0.14 * cos(_anim_phase * 0.54 + _phase)

		var swim_dir := (radial_in + tangent * steer_lat).normalized()
		var inst_spd := speed * spd_mult * speed_scale
		move_vec = swim_dir * inst_spd
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = inst_spd
		_smoothed_heading = _smoothed_heading.lerp(swim_dir, minf(1.0, delta * 6.5)).normalized()

	var surface_y := 0.08 + 0.04 * sin(_age * 3.1 + _phase)
	global_position.y = lerpf(surface_y, -1.45, _drifter_dive_depth_t)
	_drifter_heading = _smoothed_heading

	if _drifter_submerged:
		_dive_ripple_emit_accum += delta
		if _dive_ripple_emit_accum >= 0.16:
			_dive_ripple_emit_accum = 0.0
			_spawn_dive_ripple(Vector3(global_position.x, 0.12, global_position.z))
	else:
		_dive_ripple_emit_accum = 0.14

	_orient_body_root(_smoothed_heading, Vector3.UP)
	if recoiling and not _drifter_submerged:
		var flinch_env := sin(recoil_t * PI)
		_body_root.rotate_object_local(Vector3.BACK, _flinch_roll_sign * flinch_env * 0.35)
		_body_root.rotate_object_local(Vector3.RIGHT, flinch_env * 0.20)
	if _visual != null:
		var ratio := clampf(_current_speed / maxf(0.1, _base_kind_speed), 0.5, 1.8)
		_visual.set_base_anim_speed(ratio)


func _update_mossback_movement(delta: float, recoiling: bool, recoil_t: float, _side_t: float, _resolved_cam_pos: Vector3) -> void:
	var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
	var dist := to_center.length()
	var radial_in := to_center.normalized() if dist > 0.001 else Vector3.FORWARD
	_closeness_01 = clampf(1.0 - (dist - 5.2) / 28.0, 0.0, 1.0)

	var moss := _visual as Mossback
	var near_island := dist <= MOSSBACK_EYE_OPEN_DIST
	if moss != null:
		moss.set_eyes_allowed(near_island)

	if not _mossback_submerged and dist <= 5.1:
		_begin_attack(radial_in)
		return

	# Surface (4s) / Dive (3s) cycle
	_mossback_timer += delta
	if _mossback_phase == "surface":
		if _mossback_timer >= MOSSBACK_SURFACE_DUR and dist > 6.4 and not recoiling:
			_mossback_timer = 0.0
			_mossback_phase = "dive"
			_mossback_submerged = true
			if moss != null:
				moss.play_dive()
	elif _mossback_phase == "dive":
		# Guarantee surfacing if reaching close shore or after 3.0s
		if _mossback_timer >= MOSSBACK_DIVE_DUR or dist <= 5.4:
			_mossback_timer = 0.0
			_mossback_phase = "surface"
			_mossback_submerged = false
			if moss != null:
				moss.play_surface(near_island)

	if _mossback_submerged:
		_dive_ripple_emit_accum += delta
		if _dive_ripple_emit_accum >= 0.28:
			_dive_ripple_emit_accum = 0.0
			_spawn_dive_ripple(Vector3(global_position.x, 0.14, global_position.z))
	else:
		_dive_ripple_emit_accum = 0.24

	var move_vec := Vector3.ZERO
	if recoiling and not _mossback_submerged:
		var recoil_curve := pow(1.0 - recoil_t, 1.3)
		var recoil_spd := speed * 1.45 * recoil_curve
		move_vec = _recoil_dir * recoil_spd * speed_scale
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = move_vec.length()
		_smoothed_heading = _smoothed_heading.lerp(radial_in, minf(1.0, delta * 2.5)).normalized()
	else:
		var tangent := Vector3(-radial_in.z, 0.0, radial_in.x)
		var homing_t := smoothstep_f(5.5, 14.0, dist)
		var noise_curve := _sample_path_noise(0.0, 0.15) * 0.42
		var flank_curve := _flank_bias * 0.36 * smoothstep_f(7.0, 22.0, dist)
		var swim_dir := (radial_in + tangent * (noise_curve + flank_curve) * homing_t).normalized()
		var inst_spd := speed * (1.15 if _mossback_submerged else 1.0) * speed_scale
		move_vec = swim_dir * inst_spd
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = inst_spd
		_smoothed_heading = _smoothed_heading.lerp(swim_dir, minf(1.0, delta * 3.5)).normalized()

	global_position.y = 0.04 + 0.03 * sin(_age * 1.8 + _phase)
	_drifter_heading = _smoothed_heading
	_orient_body_root(_smoothed_heading, Vector3.UP)
	if recoiling and not _mossback_submerged:
		var flinch_env := sin(recoil_t * PI)
		_body_root.rotate_object_local(Vector3.BACK, _flinch_roll_sign * flinch_env * 0.18)


func _update_skitter_movement(delta: float, recoiling: bool, recoil_t: float, _side_t: float, _resolved_cam_pos: Vector3) -> void:
	var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
	var dist := to_center.length()
	var radial_in := to_center.normalized() if dist > 0.001 else Vector3.FORWARD
	_closeness_01 = clampf(1.0 - (dist - 4.6) / 28.0, 0.0, 1.0)

	if dist <= 4.6:
		_begin_attack(radial_in)
		return

	var sk := _visual as Skitter
	if recoiling:
		var recoil_curve := pow(1.0 - recoil_t, 1.25)
		var recoil_spd := speed * 0.95 * recoil_curve
		var move_vec := _recoil_dir * recoil_spd * speed_scale
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = move_vec.length()
		_smoothed_heading = _smoothed_heading.lerp(radial_in, minf(1.0, delta * 5.0)).normalized()
	else:
		_skitter_timer -= delta
		if _skitter_state == "dart":
			var dart_right := Vector3(-_skitter_dir.z, 0.0, _skitter_dir.x)
			var jitter_lat := sin(_age * 19.0 + _phase) * 0.30 + _sample_path_noise(17.3, 1.8) * 0.36
			var dart_dir := (_skitter_dir + dart_right * jitter_lat).normalized()
			var move_vec := dart_dir * speed * speed_scale
			global_position += move_vec * delta
			_current_velocity = move_vec
			_current_speed = move_vec.length()
			_smoothed_heading = _smoothed_heading.lerp(dart_dir, minf(1.0, delta * 18.0)).normalized()
			if _skitter_timer <= 0.0:
				_skitter_state = "pause"
				_skitter_timer = randf_range(0.12, 0.24)
				if sk != null:
					sk.play_pause()
		else:
			_current_speed = lerpf(_current_speed, 0.0, minf(1.0, delta * 16.0))
			var skim_vec := _smoothed_heading * _current_speed
			global_position += skim_vec * delta
			_current_velocity = skim_vec
			_smoothed_heading = _smoothed_heading.lerp(radial_in, minf(1.0, delta * 7.5)).normalized()
			if _skitter_timer <= 0.0:
				_skitter_state = "dart"
				_skitter_timer = randf_range(0.16, 0.28)
				var scatter_scale := lerpf(0.45, 1.0, smoothstep_f(5.0, 12.0, dist))
				var zig := randf_range(-0.92, 0.92) * scatter_scale + _flank_bias * 0.24 * smoothstep_f(6.0, 22.0, dist)
				_skitter_dir = radial_in.rotated(Vector3.UP, zig).normalized()
				if sk != null:
					sk.play_skate()

	global_position.y = 0.03 + 0.014 * sin(_age * 6.5 + _phase)
	_drifter_heading = _smoothed_heading
	_orient_body_root(_smoothed_heading, Vector3.UP)
	if recoiling:
		var flinch_env := sin(recoil_t * PI)
		_body_root.rotate_object_local(Vector3.BACK, _flinch_roll_sign * flinch_env * 0.35)
	elif _skitter_state == "dart":
		_body_root.rotate_object_local(Vector3.BACK, sin(_age * 22.0 + _phase) * 0.08)


func _update_lurker_movement(delta: float, recoiling: bool, recoil_t: float, rock_radius_fn: Callable, side_t: float, resolved_cam_pos: Vector3) -> void:
	var to_rock := _target_pos - global_position
	var dist := to_rock.length()
	var xz_dist := Vector2(global_position.x, global_position.z).length()
	var rock_r: float = rock_radius_fn.call(global_position.y)
	_closeness_01 = clampf(1.0 - dist / 22.0, 0.0, 1.0)

	if (global_position.y >= -6.5 and xz_dist <= rock_r) or dist <= 0.6:
		if tutorial_harmless:
			_current_speed = speed * 0.35 * speed_scale
			_current_velocity = Vector3.ZERO
			_update_emergence_state(delta)
			_update_overlays(delta, side_t, resolved_cam_pos)
			return
		_begin_attack(to_rock.normalized() if dist > 0.001 else Vector3.UP)
		return

	var base_dir := to_rock.normalized()
	var target_mult := 0.85

	if not recoiling:
		_lurker_state_timer -= delta
		if _lurker_state_timer <= 0.0:
			match _lurker_state:
				LurkerState.CRUISE:
					if tutorial_harmless or dist < 2.2:
						_lurker_state = LurkerState.CRUISE
						_lurker_state_timer = randf_range(1.4, 2.2)
					else:
						_lurker_state = LurkerState.HOVER
						_lurker_state_timer = randf_range(0.65, 1.15)
				LurkerState.HOVER:
					_lurker_state = LurkerState.LUNGE
					_lurker_state_timer = randf_range(0.45, 0.72)
				LurkerState.LUNGE:
					_lurker_state = LurkerState.CRUISE
					_lurker_state_timer = randf_range(1.8, 3.0)

	match _lurker_state:
		LurkerState.CRUISE:
			target_mult = 0.85
		LurkerState.HOVER:
			target_mult = 0.04
		LurkerState.LUNGE:
			target_mult = 2.55

	var accel_rate := 7.5 if _lurker_state == LurkerState.LUNGE else 4.8
	_lurker_speed_mult = lerpf(_lurker_speed_mult, target_mult, minf(1.0, delta * accel_rate))

	var move_vec := Vector3.ZERO
	if recoiling:
		var recoil_curve := pow(1.0 - recoil_t, 1.25)
		var recoil_spd := speed * 2.55 * recoil_curve * (0.45 if tutorial_harmless else 1.0)
		move_vec = _recoil_dir * recoil_spd * speed_scale
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = maxf(move_vec.length(), speed * 1.1)
		_smoothed_heading = _smoothed_heading.lerp(base_dir, minf(1.0, delta * 3.0)).normalized()
	else:
		var perp_xy := Vector3(-base_dir.y, base_dir.x, 0.0)
		if perp_xy.length_squared() < 0.01:
			perp_xy = Vector3.RIGHT
		perp_xy = perp_xy.normalized()

		var homing_t := smoothstep_f(1.6, 7.5, dist)
		var tut_damp := 0.35 if tutorial_harmless else 1.0
		var zigzag := sin(_age * _lurker_zigzag_freq + _phase) * _lurker_zigzag_amp * 0.42
		var noise_lat := _sample_path_noise(0.0, 0.18) * 0.65 + _flank_bias * 0.38
		var z_sway := _sample_path_noise(213.7, 0.16) * 0.30

		var lat_scale := 0.25 if _lurker_state == LurkerState.LUNGE else 1.0
		var swim_dir := (base_dir + perp_xy * (zigzag + noise_lat) * homing_t * tut_damp * lat_scale + Vector3.BACK * z_sway * homing_t * tut_damp * lat_scale).normalized()
		var inst_spd := speed * _lurker_speed_mult * speed_scale

		if _lurker_state == LurkerState.HOVER:
			var bob_vel := Vector3(sin(_age * 1.9 + _phase) * 0.14, sin(_age * 2.5 + _phase) * 0.22, 0.0)
			move_vec = swim_dir * inst_spd + bob_vel
			global_position += move_vec * delta
			_current_velocity = move_vec
			_current_speed = inst_spd
			_smoothed_heading = _smoothed_heading.lerp(base_dir, minf(1.0, delta * 3.5)).normalized()
		else:
			move_vec = swim_dir * inst_spd
			global_position += move_vec * delta
			_current_velocity = move_vec
			_current_speed = inst_spd
			_smoothed_heading = _smoothed_heading.lerp(swim_dir, minf(1.0, delta * 5.5)).normalized()

	global_position.y = minf(global_position.y, -0.85)
	global_position.z = clampf(global_position.z, -7.2, 0.15)

	_orient_body_root(_smoothed_heading, Vector3.BACK if absf(_smoothed_heading.y) > 0.985 else Vector3.UP)
	if recoiling:
		var flinch_env := sin(recoil_t * PI)
		_body_root.rotate_object_local(Vector3.BACK, _flinch_roll_sign * flinch_env * 0.40)
		_body_root.rotate_object_local(Vector3.RIGHT, -flinch_env * 0.24)
	if _visual != null:
		var spd_ratio := clampf((_current_speed / maxf(0.1, _base_kind_speed)) * 0.56, 0.36, 1.05)
		_visual.set_base_anim_speed(spd_ratio)


func _update_moth_movement(delta: float, recoiling: bool, recoil_t: float, lamp_pos: Vector3, side_t: float, resolved_cam_pos: Vector3) -> void:
	var to_lamp := lamp_pos - global_position
	var dist := to_lamp.length()
	_closeness_01 = clampf(1.0 - (dist - 1.35) / 20.0, 0.0, 1.0)

	if dist <= 1.35 or (tutorial_harmless and dist <= 3.2):
		if tutorial_harmless:
			var hover_ang := _age * 1.3 + _phase
			var hover_target := lamp_pos + Vector3(cos(hover_ang) * 3.2, 1.1 + 0.4 * sin(_age * 2.1), sin(hover_ang) * 1.4)
			var hvec := hover_target - global_position
			if hvec.length_squared() > 0.001:
				var move_step := hvec * minf(1.0, delta * 2.8)
				global_position += move_step
				_current_velocity = move_step / maxf(0.0001, delta)
				_current_speed = _current_velocity.length()
				var hdir := hvec.normalized()
				_smoothed_heading = _smoothed_heading.lerp(hdir, minf(1.0, delta * 6.0)).normalized()
				_orient_body_root(_smoothed_heading, Vector3.FORWARD if absf(_smoothed_heading.y) > 0.92 else Vector3.UP)
			if kind == Type.MOTH:
				_animate_moth(delta)
			_update_emergence_state(delta)
			if kind == Type.MOTH:
				_apply_moth_burn_flicker(is_burning_now)
			_update_overlays(delta, side_t, resolved_cam_pos)
			return
		if kind == Type.MOTH:
			reached_target = true
			return
		_begin_attack(to_lamp.normalized() if dist > 0.001 else Vector3.DOWN)
		return

	var inward := to_lamp.normalized()
	var rel_xz := Vector2(global_position.x - lamp_pos.x, global_position.z - lamp_pos.z)
	var tan_xz := Vector3(-rel_xz.y, 0.0, rel_xz.x).normalized() * _moth_orbit_dir if rel_xz.length_squared() > 0.01 else Vector3.RIGHT

	if not recoiling:
		_moth_state_timer -= delta
		if _moth_state_timer <= 0.0:
			match _moth_state:
				MothState.FLIGHT:
					if tutorial_harmless:
						_moth_state = MothState.FLIGHT
						_moth_state_timer = 1.2
					elif randf() < 0.45:
						_moth_state = MothState.PAUSE
						_moth_state_timer = randf_range(0.18, 0.38)
					else:
						_moth_state = MothState.DART
						_moth_state_timer = randf_range(0.22, 0.42)
						var dart_bias := Vector3(randf_range(-0.6, 0.6), randf_range(-0.45, 0.55), randf_range(-0.6, 0.6))
						_moth_dart_dir = (inward * 0.82 + tan_xz * 0.65 + dart_bias).normalized()
				MothState.PAUSE:
					if randf() < 0.72:
						_moth_state = MothState.DART
						_moth_state_timer = randf_range(0.24, 0.44)
						var dart_bias := Vector3(randf_range(-0.55, 0.55), randf_range(-0.4, 0.5), randf_range(-0.55, 0.55))
						_moth_dart_dir = (inward * 0.85 + tan_xz * 0.60 + dart_bias).normalized()
					else:
						_moth_state = MothState.FLIGHT
						_moth_state_timer = randf_range(0.7, 1.4)
				MothState.DART:
					_moth_state = MothState.FLIGHT
					_moth_state_timer = randf_range(0.65, 1.45)

	var target_mult := 1.0
	match _moth_state:
		MothState.FLIGHT:
			target_mult = 1.0
		MothState.PAUSE:
			target_mult = 0.10
		MothState.DART:
			target_mult = 2.35
	_moth_speed_mult = lerpf(_moth_speed_mult, target_mult, minf(1.0, delta * 14.0))

	var move_vec := Vector3.ZERO
	if recoiling:
		var recoil_curve := pow(1.0 - recoil_t, 1.25)
		var recoil_spd := speed * 2.85 * recoil_curve * (0.45 if tutorial_harmless else 1.0)
		move_vec = _recoil_dir * recoil_spd * speed_scale
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = maxf(move_vec.length(), speed * 1.25)
		_smoothed_heading = _smoothed_heading.lerp(inward, minf(1.0, delta * 3.5)).normalized()
	else:
		var orbit_fade := smoothstep_f(1.6, 5.2, dist)
		var n_tan := _sample_path_noise(11.3, 0.36)
		var n_vert := _sample_path_noise(97.1, 0.44)
		var n_rad := _sample_path_noise(251.9, 0.30)

		var inward_w := 0.78 + 0.18 * n_rad + (1.0 - smoothstep_f(2.2, 8.5, dist)) * 0.55
		var tan_w := (_moth_orbit_strength * (0.92 + 0.38 * n_tan) + _flank_bias * 0.35) * orbit_fade * (0.35 if tutorial_harmless else 1.0)
		var vert_w := (0.44 * n_vert + 0.24 * sin(_age * 2.8 + _moth_flutter_seed)) * orbit_fade

		var spiral_dir := (inward * inward_w + tan_xz * tan_w + Vector3.UP * vert_w).normalized()
		if _moth_state == MothState.DART:
			spiral_dir = spiral_dir.lerp(_moth_dart_dir, 0.72).normalized()

		var spiral_arc_boost := 1.22 if _moth_state == MothState.FLIGHT else 1.0
		var inst_spd := speed * _moth_speed_mult * spiral_arc_boost * speed_scale
		move_vec = spiral_dir * inst_spd
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = inst_spd
		if _moth_state != MothState.PAUSE:
			_smoothed_heading = _smoothed_heading.lerp(spiral_dir, minf(1.0, delta * 9.0)).normalized()

	global_position.y = maxf(global_position.y, 1.45)

	_orient_body_root(_smoothed_heading, Vector3.FORWARD if absf(_smoothed_heading.y) > 0.92 else Vector3.UP)
	if recoiling:
		var flinch_env := sin(recoil_t * PI)
		_body_root.rotate_object_local(Vector3.BACK, _flinch_roll_sign * flinch_env * 0.55)
		_body_root.rotate_object_local(Vector3.RIGHT, flinch_env * 0.35)
	elif kind == Type.EMBER_MOTH:
		_moth_flutter_pos_phase += delta * 1.4
		_body_root.position = Vector3(
			sin(_moth_flutter_pos_phase * 7.4) * 0.16,
			sin(_moth_flutter_pos_phase * 10.8 + _phase) * 0.18,
			cos(_moth_flutter_pos_phase * 6.3 + _phase) * 0.12
		)
	if kind == Type.MOTH:
		_animate_moth(delta)
	elif _visual != null:
		var spd_ratio := clampf(_current_speed / maxf(0.1, _base_kind_speed), 0.75, 1.8)
		_visual.set_base_anim_speed(spd_ratio)


func _update_gloom_ray_movement(delta: float, recoiling: bool, recoil_t: float, side_t: float, _resolved_cam_pos: Vector3) -> void:
	var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
	var dist := to_center.length()
	var radial_in := to_center.normalized() if dist > 0.001 else Vector3.FORWARD
	_closeness_01 = clampf(1.0 - (dist - 4.6) / 28.0, 0.0, 1.0)

	if dist <= 4.6:
		_begin_attack(radial_in)
		return

	var move_vec := Vector3.ZERO
	if recoiling:
		var recoil_curve := pow(1.0 - recoil_t, 1.25)
		var recoil_spd := speed * 2.45 * recoil_curve * (0.45 if tutorial_harmless else 1.0)
		move_vec = _recoil_dir * recoil_spd * speed_scale
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = maxf(move_vec.length(), speed * 1.1)
		_smoothed_heading = _smoothed_heading.lerp(radial_in, minf(1.0, delta * 3.5)).normalized()
	else:
		var tangent := Vector3(-radial_in.z, 0.0, radial_in.x)
		var homing_t := smoothstep_f(4.8, 13.5, dist)
		var noise_curve := _sample_path_noise(0.0, 0.20) * 0.72
		var flank_curve := _flank_bias * 0.45 * smoothstep_f(6.5, 22.0, dist)
		var glide_weave := sin(_age * 1.45 + _phase) * 0.36
		var steer_lat := (noise_curve + flank_curve + glide_weave) * homing_t
		var swim_dir := (radial_in + tangent * steer_lat).normalized()
		var inst_spd := speed * (1.0 + 0.10 * sin(_age * 2.25 + _phase)) * speed_scale
		move_vec = swim_dir * inst_spd
		global_position += move_vec * delta
		_current_velocity = move_vec
		_current_speed = inst_spd
		_smoothed_heading = _smoothed_heading.lerp(swim_dir, minf(1.0, delta * 5.2)).normalized()

	# Above view: glides right along the surface (0.07) above its water shadow; Side view: glides just below surface (-0.58)
	global_position.y = lerpf(0.07, -0.58, side_t) + 0.025 * sin(_age * 2.1 + _phase)
	_drifter_heading = _smoothed_heading
	_orient_body_root(_smoothed_heading, Vector3.UP)
	if recoiling:
		var flinch_env := sin(recoil_t * PI)
		_body_root.rotate_object_local(Vector3.BACK, _flinch_roll_sign * flinch_env * 0.28)
		_body_root.rotate_object_local(Vector3.RIGHT, flinch_env * 0.16)
	if _visual != null:
		var spd_ratio := clampf(_current_speed / maxf(0.1, _base_kind_speed), 0.65, 1.65)
		(_visual as GloomRay).set_swim_state(side_t, spd_ratio, _emerge_body_alpha * _eff_horizon_vis)


func _orient_body_root(fwd: Vector3, up_ref: Vector3) -> void:
	if _body_root and _body_root.is_inside_tree() and fwd.length_squared() > 0.001:
		if fwd.cross(up_ref).length_squared() > 0.001:
			_body_root.look_at(_body_root.global_position + fwd, up_ref)


func apply_burn_damage(amount: float) -> bool:
	if dying or dead or _dawn_sinking or is_submerged():
		return false
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		dying = true
		_attacking = false
		_dying_timer = 0.0
		var sz := get_size_scale()
		_hit_flash_spike = maxf(_hit_flash_spike, lerpf(1.45, 1.95, clampf((sz - 0.5) / 1.3, 0.0, 1.0)))
		if _visual != null:
			if _visual.has_method("play_death"):
				_visual.play_death()
			_visual.start_death_burn(0.65)
			_visual.set_hit_flash(_hit_flash_spike)
		return true
	return false


func start_dawn_sink() -> void:
	if _dawn_sinking:
		return
	_dawn_sinking = true
	_dawn_retreat_t = 0.0
	_attacking = false
	is_burning_now = false
	is_illuminated_now = false
	_recoil_timer = 0.0
	var out_xz := Vector3(global_position.x, 0.0, global_position.z)
	if out_xz.length_squared() < 0.01:
		var ang := randf_range(0.0, TAU)
		out_xz = Vector3(cos(ang), 0.0, sin(ang))
	else:
		out_xz = out_xz.normalized()
	_dawn_retreat_dir = out_xz
	if (kind == Type.DRIFTER or kind == Type.MOSSBACK) and not is_submerged():
		_spawn_dive_ripple(Vector3(global_position.x, 0.12, global_position.z))
	if kind == Type.MOSSBACK and _visual != null:
		(_visual as Mossback).play_dive()


func is_burnable_in_view(is_side_view: bool) -> bool:
	if is_surface_type():
		return not is_side_view
	return is_side_view


func get_eel_center_world_pos() -> Vector3:
	if kind == Type.LURKER and _body_root and is_inside_tree():
		return _body_root.global_position
	return global_position


func _ray_to_surface(cam_pos: Vector3, world_pt: Vector3) -> Vector3:
	var denom := cam_pos.y - world_pt.y
	if cam_pos.y > 0.01 and denom > 0.01:
		var t := cam_pos.y / denom
		var hit := cam_pos.lerp(world_pt, t)
		hit.y = 0.0
		return hit
	return Vector3(world_pt.x, 0.0, world_pt.z)


func get_screen_test_points() -> Array[Vector3]:
	if not is_inside_tree() or not _body_root:
		return [global_position]
	var b := _body_root.global_basis
	var p := _body_root.global_position
	match kind:
		Type.DRIFTER:
			return [p - b.z * 1.85, p, p + b.z * 1.85]
		Type.MOSSBACK:
			return [p, p - b.z * 1.5, p + b.z * 1.3, p - b.x * 1.35, p + b.x * 1.35]
		Type.SKITTER:
			return [p, p - b.x * 0.42, p + b.x * 0.42]
		Type.GLOOM_RAY:
			return [p, p - b.x * 1.35, p + b.x * 1.35]
		Type.LURKER:
			return [p - b.z * 1.45, p, p + b.z * 1.45]
		Type.MOTH:
			return [p, p - b.x * 1.15, p + b.x * 1.15]
		Type.EMBER_MOTH:
			return [p]
	return [global_position]


func get_deflect_test_points(is_side_view: bool) -> Array[Vector3]:
	var pts := get_screen_test_points()
	if kind == Type.LURKER and not is_side_view:
		pts.append(_lurker_surface_hit)
	return pts


func get_deflect_spark_pos(is_side_view: bool) -> Vector3:
	if is_surface_type():
		return global_position + Vector3(0.0, 0.25, 0.0)
	if kind == Type.LURKER:
		if not is_side_view:
			return _lurker_surface_hit + Vector3(0.0, 0.05, 0.0)
		return get_eel_center_world_pos()
	return global_position


func get_marker_world_pos(is_side_view: bool = false) -> Vector3:
	if kind == Type.SKITTER:
		return global_position + Vector3(0.0, 0.95, 0.0)
	if is_surface_type():
		return global_position + Vector3(0.0, 1.55, 0.0)
	if kind == Type.LURKER:
		if not is_side_view:
			return _lurker_surface_hit + Vector3(0.0, 1.55, 0.0)
		return get_eel_center_world_pos() + Vector3(0.0, 1.75, 0.0)
	return global_position + Vector3(0.0, 1.65, 0.0)


func get_smoulder_pos() -> Vector3:
	if is_inside_tree() and _body_root:
		var b := _body_root.global_basis
		var p := _body_root.global_position
		match kind:
			Type.DRIFTER:
				return p + b.z * randf_range(-2.1, 2.1) + Vector3(0.0, 0.28, 0.0)
			Type.MOSSBACK:
				return p + b.z * randf_range(-1.6, 1.6) + b.x * randf_range(-1.4, 1.4) + Vector3(0.0, 1.35, 0.0)
			Type.SKITTER:
				return p + b.x * randf_range(-0.45, 0.45) + b.z * randf_range(-0.40, 0.40) + Vector3(0.0, 0.16, 0.0)
			Type.GLOOM_RAY:
				return p + b.x * randf_range(-1.4, 1.4) + b.z * randf_range(-0.6, 0.7) + Vector3(0.0, 0.25, 0.0)
			Type.LURKER:
				return p + b.z * randf_range(-1.4, 1.4) + Vector3(0.0, randf_range(-0.2, 0.4), 0.0)
			Type.MOTH:
				return p + b.x * randf_range(-1.4, 1.4) + b.z * randf_range(-0.5, 0.7)
			Type.EMBER_MOTH:
				return p + b.x * randf_range(-0.35, 0.35)
	return global_position + Vector3(0.0, 0.25, 0.0)


func get_burst_positions() -> Array[Vector3]:
	if is_inside_tree() and _body_root:
		var b := _body_root.global_basis
		var p := _body_root.global_position
		match kind:
			Type.DRIFTER:
				return [p - b.z * 1.7, p, p + b.z * 1.7]
			Type.MOSSBACK:
				return [p, p - b.z * 1.4, p + b.x * 1.4, p - b.x * 1.4]
			Type.SKITTER:
				return [p, p - b.x * 0.32, p + b.x * 0.32]
			Type.GLOOM_RAY:
				return [p, p - b.x * 1.1, p + b.x * 1.1]
			Type.LURKER:
				return [p - b.z * 1.2, p, p + b.z * 1.2]
			Type.MOTH:
				return [p, p - b.x * 1.1, p + b.x * 1.1]
			Type.EMBER_MOTH:
				return [p]
	return [global_position]


func _spawn_dive_ripple(world_pos: Vector3) -> void:
	var start_sz := randf_range(3.2, 4.2) if kind == Type.MOSSBACK else randf_range(2.2, 3.0)
	var end_sz := randf_range(7.2, 9.0) if kind == Type.MOSSBACK else randf_range(5.2, 6.8)
	_spawn_surface_ripple(world_pos, start_sz, end_sz, randf_range(1.05, 1.40), 0.90)


func _spawn_surface_ripple(world_pos: Vector3, start_sz: float, end_sz: float, max_age: float, peak_alpha: float, drift_vel: Vector3 = Vector3.ZERO) -> void:
	if _dive_ripples.size() >= 36:
		_dive_ripples.remove_at(0)
	_dive_ripples.append({
		"pos": world_pos,
		"vel": drift_vel,
		"rot": randf_range(0.0, TAU),
		"age": 0.0,
		"max_age": max_age,
		"start_size": start_sz,
		"end_size": end_sz,
		"alpha": peak_alpha,
	})


func _update_overlays(delta: float, side_t: float, cam_pos: Vector3) -> void:
	if is_surface_type():
		var above_alpha := clampf(1.0 - side_t * 1.15, 0.0, 1.0) * _eff_horizon_vis
		var surface_vis := 1.0
		if kind == Type.MOSSBACK and _mossback_submerged:
			surface_vis = 0.0
		elif kind == Type.DRIFTER:
			surface_vis = 1.0 - _drifter_dive_depth_t
		var death_fade := clampf(1.0 - _dying_timer / 0.65, 0.0, 1.0) if dying else 1.0

		if _surface_shadow and _surface_shadow_mat:
			_surface_shadow.visible = above_alpha > 0.02 and _emerge_body_alpha > 0.01 and not _dawn_sinking and not dead
			if _surface_shadow.visible and _surface_shadow.is_inside_tree():
				_surface_shadow.global_position = Vector3(global_position.x, 0.08, global_position.z)
				if _drifter_heading.length_squared() > 0.001:
					_surface_shadow.look_at(_surface_shadow.global_position + _drifter_heading, Vector3.UP)
				var base_sa := 0.90
				if kind == Type.MOSSBACK:
					base_sa = 0.92
				elif kind == Type.GLOOM_RAY:
					base_sa = 0.88
				var sub_mult := lerpf(0.55, 1.0, surface_vis)
				var sc := _surface_shadow_mat.albedo_color
				sc.a = base_sa * above_alpha * _emerge_body_alpha * sub_mult * death_fade
				_surface_shadow_mat.albedo_color = sc

		if _drifter_wake and _drifter_wake_mat:
			_drifter_wake.visible = above_alpha > 0.02 and _emerge_body_alpha > 0.01 and surface_vis > 0.02 and not _dawn_sinking and not dead
			if _drifter_wake.visible and _drifter_wake.is_inside_tree():
				_drifter_wake.global_position = Vector3(global_position.x, 0.13, global_position.z)
				if _drifter_heading.length_squared() > 0.001:
					_drifter_wake.look_at(_drifter_wake.global_position + _drifter_heading, Vector3.UP)
				var base_s := 1.0
				var base_alpha := 0.78
				if kind == Type.MOSSBACK:
					base_s = 1.06
					base_alpha = 0.84
				elif kind == Type.GLOOM_RAY:
					base_s = 1.04
					base_alpha = 0.74
				elif kind == Type.SKITTER:
					base_alpha = 0.82 * clampf(_current_speed / 2.2, 0.30, 1.0)
				var pulse := base_s * (1.0 + 0.04 * sin(_age * 5.2 + _phase))
				_drifter_wake.scale = Vector3(pulse, 1.0, base_s * (1.0 + 0.03 * cos(_age * 4.4 + _phase)))
				var wc := _drifter_wake_mat.albedo_color
				wc.a = base_alpha * above_alpha * _emerge_body_alpha * surface_vis * death_fade
				_drifter_wake_mat.albedo_color = wc

		# Heavy churning white-water foam breaking outward off each hump and along the flanks
		if not dying and not _dawn_sinking and above_alpha > 0.05 and _emerge_body_alpha > 0.25 and surface_vis > 0.35 and _current_speed > 0.05:
			_wake_ripple_emit_accum += delta
			var emit_interval := 0.22
			var s_sz := 1.95
			var e_sz := 4.5
			var r_alpha := 0.74
			var stations: Array[float] = [3.6, 0.8, -2.0, -4.4]
			var min_lat := 0.65
			var half_w := 1.45
			var drift_scale := 1.0
			var ripple_life_min := 1.10
			var ripple_life_max := 1.48
			match kind:
				Type.MOSSBACK:
					emit_interval = 0.24
					s_sz = 2.8
					e_sz = 6.1
					r_alpha = 0.78
					stations = [3.4, 0.6, -2.6]
					min_lat = 1.85
					half_w = 3.2
				Type.GLOOM_RAY:
					emit_interval = 0.24
					s_sz = 2.15
					e_sz = 4.9
					r_alpha = 0.70
					stations = [3.2, 0.2, -2.8]
					min_lat = 1.15
					half_w = 2.4
				Type.DRIFTER:
					emit_interval = 0.22
					s_sz = 2.1
					e_sz = 4.8
					r_alpha = 0.76
					stations = [3.8, 1.0, -1.8, -4.2]
					min_lat = 0.85
					half_w = 1.75
				Type.SKITTER:
					emit_interval = 0.14
					s_sz = 0.42
					e_sz = 1.05
					r_alpha = 0.68
					stations = [0.65, 0.05, -0.55]
					min_lat = 0.22
					half_w = 0.48
					drift_scale = 0.28
					ripple_life_min = 0.55
					ripple_life_max = 0.82
			if _wake_ripple_emit_accum >= emit_interval:
				_wake_ripple_emit_accum = 0.0
				var fwd := _drifter_heading.normalized() if _drifter_heading.length_squared() > 0.001 else Vector3.FORWARD
				var right := Vector3(-fwd.z, 0.0, fwd.x)
				var base_p := Vector3(global_position.x, 0.12, global_position.z)
				for st_i in stations.size():
					var fwd_d := stations[st_i]
					var side_sign := -1.0 if ((st_i + int(_age * 8.0)) % 2 == 0) else 1.0
					var lat_d := side_sign * randf_range(min_lat, half_w)
					var r_pos := base_p + fwd * fwd_d + right * lat_d
					var drift := (right * side_sign * randf_range(0.45, 1.05) - fwd * randf_range(0.28, 0.80)) * drift_scale
					_spawn_surface_ripple(r_pos, s_sz * randf_range(0.84, 1.18), e_sz * randf_range(0.86, 1.16), randf_range(ripple_life_min, ripple_life_max), r_alpha, drift)

		if _dive_ripple_mm and _dive_ripple_mmi:
			var ri := _dive_ripples.size() - 1
			while ri >= 0:
				var r := _dive_ripples[ri]
				r["age"] = float(r["age"]) + delta
				if float(r["age"]) >= float(r["max_age"]):
					_dive_ripples.remove_at(ri)
				else:
					r["pos"] = (r["pos"] as Vector3) + (r["vel"] as Vector3) * delta
				ri -= 1

			var vis_count := _dive_ripples.size()
			_dive_ripple_mmi.visible = vis_count > 0 and above_alpha > 0.02 and not _dawn_sinking and not dead
			_dive_ripple_mm.visible_instance_count = vis_count if _dive_ripple_mmi.visible else 0
			if _dive_ripple_mmi.visible:
				for idx in vis_count:
					var r := _dive_ripples[idx]
					var t := clampf(float(r["age"]) / float(r["max_age"]), 0.0, 1.0)
					var sz := lerpf(float(r["start_size"]), float(r["end_size"]), pow(t, 0.68))
					var b := Basis(Vector3.UP, float(r.get("rot", 0.0))).scaled(Vector3(sz, 1.0, sz))
					var xf := Transform3D(b, r["pos"] as Vector3)
					_dive_ripple_mm.set_instance_transform(idx, xf)
					var peak_a: float = float(r.get("alpha", 0.72))
					var alpha := sin(clampf(t / 0.16, 0.0, 1.0) * PI * 0.5) * (1.0 - t) * peak_a * above_alpha
					_dive_ripple_mm.set_instance_color(idx, Color(0.88, 0.96, 1.0, alpha))

	elif kind == Type.LURKER:
		var lurker_center := get_eel_center_world_pos()
		_lurker_surface_hit = _ray_to_surface(cam_pos, lurker_center)
		if _lurker_surface_ghost:
			var above_alpha := clampf(1.0 - side_t, 0.0, 1.0) * _eff_horizon_vis
			_lurker_surface_ghost.visible = above_alpha > 0.02 and not _dawn_sinking and not dying
			_lurker_surface_ghost.global_position = _lurker_surface_hit
			if _body_root and is_inside_tree():
				var head_hit := _ray_to_surface(cam_pos, _body_root.global_position - _body_root.global_basis.z * 3.2)
				var tail_hit := _ray_to_surface(cam_pos, _body_root.global_position + _body_root.global_basis.z * 3.6)
				var dir_xz := Vector3(head_hit.x - tail_hit.x, 0.0, head_hit.z - tail_hit.z)
				if dir_xz.length_squared() > 0.0001:
					_lurker_surface_ghost.look_at(_lurker_surface_ghost.global_position + dir_xz.normalized(), Vector3.UP)
			if _lurker_ghost_shadow_mesh:
				_lurker_ghost_shadow_mesh.visible = _emerge_body_alpha > 0.01
			if _lurker_ghost_shadow_mat:
				var sc := _lurker_ghost_shadow_mat.albedo_color
				sc.a = 0.68 * above_alpha * _emerge_body_alpha
				_lurker_ghost_shadow_mat.albedo_color = sc
			if _lurker_ghost_lure_mat:
				var lc := _lurker_ghost_lure_mat.albedo_color
				lc.a = lerpf(0.42, 0.90, _closeness_01) * above_alpha * _emerge_eye_alpha
				_lurker_ghost_lure_mat.albedo_color = lc

	elif is_flying_type():
		if _moth_shadow and _moth_shadow_mat:
			var above_alpha := clampf(1.0 - side_t, 0.0, 1.0) * _eff_horizon_vis
			_moth_shadow.visible = above_alpha > 0.02 and _emerge_body_alpha > 0.01 and not _dawn_sinking and not dying
			_moth_shadow.global_position = Vector3(global_position.x, 0.04, global_position.z)
			var c := _moth_shadow_mat.albedo_color
			c.a = (0.56 if kind == Type.MOTH else 0.40) * above_alpha * _emerge_body_alpha
			_moth_shadow_mat.albedo_color = c


# ---------------------------------------------------------------------------
# Visual Builders Using Blender Creature Library
# ---------------------------------------------------------------------------

func _attach_visual(vis: AbyssalCreature, scale_val: float, local_pos: Vector3 = Vector3.ZERO, rot_y: float = PI) -> void:
	_visual = vis
	# glTF creature models default to +Z forward unless exported -Z forward; _body_root.look_at() points -Z toward forward
	_visual.rotation.y = rot_y
	_visual.scale = Vector3.ONE * scale_val
	_visual.position = local_pos
	_body_root.add_child(_visual)
	_visual.set_base_anim_speed(1.0, randf_range(0.0, 2.5))


func _build_wake_and_ripples(wake_size: Vector2 = Vector2(9.2, 16.5), wake_offset_z: float = 3.8, base_alpha: float = 0.84) -> void:
	_drifter_wake_mat = StandardMaterial3D.new()
	_drifter_wake_mat.albedo_texture = _get_drifter_wake_tex()
	_drifter_wake_mat.albedo_color = Color(0.86, 0.95, 0.99, base_alpha)
	_drifter_wake_mat.emission_enabled = true
	_drifter_wake_mat.emission = Color(0.36, 0.54, 0.62)
	_drifter_wake_mat.emission_energy_multiplier = 0.28
	_drifter_wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drifter_wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drifter_wake_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_drifter_wake_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_drifter_wake_mat.render_priority = 2

	_drifter_wake = MeshInstance3D.new()
	var wplane := PlaneMesh.new()
	wplane.size = wake_size
	wplane.center_offset = Vector3(0.0, 0.0, wake_offset_z)
	_drifter_wake.mesh = wplane
	_drifter_wake.material_override = _drifter_wake_mat
	_drifter_wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drifter_wake)

	_dive_ripple_mat = StandardMaterial3D.new()
	_dive_ripple_mat.albedo_texture = _get_white_foam_tex()
	_dive_ripple_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dive_ripple_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dive_ripple_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_dive_ripple_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_dive_ripple_mat.vertex_color_use_as_albedo = true
	_dive_ripple_mat.render_priority = 2

	_dive_ripple_mm = MultiMesh.new()
	_dive_ripple_mm.transform_format = MultiMesh.TRANSFORM_3D
	_dive_ripple_mm.use_colors = true
	_dive_ripple_mm.instance_count = 36
	_dive_ripple_mm.visible_instance_count = 0
	var rplane := PlaneMesh.new()
	rplane.size = Vector2(1.0, 1.0)
	rplane.material = _dive_ripple_mat
	_dive_ripple_mm.mesh = rplane

	_dive_ripple_mmi = MultiMeshInstance3D.new()
	_dive_ripple_mmi.multimesh = _dive_ripple_mm
	_dive_ripple_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dive_ripple_mmi.top_level = true
	_dive_ripple_mmi.visible = false
	add_child(_dive_ripple_mmi)


func _build_surface_shadow(sz: Vector2, alpha: float, tex: Texture2D, z_off: float = 0.0) -> void:
	_surface_shadow_mat = StandardMaterial3D.new()
	_surface_shadow_mat.albedo_color = Color(0.0, 0.001, 0.004, alpha)
	_surface_shadow_mat.albedo_texture = tex
	_surface_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_surface_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_surface_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_surface_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_surface_shadow_mat.disable_fog = true
	_surface_shadow_mat.render_priority = 1

	_surface_shadow = MeshInstance3D.new()
	var smesh := PlaneMesh.new()
	smesh.size = sz
	smesh.center_offset = Vector3(0.0, 0.0, z_off)
	_surface_shadow.mesh = smesh
	_surface_shadow.material_override = _surface_shadow_mat
	_surface_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_surface_shadow)


func _build_shadow_eel() -> void:
	var vis := SHADOW_EEL_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 3.50, Vector3(0.0, 0.02, 0.0), 0.0)
	_build_wake_and_ripples(Vector2(9.2, 16.5), 3.8, 0.86)
	_build_surface_shadow(Vector2(7.0, 14.5), 0.90, _get_eel_shadow_tex(), 0.35)


func _build_abyssal_maw() -> void:
	var vis := ABYSSAL_MAW_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 1.85, Vector3.ZERO, 0.0)


func _build_mossback() -> void:
	var vis := MOSSBACK_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 2.40, Vector3(0.0, -0.18, 0.0))
	_build_wake_and_ripples(Vector2(15.0, 19.5), 3.8, 0.88)
	_build_surface_shadow(Vector2(16.2, 15.2), 0.92, _get_mossback_shadow_tex(), 0.35)


func _build_skitter() -> void:
	var vis := SKITTER_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 0.58, Vector3(0.0, -0.005, 0.0))
	vis.set_base_anim_speed(1.45 * clampf(speed / maxf(0.1, _base_kind_speed), 0.85, 1.25))
	_build_wake_and_ripples(Vector2(2.1, 3.0), 0.65, 0.84)
	_build_surface_shadow(Vector2(1.75, 2.15), 0.90, _get_skitter_shadow_tex(), 0.035)


func _build_lantern_angler() -> void:
	var vis := LANTERN_ANGLER_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 5.5, Vector3(0.0, -0.40, 0.0))

	_lurker_surface_ghost = Node3D.new()
	_lurker_surface_ghost.visible = false
	add_child(_lurker_surface_ghost)

	_lurker_ghost_shadow_mat = StandardMaterial3D.new()
	_lurker_ghost_shadow_mat.albedo_color = Color(0.01, 0.018, 0.032, 0.68)
	_lurker_ghost_shadow_mat.albedo_texture = _get_lurker_ghost_tex()
	_lurker_ghost_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lurker_ghost_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lurker_ghost_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lurker_ghost_shadow_mat.render_priority = 1

	var shadow_disc := MeshInstance3D.new()
	var smesh := PlaneMesh.new()
	smesh.size = Vector2(5.4, 8.8)
	shadow_disc.mesh = smesh
	shadow_disc.material_override = _lurker_ghost_shadow_mat
	shadow_disc.position = Vector3(0.0, 0.01, 0.55)
	shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lurker_surface_ghost.add_child(shadow_disc)
	_lurker_ghost_shadow_mesh = shadow_disc

	_lurker_ghost_lure_mat = StandardMaterial3D.new()
	_lurker_ghost_lure_mat.albedo_color = Color(0.32, 0.98, 0.86, 0.65)
	_lurker_ghost_lure_mat.albedo_texture = _get_soft_disc_tex()
	_lurker_ghost_lure_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lurker_ghost_lure_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_lurker_ghost_lure_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lurker_ghost_lure_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lurker_ghost_lure_mat.render_priority = 2

	var lure_disc := MeshInstance3D.new()
	var lmesh := PlaneMesh.new()
	lmesh.size = Vector2(3.0, 3.0)
	lure_disc.mesh = lmesh
	lure_disc.material_override = _lurker_ghost_lure_mat
	lure_disc.position = Vector3(0.0, 0.02, -3.5)
	lure_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lurker_surface_ghost.add_child(lure_disc)


func _build_flying_shadow(sz: Vector2, alpha: float, tex: Texture2D = null) -> void:
	_moth_shadow_mat = StandardMaterial3D.new()
	_moth_shadow_mat.albedo_color = Color(0.01, 0.01, 0.018, alpha)
	_moth_shadow_mat.albedo_texture = tex if tex != null else _get_soft_disc_tex()
	_moth_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moth_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_moth_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_moth_shadow_mat.render_priority = 1

	_moth_shadow = MeshInstance3D.new()
	var smesh := PlaneMesh.new()
	smesh.size = sz
	_moth_shadow.mesh = smesh
	_moth_shadow.material_override = _moth_shadow_mat
	_moth_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_moth_shadow)


func _build_gloom_ray() -> void:
	var vis := GLOOM_RAY_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 3.60, Vector3(0.0, 0.14, 0.0))
	_build_wake_and_ripples(Vector2(12.4, 16.0), 3.6, 0.78)
	_build_surface_shadow(Vector2(16.2, 14.2), 0.88, _get_ray_shadow_tex(), 1.4)


func _build_ember_moth() -> void:
	var vis := EMBER_MOTH_SCRIPT.new() as AbyssalCreature
	_attach_visual(vis, 2.35, Vector3.ZERO)
	_build_flying_shadow(Vector2(1.5, 1.1), 0.40)


# ---------------------------------------------------------------------------
# Original Bird / Moth (Restored Pre-Update Model, Shaders & Flutter)
# ---------------------------------------------------------------------------

static func _get_rim_shader() -> Shader:
	if _rim_shader == null:
		_rim_shader = load("res://shaders/creature_rim.gdshader")
	return _rim_shader


static func _get_moth_wing_shader() -> Shader:
	if _moth_wing_shader == null:
		_moth_wing_shader = load("res://shaders/moth_wing.gdshader")
	return _moth_wing_shader


static func _get_moth_wing_tex() -> ImageTexture:
	if _moth_wing_tex != null:
		return _moth_wing_tex
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var mottle_n := FastNoiseLite.new()
	mottle_n.seed = 7071
	mottle_n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	mottle_n.frequency = 0.065
	mottle_n.fractal_octaves = 4

	var dust_n := FastNoiseLite.new()
	dust_n.seed = 8191
	dust_n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	dust_n.frequency = 0.19
	dust_n.fractal_octaves = 3

	for py in h:
		var v := float(py) / float(h - 1)
		for px in w:
			var u := float(px) / float(w - 1)
			var mottle := 0.5 + 0.5 * mottle_n.get_noise_2d(float(px), float(py))
			var dust := 0.5 + 0.5 * dust_n.get_noise_2d(float(px), float(py))

			var dx := maxf(0.02, u)
			var dy := v - 0.30
			var ang := atan2(dy, dx)
			var r_dist := sqrt(dx * dx + dy * dy * 0.65)
			var vein_wave := absf(sin(ang * 13.5 + mottle * 0.8))
			var vein := (1.0 - smoothstep_f(0.03, 0.16, vein_wave)) * smoothstep_f(0.05, 0.25, u) * (1.0 - smoothstep_f(0.84, 0.99, u))

			var outer_band := smoothstep_f(0.68, 0.86, r_dist) * (1.0 - smoothstep_f(0.88, 0.98, r_dist))
			var leading_dark := (1.0 - smoothstep_f(0.0, 0.12, v)) * 0.55

			var eye_d := Vector2((u - 0.56) * 1.1, (v - 0.40) * 1.45).length()
			var eye_ring := 1.0 - smoothstep_f(0.06, 0.115, absf(eye_d - 0.08))
			var eye_pupil := 1.0 - smoothstep_f(0.02, 0.065, eye_d)

			var brightness := lerpf(0.56, 0.98, mottle * 0.68 + dust * 0.32)
			brightness = lerpf(brightness, 0.34, clampf(outer_band * 0.72 + leading_dark + vein * 0.62, 0.0, 1.0))
			brightness = lerpf(brightness, 0.18, clampf(eye_ring * 0.85 + eye_pupil * 0.95, 0.0, 1.0))
			if eye_d > 0.04 and eye_d < 0.07:
				brightness = lerpf(brightness, 0.96, 0.7)

			var density := clampf(0.22 + vein * 0.68 + outer_band * 0.30 + leading_dark * 0.45 + (1.0 - u) * 0.22, 0.15, 1.0)
			var edge_alpha := 1.0 - smoothstep_f(0.92, 1.0, u) * 0.35
			img.set_pixel(px, py, Color(clampf(brightness, 0.10, 1.0), density, mottle, edge_alpha))

	_moth_wing_tex = ImageTexture.create_from_image(img)
	return _moth_wing_tex


static func _add_tri_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_hint: Vector3, uv_a: Vector2 = Vector2.ZERO, uv_b: Vector2 = Vector2.ZERO, uv_c: Vector2 = Vector2.ZERO) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(outward_hint) < 0.0:
		st.set_uv(uv_a); st.add_vertex(a)
		st.set_uv(uv_c); st.add_vertex(c)
		st.set_uv(uv_b); st.add_vertex(b)
	else:
		st.set_uv(uv_a); st.add_vertex(a)
		st.set_uv(uv_b); st.add_vertex(b)
		st.set_uv(uv_c); st.add_vertex(c)


static func _add_quad_outward(st: SurfaceTool, p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3, outward_hint: Vector3) -> void:
	_add_tri_outward(st, p00, p10, p11, outward_hint)
	_add_tri_outward(st, p00, p11, p01, outward_hint)


static func _build_lofted_mesh(stations: Array, radial_segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array[Array] = []
	for s_info in stations:
		var z: float = float(s_info["z"])
		var yc: float = float(s_info.get("y", 0.0))
		var rx: float = float(s_info["rx"])
		var ry: float = float(s_info["ry"])
		var dorsal: float = float(s_info.get("dorsal", 0.0))
		var belly: float = float(s_info.get("belly", 0.0))
		var ring: Array[Vector3] = []
		for i in radial_segs:
			var phi := (float(i) / float(radial_segs)) * TAU
			var cx := cos(phi)
			var sy := sin(phi)
			var vx := cx * rx
			var vy := yc + sy * ry
			if sy > 0.0:
				vy += pow(sy, 2.2) * dorsal
			elif sy < 0.0:
				vy -= pow(-sy, 1.8) * belly
			ring.append(Vector3(vx, vy, z))
		rings.append(ring)

	for r_idx in rings.size() - 1:
		var r0: Array = rings[r_idx]
		var r1: Array = rings[r_idx + 1]
		var c0 := Vector3(0.0, float(stations[r_idx].get("y", 0.0)), float(stations[r_idx]["z"]))
		var c1 := Vector3(0.0, float(stations[r_idx + 1].get("y", 0.0)), float(stations[r_idx + 1]["z"]))
		var center_mid := (c0 + c1) * 0.5
		for i in radial_segs:
			var inx := (i + 1) % radial_segs
			var a: Vector3 = r0[i]
			var b: Vector3 = r0[inx]
			var c: Vector3 = r1[inx]
			var d: Vector3 = r1[i]
			var out_hint := ((a + b + c + d) * 0.25 - center_mid)
			if out_hint.length_squared() < 0.0001:
				out_hint = Vector3.UP
			_add_quad_outward(st, a, b, c, d, out_hint)

	var front_c := Vector3(0.0, float(stations[0].get("y", 0.0)), float(stations[0]["z"]) - 0.06)
	var front_ring: Array = rings[0]
	for i in radial_segs:
		var inx := (i + 1) % radial_segs
		_add_tri_outward(st, front_c, front_ring[inx], front_ring[i], Vector3.FORWARD)

	var last := stations.size() - 1
	var back_c := Vector3(0.0, float(stations[last].get("y", 0.0)), float(stations[last]["z"]) + 0.08)
	var back_ring: Array = rings[last]
	for i in radial_segs:
		var inx := (i + 1) % radial_segs
		_add_tri_outward(st, back_c, back_ring[i], back_ring[inx], Vector3.BACK)

	st.index()
	st.generate_normals()
	return st.commit()


static func _add_fin_ribbon(st: SurfaceTool, root_pts: Array[Vector3], tip_pts: Array[Vector3], thick: float, side_dir: Vector3) -> void:
	for i in root_pts.size() - 1:
		var r0 := root_pts[i]
		var r1 := root_pts[i + 1]
		var t0 := tip_pts[i]
		var t1 := tip_pts[i + 1]
		var r0a := r0 + side_dir * thick
		var r1a := r1 + side_dir * thick
		var r0b := r0 - side_dir * thick
		var r1b := r1 - side_dir * thick
		var t0a := t0 + side_dir * (thick * 0.16)
		var t1a := t1 + side_dir * (thick * 0.16)
		var t0b := t0 - side_dir * (thick * 0.16)
		var t1b := t1 - side_dir * (thick * 0.16)
		_add_quad_outward(st, r0a, r1a, t1a, t0a, side_dir)
		_add_quad_outward(st, r1b, r0b, t0b, t1b, -side_dir)
		var edge_out := ((t0 + t1) * 0.5 - (r0 + r1) * 0.5)
		_add_quad_outward(st, t0a, t1a, t1b, t0b, edge_out)


static func _ensure_moth_meshes() -> void:
	if _moth_body_mesh != null:
		return

	var body_stations := [
		{"z": -0.78, "y": 0.05,  "rx": 0.12, "ry": 0.11, "dorsal": 0.02, "belly": 0.0},
		{"z": -0.58, "y": 0.06,  "rx": 0.21, "ry": 0.19, "dorsal": 0.04, "belly": 0.02},
		{"z": -0.24, "y": 0.05,  "rx": 0.27, "ry": 0.24, "dorsal": 0.05, "belly": 0.04},
		{"z": 0.12,  "y": 0.02,  "rx": 0.25, "ry": 0.22, "dorsal": 0.03, "belly": 0.04},
		{"z": 0.50,  "y": -0.02, "rx": 0.20, "ry": 0.18, "dorsal": 0.02, "belly": 0.02},
		{"z": 0.85,  "y": -0.05, "rx": 0.13, "ry": 0.12, "dorsal": 0.01, "belly": 0.01},
		{"z": 1.08,  "y": -0.07, "rx": 0.05, "ry": 0.05, "dorsal": 0.0,  "belly": 0.0},
	]
	_moth_body_mesh = _build_lofted_mesh(body_stations, 10)

	var ant_st := SurfaceTool.new()
	ant_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a_pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.14, 0.12, -0.22),
		Vector3(0.28, 0.24, -0.45),
		Vector3(0.36, 0.30, -0.66),
	]
	var a_tips: Array[Vector3] = [
		Vector3(0.06, 0.02, 0.02),
		Vector3(0.24, 0.16, -0.18),
		Vector3(0.40, 0.29, -0.40),
		Vector3(0.44, 0.33, -0.64),
	]
	_add_fin_ribbon(ant_st, a_pts, a_tips, 0.015, Vector3.UP)
	ant_st.generate_normals()
	_moth_antenna_mesh = ant_st.commit()

	_moth_wing_r_mesh = _build_moth_wing_mesh(1.0)
	_moth_wing_l_mesh = _build_moth_wing_mesh(-1.0)


static func _build_moth_wing_mesh(side_sign: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var cols := 10
	var rows := 8
	var grid_p: Array[Array] = []
	var grid_uv: Array[Array] = []

	for r in rows + 1:
		var v := float(r) / float(rows)
		var row_p: Array[Vector3] = []
		var row_uv: Array[Vector2] = []
		for c in cols + 1:
			var u := float(c) / float(cols)

			var fore_lobe := sin(clampf(v / 0.62, 0.0, 1.0) * PI * 0.68 + 0.22)
			var hind_lobe := sin(clampf((v - 0.45) / 0.55, 0.0, 1.0) * PI) * 0.72
			var notch := 1.0 - 0.16 * exp(-pow((v - 0.58) / 0.09, 2.0))
			var span_env := maxf(fore_lobe, hind_lobe) * notch
			var scallop := 1.0 + 0.045 * sin(v * 24.0) * smoothstep_f(0.65, 1.0, u)
			var x := side_sign * u * (2.08 * lerpf(0.78, 1.0, span_env) * scallop)

			var lead_z := lerpf(-0.28, -0.92, pow(u, 0.85)) + 0.14 * sin(u * PI)
			var trail_z := lerpf(0.95, 0.24, pow(u, 1.05)) + 0.44 * sin(pow(1.0 - u, 0.7) * PI * 0.85)
			var z := lerpf(lead_z, trail_z, v)

			var y := 0.08 * sin(u * PI) * (1.0 - absf(v - 0.35))
			row_p.append(Vector3(x, y, z))
			row_uv.append(Vector2(u, v))
		grid_p.append(row_p)
		grid_uv.append(row_uv)

	for r in rows:
		for c in cols:
			var p00: Vector3 = grid_p[r][c]
			var p10: Vector3 = grid_p[r][c + 1]
			var p11: Vector3 = grid_p[r + 1][c + 1]
			var p01: Vector3 = grid_p[r + 1][c]
			var u00: Vector2 = grid_uv[r][c]
			var u10: Vector2 = grid_uv[r][c + 1]
			var u11: Vector2 = grid_uv[r + 1][c + 1]
			var u01: Vector2 = grid_uv[r + 1][c]
			_add_tri_outward(st, p00, p10, p11, Vector3.UP, u00, u10, u11)
			_add_tri_outward(st, p00, p11, p01, Vector3.UP, u00, u11, u01)

	st.index()
	st.generate_normals()
	return st.commit()


func _make_rim_material(
	albedo: Color,
	rough: float,
	metal: float,
	rim_col: Color,
	rim_str: float,
	rim_pow: float = 2.4,
	base_emit: Color = Color.BLACK,
	base_emit_e: float = 0.0,
	is_body_part: bool = true
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _get_rim_shader()
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("roughness_val", rough)
	mat.set_shader_parameter("metallic_val", metal)
	mat.set_shader_parameter("rim_color", rim_col)
	mat.set_shader_parameter("rim_strength", rim_str)
	mat.set_shader_parameter("rim_power", rim_pow)
	mat.set_shader_parameter("base_emission", base_emit)
	mat.set_shader_parameter("base_emission_energy", base_emit_e)
	mat.set_shader_parameter("burn_amount", 0.0)
	mat.set_shader_parameter("burn_pulse", 0.0)
	mat.set_shader_parameter("char_amount", 0.0)
	mat.set_shader_parameter("body_vis", 1.0)
	_body_mats.append(mat)
	if is_body_part:
		_body_part_mats.append(mat)
	return mat


func _apply_moth_burn_flicker(burning: bool) -> void:
	var target_burn := 1.0 if burning else 0.0
	_burn_blend = lerpf(_burn_blend, target_burn, 0.35 if burning else 0.18)
	var pulse := 0.5 + 0.5 * sin(_age * 38.0 + _phase)
	var char_t := clampf(1.0 - hp / maxf(0.01, max_hp), 0.0, 1.0)
	for mat in _body_mats:
		mat.set_shader_parameter("burn_amount", _burn_blend)
		mat.set_shader_parameter("burn_pulse", pulse)
		mat.set_shader_parameter("char_amount", char_t)
		mat.set_shader_parameter("hit_flash", _hit_flash)

	var target_lit := 1.0 if (is_illuminated_now or burning) else 0.0
	_beam_lit_blend = lerpf(_beam_lit_blend, target_lit, 0.28 if target_lit > 0.5 else 0.14)
	for wmat in _moth_wing_mats:
		wmat.set_shader_parameter("beam_lit", _beam_lit_blend)
		wmat.set_shader_parameter("burn_amount", _burn_blend)
		wmat.set_shader_parameter("burn_pulse", pulse)
		wmat.set_shader_parameter("char_amount", char_t)
		wmat.set_shader_parameter("hit_flash", _hit_flash)

	_update_moth_eye_glow()


func _update_moth_eye_glow() -> void:
	var throb := 0.88 + 0.12 * sin(_age * (4.0 + _closeness_01 * 5.0) + _phase)
	var close_pow := pow(_closeness_01, 1.25)
	var eye_vis := _emerge_eye_alpha * _eff_horizon_vis
	var halo_scale_mult := lerpf(0.72, 1.0, clampf((eye_vis - 0.14) / 0.86, 0.0, 1.0))

	var eye_e := lerpf(1.45, 6.2, close_pow) * throb * eye_vis
	var eye_col := Color(0.96, 0.76, 0.34).lerp(Color(1.0, 0.92, 0.58), close_pow * 0.65)
	for emat in _moth_eye_mats:
		emat.set_shader_parameter("albedo_color", Color(0.10, 0.08, 0.04).lerp(Color(0.96, 0.80, 0.38), eye_vis))
		emat.set_shader_parameter("rim_strength", 0.55 * eye_vis)
		emat.set_shader_parameter("base_emission", eye_col)
		emat.set_shader_parameter("base_emission_energy", eye_e)
		emat.set_shader_parameter("body_vis", _eff_horizon_vis)
	for i in _moth_eye_halos.size():
		var h := _moth_eye_halos[i]
		var hmat := _moth_eye_halo_mats[i]
		h.visible = _eff_horizon_vis > 0.005
		var hs := lerpf(0.42, 1.05, close_pow) * throb * halo_scale_mult
		h.scale = Vector3.ONE * hs
		hmat.albedo_color = Color(eye_col.r, eye_col.g, eye_col.b, lerpf(0.32, 0.88, close_pow) * eye_vis)


func _build_moth() -> void:
	_ensure_moth_meshes()
	var wing_tex := _get_moth_wing_tex()

	var body_mat := _make_rim_material(
		Color(0.74, 0.72, 0.66),
		0.84,
		0.0,
		Color(0.64, 0.84, 1.0),
		0.60,
		2.3,
		Color(0.36, 0.38, 0.34),
		0.36
	)

	var body_mi := MeshInstance3D.new()
	body_mi.mesh = _moth_body_mesh
	body_mi.material_override = body_mat
	_body_root.add_child(body_mi)
	_body_visual_nodes.append(body_mi)

	for sx in [-1.0, 1.0]:
		var ant := MeshInstance3D.new()
		ant.mesh = _moth_antenna_mesh
		ant.scale = Vector3(sx, 1.0, 1.0)
		ant.position = Vector3(sx * 0.08, 0.13, -0.72)
		ant.material_override = body_mat
		_body_root.add_child(ant)
		_body_visual_nodes.append(ant)

	for sx in [-1.0, 1.0]:
		var emat := _make_rim_material(
			Color(0.96, 0.80, 0.38),
			0.22,
			0.0,
			Color(1.0, 0.90, 0.60),
			0.45,
			1.8,
			Color(0.96, 0.78, 0.34),
			1.2,
			false
		)
		_moth_eye_mats.append(emat)
		var eye := MeshInstance3D.new()
		var esp := SphereMesh.new()
		esp.radius = 0.075
		esp.height = 0.14
		esp.radial_segments = 8
		esp.rings = 4
		eye.mesh = esp
		eye.material_override = emat
		eye.position = Vector3(sx * 0.14, 0.09, -0.72)
		_body_root.add_child(eye)

		var hmat := StandardMaterial3D.new()
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hmat.billboard_keep_scale = true
		hmat.albedo_texture = _get_soft_disc_tex()
		hmat.albedo_color = Color(1.0, 0.84, 0.44, 0.30)
		hmat.disable_fog = true
		hmat.render_priority = 4
		_moth_eye_halo_mats.append(hmat)

		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(1.0, 1.0)
		halo.mesh = hq
		halo.material_override = hmat
		halo.position = Vector3(sx * 0.15, 0.10, -0.73)
		halo.scale = Vector3.ONE * 0.38
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body_root.add_child(halo)
		_moth_eye_halos.append(halo)

	var wing_shader := _get_moth_wing_shader()
	_left_wing = Node3D.new()
	_left_wing.position = Vector3(-0.18, 0.08, -0.14)
	_body_root.add_child(_left_wing)
	_body_visual_nodes.append(_left_wing)

	var lw_mat := ShaderMaterial.new()
	lw_mat.shader = wing_shader
	lw_mat.set_shader_parameter("wing_tex", wing_tex)
	lw_mat.set_shader_parameter("albedo_color", Color(0.86, 0.84, 0.78, 1.0))
	lw_mat.set_shader_parameter("rim_color", Color(0.62, 0.84, 1.0))
	lw_mat.set_shader_parameter("rim_strength", 0.62)
	lw_mat.set_shader_parameter("rim_power", 2.1)
	lw_mat.set_shader_parameter("emerge_alpha", 0.0)
	lw_mat.render_priority = 2
	_moth_wing_mats.append(lw_mat)

	var lw_mesh := MeshInstance3D.new()
	lw_mesh.mesh = _moth_wing_l_mesh
	lw_mesh.material_override = lw_mat
	lw_mesh.scale = Vector3(1.16, 1.0, 1.14)
	_left_wing.add_child(lw_mesh)

	_right_wing = Node3D.new()
	_right_wing.position = Vector3(0.18, 0.08, -0.14)
	_body_root.add_child(_right_wing)
	_body_visual_nodes.append(_right_wing)

	var rw_mat := ShaderMaterial.new()
	rw_mat.shader = wing_shader
	rw_mat.set_shader_parameter("wing_tex", wing_tex)
	rw_mat.set_shader_parameter("albedo_color", Color(0.92, 0.90, 0.84, 1.0))
	rw_mat.set_shader_parameter("rim_color", Color(0.66, 0.86, 1.0))
	rw_mat.set_shader_parameter("rim_strength", 0.68)
	rw_mat.set_shader_parameter("rim_power", 2.0)
	rw_mat.set_shader_parameter("emerge_alpha", 0.0)
	rw_mat.render_priority = 2
	_moth_wing_mats.append(rw_mat)

	var rw_mesh := MeshInstance3D.new()
	rw_mesh.mesh = _moth_wing_r_mesh
	rw_mesh.material_override = rw_mat
	rw_mesh.scale = Vector3(1.16, 1.0, 1.14)
	_right_wing.add_child(rw_mesh)

	_build_flying_shadow(Vector2(4.4, 2.8), 0.56)


func _animate_moth(delta: float) -> void:
	var speed_ratio := clampf(_current_speed / maxf(0.1, _base_kind_speed), 0.65, 2.35)
	var burn_panic := 1.45 if (is_burning_now or dying or _recoil_timer > 0.0) else 1.0
	var rate := speed_ratio * burn_panic
	_anim_phase += delta * 16.5 * rate
	_anim_sub_phase += delta * 27.0 * rate
	_moth_flutter_pos_phase += delta * lerpf(0.85, 1.75, clampf((speed_ratio - 0.65) / 1.6, 0.0, 1.0))

	var beat_mod := 1.0 + 0.30 * sin(_moth_flutter_pos_phase * 4.3)
	var flap := 0.16 + (sin(_anim_phase) + 0.35 * sin(_anim_sub_phase)) * 0.56 * beat_mod
	if _left_wing:
		_left_wing.rotation.z = -flap
		_left_wing.rotation.y = 0.08 * sin(_anim_phase * 0.85)
	if _right_wing:
		_right_wing.rotation.z = flap
		_right_wing.rotation.y = -0.08 * sin(_anim_phase * 0.85)

	_body_root.position = Vector3(
		sin(_moth_flutter_pos_phase * 7.4) * 0.22,
		sin(_moth_flutter_pos_phase * 10.8 + _phase) * 0.26 + cos(_moth_flutter_pos_phase * 4.9) * 0.14,
		cos(_moth_flutter_pos_phase * 6.3 + _phase) * 0.14
	)
	_body_root.rotate_object_local(Vector3.BACK, sin(_moth_flutter_pos_phase * 6.8) * 0.32)
	_body_root.rotate_object_local(Vector3.RIGHT, cos(_moth_flutter_pos_phase * 8.2 + _phase) * 0.18)
