extends AbyssalCreature
class_name KrakenHead

const HEAD_GLB := preload("res://assets/models/kraken_head.glb")
const TEX_ALBEDO := preload("res://assets/textures/kraken_head_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/kraken_head_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/kraken_head_roughness.png")

const EYE_LIGHT_ENERGY := 0.72
const EYE_LIGHT_COLOR := Color(1.0, 0.44, 0.50)

var _eye_light: OmniLight3D
var _skeleton: Skeleton3D
var _exposed: bool = false
var _burning_now: bool = false
var _was_burning_now: bool = false
var _warning_red: bool = false
var _expose_age: float = 0.0
var _hit_flash_spike: float = 0.0
var _vuln_spots: Array[Dictionary] = []


func _ready() -> void:
	_init_creature(
		HEAD_GLB,
		"Idle",
		"Roar",
		"Hit",
		1.25,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		4.0,
		Color(0.80, 0.34, 0.56),
		0.72,
		2.4
	)
	set_surface_style(0.95, 0.68, 0.24, 6.5, 0.48, 0.94, 0.90, 0.86, 0.0)
	if _anim_player != null:
		for one_shot in ["Emerge", "Roar", "Hit", "Sink"]:
			if _anim_player.has_animation(one_shot):
				_anim_player.get_animation(one_shot).loop_mode = Animation.LOOP_NONE

	if _model_root != null:
		var skels := _model_root.find_children("", "Skeleton3D", true, false)
		if not skels.is_empty():
			_skeleton = skels[0] as Skeleton3D

	_eye_light = OmniLight3D.new()
	_eye_light.name = "EyeGlowLight"
	_eye_light.light_color = EYE_LIGHT_COLOR
	_eye_light.light_energy = EYE_LIGHT_ENERGY
	_eye_light.omni_range = 5.5
	_eye_light.shadow_enabled = false
	_eye_light.position = Vector3(0.0, 3.0, 2.5)
	add_child(_eye_light)

	_add_bio_halo(Vector3(-1.36, 2.92, 2.55), 1.85, Color(1.0, 0.44, 0.54), 0.40, "Eye_L", Vector3(0.0, 0.0, 0.25))
	_add_bio_halo(Vector3(1.36, 2.92, 2.55), 1.85, Color(1.0, 0.44, 0.54), 0.40, "Eye_R", Vector3(0.0, 0.0, 0.25))

	_create_vuln_spot("Eye_L", Vector3(-1.36, 2.92, 2.45), 0.58)
	_create_vuln_spot("Eye_R", Vector3(1.36, 2.92, 2.45), 0.58)
	_create_vuln_spot("Mantle", Vector3(0.0, 3.85, 1.35), 0.85)


func _create_vuln_spot(bone_name: String, fallback_pos: Vector3, radius: float) -> void:
	var holder := Node3D.new()
	holder.position = fallback_pos
	holder.visible = false
	add_child(holder)

	var bone_idx := _skeleton.find_bone(bone_name) if _skeleton != null else -1

	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(1.0, 0.24, 0.68)
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(1.0, 0.16, 0.60)
	orb_mat.emission_energy_multiplier = 2.6
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_mat.albedo_color.a = 0.82
	orb_mat.roughness = 0.2

	var orb := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = radius
	sp.height = radius * 2.0
	sp.radial_segments = 12
	sp.rings = 8
	orb.mesh = sp
	orb.material_override = orb_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(orb)

	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.86, 0.96)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.62, 0.88)
	core_mat.emission_energy_multiplier = 3.4
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var core := MeshInstance3D.new()
	var csp := SphereMesh.new()
	csp.radius = radius * 0.52
	csp.height = radius * 1.04
	csp.radial_segments = 10
	csp.rings = 6
	core.mesh = csp
	core.material_override = core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(core)

	_vuln_spots.append({
		"bone_idx": bone_idx,
		"fallback": fallback_pos,
		"node": holder,
		"orb": orb,
		"orb_mat": orb_mat,
		"core": core,
		"core_mat": core_mat,
	})


func set_exposed(exposed: bool) -> void:
	_exposed = exposed
	for vs in _vuln_spots:
		(vs["node"] as Node3D).visible = exposed
	if exposed:
		set_rim_style(Color(1.0, 0.24, 0.64), 1.35, 1.9)
	else:
		set_rim_style(Color(0.74, 0.28, 0.48), 0.62, 2.6)


func set_burn_feedback(burning: bool, warning_red: bool) -> void:
	if burning and not _was_burning_now:
		_hit_flash_spike = maxf(_hit_flash_spike, 1.65)
	_was_burning_now = burning
	_burning_now = burning
	_warning_red = warning_red


func trigger_hit_flash(strength: float = 2.0) -> void:
	_hit_flash_spike = maxf(_hit_flash_spike, strength)
	set_hit_flash(maxf(_hit_flash, strength))


func get_burn_test_points() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for vs in _vuln_spots:
		var node: Node3D = vs["node"]
		pts.append(node.global_position)
	if pts.is_empty():
		pts.append(global_position + Vector3(0.0, 3.2, 0.0))
	return pts


