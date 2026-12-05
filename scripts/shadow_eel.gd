extends AbyssalCreature
class_name ShadowEel

const EEL_GLB := preload("res://assets/models/gloom_eel.glb")
const TEX_ALBEDO := preload("res://assets/textures/gloom_eel_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/gloom_eel_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/gloom_eel_roughness.png")

const EYE_LIGHT_ENERGY := 0.26
const EYE_LIGHT_COLOR := Color(0.761, 0.094, 0.357)  # #C2185B magenta

var _eye_light: OmniLight3D


func _ready() -> void:
	_init_creature(
		EEL_GLB,
		"Swim",
		"Attack",
		"Hit",
		3.6,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		3.8,
		Color(0.32, 0.82, 0.98),
		0.86,
		2.25
	)
	set_surface_style(3.6, 0.58, 0.48, 12.0, 0.50, 0.94, 0.90, 0.85, 1.0)
	if _anim_player != null and _anim_player.has_animation("Death"):
		_anim_player.get_animation("Death").loop_mode = Animation.LOOP_NONE

	_eye_light = OmniLight3D.new()
	_eye_light.name = "GloomEelEyeLight"
	_eye_light.light_color = EYE_LIGHT_COLOR
	_eye_light.light_energy = EYE_LIGHT_ENERGY
	_eye_light.omni_range = 1.5
	_eye_light.shadow_enabled = false
	_eye_light.position = Vector3(0.0, 0.10, -1.34)
	add_child(_eye_light)

	_add_bio_halo(Vector3(-0.15, 0.08, -1.30), 0.24, Color(0.96, 0.18, 0.52), 0.36)
	_add_bio_halo(Vector3(0.15, 0.08, -1.30), 0.24, Color(0.96, 0.18, 0.52), 0.36)


func _process(delta: float) -> void:
	super._process(delta)
	if _eye_light != null and not _burn_active:
		var target_e := EYE_LIGHT_ENERGY
		if _current_anim == "Death":
			target_e = 0.02
		elif _current_anim == "Attack":
			target_e = EYE_LIGHT_ENERGY * 1.35
		target_e *= (_horizon_alpha * _horizon_alpha)
		_eye_light.visible = _horizon_alpha > 0.01
		_eye_light.light_energy = lerpf(_eye_light.light_energy, target_e, minf(1.0, delta * 5.0))


func play_swim() -> void:
	play_primary()


func play_attack() -> void:
	play_secondary()


func play_death() -> void:
	_current_anim = "Death"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Death"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Death", 0.12)
	animation_state_changed.emit("Death")


func _on_horizon_alpha_changed() -> void:
	if _eye_light == null:
		return
	_eye_light.visible = _horizon_alpha > 0.01
	if _horizon_alpha <= 0.01:
		_eye_light.light_energy = 0.0


func _on_burn_updated(active: bool, progress: float) -> void:
	if _eye_light == null:
		return
	_eye_light.visible = _horizon_alpha > 0.01
	var h_mul := _horizon_alpha * _horizon_alpha
	if not active:
		_eye_light.light_energy = (EYE_LIGHT_ENERGY if _current_anim != "Death" else 0.02) * h_mul
		_eye_light.light_color = EYE_LIGHT_COLOR
	else:
		_eye_light.light_energy = lerpf(EYE_LIGHT_ENERGY, 0.06, progress) * h_mul
		_eye_light.light_color = EYE_LIGHT_COLOR.lerp(Color(1.0, 0.45, 0.12), progress)
