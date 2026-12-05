extends AbyssalCreature
class_name AbyssalMaw

const MAW_GLB := preload("res://assets/models/abyssal_maw.glb")
const TEX_ALBEDO := preload("res://assets/textures/abyssal_maw_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/abyssal_maw_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/abyssal_maw_roughness.png")

const EYE_LIGHT_ENERGY := 0.55
const EYE_LIGHT_COLOR := Color(0.761, 0.094, 0.357)  # #C2185B magenta
const LURE_LIGHT_ENERGY := 0.58
const LURE_LIGHT_COLOR := Color(0.58, 0.88, 0.96)

var _eye_light: OmniLight3D
var _lure_light: OmniLight3D


func _ready() -> void:
	_init_creature(
		MAW_GLB,
		"Idle",
		"Roar",
		"Hit",
		1.55,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		3.8,
		Color(0.32, 0.84, 0.96),
		0.86,
		2.25
	)
	set_surface_style(1.55, 0.64, 0.48, 9.5, 0.52, 0.94, 0.90, 0.85, 1.0)
	if _anim_player != null:
		if _anim_player.has_animation("Idle"):
			_anim_player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		for one_shot in ["Emerge", "Roar", "Hit", "Retreat"]:
			if _anim_player.has_animation(one_shot):
				_anim_player.get_animation(one_shot).loop_mode = Animation.LOOP_NONE

	_eye_light = OmniLight3D.new()
	_eye_light.name = "AbyssalMawEyeLight"
	_eye_light.light_color = EYE_LIGHT_COLOR
	_eye_light.light_energy = EYE_LIGHT_ENERGY
	_eye_light.omni_range = 3.6
	_eye_light.shadow_enabled = false
	_eye_light.position = Vector3(0.0, 1.05, -2.15)
	add_child(_eye_light)

	_lure_light = OmniLight3D.new()
	_lure_light.name = "AbyssalMawLureLight"
	_lure_light.light_color = LURE_LIGHT_COLOR
	_lure_light.light_energy = LURE_LIGHT_ENERGY
	_lure_light.omni_range = 3.2
	_lure_light.shadow_enabled = false
	_lure_light.position = Vector3(0.0, 0.12, -2.85)
	add_child(_lure_light)

	_add_bio_halo(Vector3(-1.85, 0.92, -2.06), 0.95, Color(0.96, 0.18, 0.52), 0.42, "Eye_L")
	_add_bio_halo(Vector3(1.85, 0.92, -2.06), 0.95, Color(0.96, 0.18, 0.52), 0.42, "Eye_R")
	_add_bio_halo(Vector3(0.0, 0.12, -2.85), 1.15, LURE_LIGHT_COLOR, 0.48, "Lure_Tip")


func _process(delta: float) -> void:
	super._process(delta)
	if not _burn_active:
		var target_eye := EYE_LIGHT_ENERGY
		var target_lure := LURE_LIGHT_ENERGY
		if _current_anim == "Retreat":
			target_eye = 0.04
			target_lure = 0.05
		elif _current_anim == "Hit":
			target_eye = 0.08
		elif _current_anim == "Emerge" and _anim_player != null:
			var pos := _anim_player.current_animation_position
			var open_t := clampf((pos - 1.2) / 1.8, 0.0, 1.0)
			target_eye = lerpf(0.04, EYE_LIGHT_ENERGY, open_t)
			target_lure = lerpf(0.08, LURE_LIGHT_ENERGY, clampf(pos / 2.4, 0.0, 1.0))
		elif _current_anim == "Roar":
			target_eye = EYE_LIGHT_ENERGY * 1.35
			target_lure = LURE_LIGHT_ENERGY * 1.25

		if _eye_light != null:
			_eye_light.light_energy = lerpf(_eye_light.light_energy, target_eye, minf(1.0, delta * 5.0))
		if _lure_light != null:
			_lure_light.light_energy = lerpf(_lure_light.light_energy, target_lure, minf(1.0, delta * 5.0))


func play_idle() -> void:
	play_primary()


func play_roar() -> void:
	play_secondary()


func play_emerge() -> void:
	_current_anim = "Emerge"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Emerge"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Emerge", 0.08)
	animation_state_changed.emit("Emerge")


func play_retreat() -> void:
	_current_anim = "Retreat"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Retreat"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Retreat", 0.10)
	animation_state_changed.emit("Retreat")


func _on_burn_updated(active: bool, progress: float) -> void:
	if _eye_light != null:
		if not active:
			_eye_light.light_energy = EYE_LIGHT_ENERGY
			_eye_light.light_color = EYE_LIGHT_COLOR
		else:
			_eye_light.light_energy = lerpf(EYE_LIGHT_ENERGY, 0.08, progress)
			_eye_light.light_color = EYE_LIGHT_COLOR.lerp(Color(1.0, 0.42, 0.10), progress)
	if _lure_light != null:
		if not active:
			_lure_light.light_energy = LURE_LIGHT_ENERGY
			_lure_light.light_color = LURE_LIGHT_COLOR
		else:
			_lure_light.light_energy = lerpf(LURE_LIGHT_ENERGY, 0.06, progress)
			_lure_light.light_color = LURE_LIGHT_COLOR.lerp(Color(1.0, 0.45, 0.12), progress)


func _on_animation_finished(anim_name: StringName) -> void:
	var s := String(anim_name)
	if s == "Emerge" or s == "Roar" or s == "Hit":
		play_primary()