func _process(delta: float) -> void:
	super._process(delta)
	_expose_age += delta
	if _hit_flash_spike > 0.0:
		_hit_flash_spike = maxf(0.0, _hit_flash_spike - delta * 6.0)
	var next_flash := 0.0
	if _burning_now and _exposed and _current_anim != "Sink":
		var sear_pulse := pow(0.5 + 0.5 * sin(_expose_age * 28.0), 1.8)
		next_flash = maxf(_hit_flash_spike, 0.18 + 0.54 * sear_pulse)
	else:
		next_flash = maxf(_hit_flash_spike, move_toward(_hit_flash, 0.0, delta * 9.0))
	set_hit_flash(next_flash)

	_update_vuln_spots()
	if _eye_light != null and not _burn_active:
		var target_energy := EYE_LIGHT_ENERGY
		if _current_anim == "Sink":
			target_energy = 0.0
		elif _exposed:
			target_energy = EYE_LIGHT_ENERGY * (2.4 if _burning_now else 1.75)
		elif _current_anim == "Roar":
			target_energy = EYE_LIGHT_ENERGY * 1.35
		target_energy *= _bio_glow_scale
		_eye_light.light_energy = lerpf(_eye_light.light_energy, target_energy, minf(1.0, delta * 5.0))
		if _exposed and _warning_red:
			_eye_light.light_color = Color(1.0, 0.22, 0.25)
		else:
			_eye_light.light_color = EYE_LIGHT_COLOR


func _update_vuln_spots() -> void:
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	for i in _vuln_spots.size():
		var vs := _vuln_spots[i]
		var holder: Node3D = vs["node"]
		var bone_idx: int = vs["bone_idx"]
		var fallback: Vector3 = vs["fallback"]
		if _skeleton != null and bone_idx != -1 and is_inside_tree():
			var bone_world := _skeleton.global_transform * _skeleton.get_bone_global_pose(bone_idx).origin
			holder.global_position = bone_world + fwd * 0.42
		else:
			holder.position = fallback
		holder.visible = _exposed and visible and _current_anim != "Sink"
		if not holder.visible:
			continue

		var orb: MeshInstance3D = vs["orb"]
		var orb_mat: StandardMaterial3D = vs["orb_mat"]
		var core: MeshInstance3D = vs["core"]
		var core_mat: StandardMaterial3D = vs["core_mat"]
		var pulse := 0.5 + 0.5 * sin(_expose_age * 6.0 + float(i) * 1.9)
		if _burning_now:
			var bp := 0.5 + 0.5 * sin(_expose_age * 42.0 + float(i))
			var s := 1.16 + 0.18 * bp
			orb.scale = Vector3.ONE * s
			core.scale = Vector3.ONE * s
			orb_mat.albedo_color = Color(1.0, 0.55, 0.24, 0.88)
			orb_mat.emission = Color(1.0, 0.44, 0.12)
			orb_mat.emission_energy_multiplier = 3.0 + bp * 2.0
			core_mat.albedo_color = Color(1.0, 0.96, 0.86)
			core_mat.emission = Color(1.0, 0.86, 0.55)
			core_mat.emission_energy_multiplier = 4.0
		elif _warning_red:
			var wp := 0.5 + 0.5 * sin(_expose_age * 24.0 + float(i))
			var s := 1.0 + 0.20 * wp
			orb.scale = Vector3.ONE * s
			core.scale = Vector3.ONE * s
			orb_mat.albedo_color = Color(1.0, 0.20, 0.28, 0.88)
			orb_mat.emission = Color(1.0, 0.10, 0.18)
			orb_mat.emission_energy_multiplier = 2.8 + wp * 1.5
			core_mat.albedo_color = Color(1.0, 0.90, 0.90)
			core_mat.emission = Color(1.0, 0.45, 0.45)
			core_mat.emission_energy_multiplier = 3.6 + wp
		else:
			var s := 0.94 + 0.16 * pulse
			orb.scale = Vector3.ONE * s
			core.scale = Vector3.ONE * (0.95 + 0.14 * pulse)
			orb_mat.albedo_color = Color(1.0, 0.24, 0.68, 0.82)
			orb_mat.emission = Color(1.0, 0.16, 0.60)
			orb_mat.emission_energy_multiplier = 2.4 + pulse * 1.0
			core_mat.albedo_color = Color(1.0, 0.86, 0.96)
			core_mat.emission = Color(1.0, 0.62, 0.88)
			core_mat.emission_energy_multiplier = 3.2 + pulse * 0.9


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


func play_sink() -> void:
	_exposed = false
	for vs in _vuln_spots:
		(vs["node"] as Node3D).visible = false
	_current_anim = "Sink"
	_surge_timer = 0.0
	if _anim_player != null and _anim_player.has_animation("Sink"):
		_anim_player.speed_scale = _base_anim_speed
		_anim_player.stop()
		_anim_player.play("Sink", 0.10)
	animation_state_changed.emit("Sink")


func _on_burn_updated(active: bool, progress: float) -> void:
	if _eye_light == null:
		return
	if not active:
		_eye_light.light_energy = EYE_LIGHT_ENERGY
		_eye_light.light_color = EYE_LIGHT_COLOR
	else:
		_eye_light.light_energy = lerpf(EYE_LIGHT_ENERGY, 0.12, progress)
		_eye_light.light_color = EYE_LIGHT_COLOR.lerp(Color(1.0, 0.42, 0.10), progress)


func _on_animation_finished(anim_name: StringName) -> void:
	var s := String(anim_name)
	if s == "Emerge" or s == "Roar" or s == "Hit":
		play_primary()
