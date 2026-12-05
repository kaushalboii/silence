extends Node3D
class_name StormAtmosphere

signal thunder_rumble_requested

const MAX_RAIN_STREAKS := 200
const MAX_RAIN_RINGS := 85
const LIGHTNING_DURATION := 0.58
const SURGE_MIST_DURATION := 14.0

var _sky_mat: ShaderMaterial
var _side_clouds_mat: ShaderMaterial
var _top_clouds_mat: ShaderMaterial
var _victory_sky_mat: ShaderMaterial
var _victory_clouds_mat: ShaderMaterial
var _mist_surface_mat: ShaderMaterial
var _mist_side_mat: ShaderMaterial
var _rain_streak_mat: ShaderMaterial
var _rain_ring_mat: ShaderMaterial

var _sky_mesh: MeshInstance3D
var _side_clouds_mesh: MeshInstance3D
var _top_clouds_mesh: MeshInstance3D
var _victory_sky_mesh: MeshInstance3D
var _victory_clouds_mesh: MeshInstance3D
var _mist_surface_mesh: MeshInstance3D
var _mist_side_near_mesh: MeshInstance3D
var _mist_side_far_mesh: MeshInstance3D

var _rain_streak_mm: MultiMesh
var _rain_streak_mmi: MultiMeshInstance3D
var _rain_ring_mm: MultiMesh
var _rain_ring_mmi: MultiMeshInstance3D

var _lightning_light: DirectionalLight3D

var _atmo_time: float = 0.0
var _moon_breakthrough: float = 0.45
var _rain_intensity: float = 0.0
var _kraken_calm: float = 0.0
var _victory_orbit: bool = false
var _surge_mist_timer: float = 0.0
var _surge_mist_level: float = 0.0

var _lightning_cooldown: float = 24.0
var _lightning_active: bool = false
var _lightning_elapsed: float = 0.0
var _lightning_flash: float = 0.0
var _lightning_dir_x: float = 0.25
var _thunder_pending: bool = false
var _thunder_delay: float = 0.0


func _ready() -> void:
	_build_sky_and_clouds()
	_build_sea_mist()
	_build_rain_streaks()
	_build_rain_rings()
	_build_lightning_light()
	reset_storm()


func reset_storm() -> void:
	_kraken_calm = 0.0
	_victory_orbit = false
	_lightning_cooldown = randf_range(20.0, 32.0)
	_lightning_active = false
	_lightning_elapsed = 0.0
	_lightning_flash = 0.0
	_thunder_pending = false
	_thunder_delay = 0.0
	_surge_mist_timer = 0.0
	_surge_mist_level = 0.0
	if _lightning_light:
		_lightning_light.light_energy = 0.0
	if _victory_sky_mesh:
		_victory_sky_mesh.visible = false
	if _victory_clouds_mesh:
		_victory_clouds_mesh.visible = false


func set_victory_orbit(enabled: bool) -> void:
	_victory_orbit = enabled
	if not enabled:
		if _victory_sky_mesh:
			_victory_sky_mesh.visible = false
		if _victory_clouds_mesh:
			_victory_clouds_mesh.visible = false


func set_kraken_calm(calm_t: float) -> void:
	_kraken_calm = clampf(calm_t, 0.0, 1.0)


func trigger_surge_mist() -> void:
	_surge_mist_timer = SURGE_MIST_DURATION


func set_moon_pos(moon_pos: Vector3) -> void:
	for mat in [_sky_mat, _side_clouds_mat, _top_clouds_mat, _victory_sky_mat, _victory_clouds_mat]:
		if mat:
			mat.set_shader_parameter("moon_pos", moon_pos)


func get_moon_breakthrough() -> float:
	return _moon_breakthrough


func get_lightning_flash() -> float:
	return _lightning_flash


func get_rain_intensity() -> float:
	return _rain_intensity


func trigger_lightning_now() -> void:
	_lightning_active = true
	_lightning_elapsed = 0.0
	_lightning_dir_x = randf_range(-0.72, 0.72)
	_thunder_pending = true
	_thunder_delay = randf_range(0.55, 1.30)
	if _lightning_light:
		_lightning_light.look_at_from_position(
			Vector3(_lightning_dir_x * 28.0, 14.0, -34.0),
			Vector3.ZERO,
			Vector3.UP
		)


func update_atmosphere(
	delta: float,
	side_t: float,
	dawn_t: float,
	night_num: int,
	night_progress_01: float,
	in_gameplay: bool,
	allow_lightning: bool,
	beam_origin: Vector3,
	beam_dir: Vector3,
	beam_reach: float,
	beam_half_angle: float,
	beam_strength: float,
	beam_is_burning: bool,
	dawn_cam_t: float = 0.0,
	sun_pos: Vector3 = Vector3(15.0, -4.0, -82.0),
	sun_vis: float = 0.0
) -> void:
	_atmo_time += delta

	# Moon breaking through storm clouds intermittently (~18s cycle with clear swells)
	var cyc := 0.5 + 0.5 * sin(_atmo_time * 0.34 - 0.4)
	var swell := smoothstep_f(0.32, 0.86, cyc)
	var shimmer := 0.06 * sin(_atmo_time * 1.15) * swell
	_moon_breakthrough = clampf(lerpf(0.16, 0.94, swell) + shimmer, 0.12, 1.0) * (1.0 - dawn_t * 0.7)

	# Escalating rain by night number (0 on menu/tutorial, light on Night 1, heavier on Nights 2 & 3)
	var target_rain := 0.0
	if in_gameplay:
		if night_num == 1:
			target_rain = lerpf(0.10, 0.24, clampf(night_progress_01, 0.0, 1.0))
		elif night_num == 2:
			target_rain = lerpf(0.48, 0.68, clampf(night_progress_01, 0.0, 1.0))
		elif night_num >= 3:
			target_rain = lerpf(0.95, 0.18, _kraken_calm)
	if _victory_orbit:
		target_rain *= (1.0 - smoothstep_f(0.0, 0.42, dawn_t))
	else:
		target_rain *= (1.0 - dawn_t)
	_rain_intensity = move_toward(_rain_intensity, target_rain, delta * 2.5)

	# Distant lightning every 20 to 40 seconds during active storm nights
	if allow_lightning and in_gameplay and night_num >= 1 and dawn_t < 0.2:
		_lightning_cooldown -= delta
		if _lightning_cooldown <= 0.0:
			trigger_lightning_now()
			_lightning_cooldown = randf_range(20.0, 40.0)
	elif not in_gameplay:
		_lightning_active = false
		_thunder_pending = false
		_lightning_flash = 0.0

	if _lightning_active:
		_lightning_elapsed += delta
		if _lightning_elapsed >= LIGHTNING_DURATION:
			_lightning_active = false
			_lightning_flash = 0.0
		else:
			_lightning_flash = _eval_lightning_envelope(_lightning_elapsed) * (1.0 - dawn_t * 0.85)
	else:
		_lightning_flash = 0.0

	if _thunder_pending:
		_thunder_delay -= delta
		if _thunder_delay <= 0.0:
			_thunder_pending = false
			thunder_rumble_requested.emit()

	if _lightning_light:
		_lightning_light.light_energy = _lightning_flash * 2.35

	# Surge mist envelope (ramps up quickly on wave announcement, holds, then slowly clears)
	if _surge_mist_timer > 0.0 and in_gameplay:
		_surge_mist_timer = maxf(0.0, _surge_mist_timer - delta)
		var elapsed := SURGE_MIST_DURATION - _surge_mist_timer
		var ramp_in := smoothstep_f(0.0, 1.6, elapsed)
		var ramp_out := smoothstep_f(0.0, 4.8, _surge_mist_timer)
		var target_surge := ramp_in * ramp_out * (1.0 - dawn_t)
		_surge_mist_level = move_toward(_surge_mist_level, target_surge, delta * 2.4)
	else:
		_surge_mist_timer = 0.0
		_surge_mist_level = move_toward(_surge_mist_level, 0.0, delta * 1.4)

	# Visibility optimization per view
	var sky_vis := maxf(side_t, dawn_cam_t)
	var show_side := sky_vis > 0.005
	var show_top_clouds := sky_vis < 0.55
	var show_surface_mist := side_t < 0.78
	var show_side_mist := side_t > 0.18

	if _sky_mesh:
		_sky_mesh.visible = show_side and not _victory_orbit
	if _side_clouds_mesh:
		_side_clouds_mesh.visible = show_side and not _victory_orbit
	if _victory_sky_mesh:
		_victory_sky_mesh.visible = show_side and _victory_orbit
	if _victory_clouds_mesh:
		_victory_clouds_mesh.visible = show_side and _victory_orbit
	if _top_clouds_mesh:
		_top_clouds_mesh.visible = show_top_clouds
	if _mist_surface_mesh:
		_mist_surface_mesh.visible = show_surface_mist
	if _mist_side_near_mesh:
		_mist_side_near_mesh.visible = show_side_mist
	if _mist_side_far_mesh:
		_mist_side_far_mesh.visible = show_side_mist

	# Sync shader uniforms
	for mat in [_sky_mat, _side_clouds_mat, _top_clouds_mat, _victory_sky_mat, _victory_clouds_mat]:
		if mat:
			mat.set_shader_parameter("side_t", side_t)
			mat.set_shader_parameter("dawn_cam_t", dawn_cam_t)
			mat.set_shader_parameter("dawn_t", dawn_t)
			mat.set_shader_parameter("moon_breakthrough", _moon_breakthrough)
			mat.set_shader_parameter("lightning_flash", _lightning_flash)
			mat.set_shader_parameter("lightning_dir_x", _lightning_dir_x)
			mat.set_shader_parameter("sun_pos", sun_pos)
			mat.set_shader_parameter("sun_vis", sun_vis)

	var b_burn := 1.0 if beam_is_burning else 0.0
	for mmat in [_mist_surface_mat, _mist_side_mat]:
		if mmat:
			mmat.set_shader_parameter("side_t", side_t)
			mmat.set_shader_parameter("dawn_t", dawn_t)
			mmat.set_shader_parameter("moon_breakthrough", _moon_breakthrough)
			mmat.set_shader_parameter("lightning_flash", _lightning_flash)
			mmat.set_shader_parameter("surge_mist", _surge_mist_level)
			mmat.set_shader_parameter("beam_origin", beam_origin)
			mmat.set_shader_parameter("beam_dir", beam_dir)
			mmat.set_shader_parameter("beam_reach", beam_reach)
			mmat.set_shader_parameter("beam_half_angle", beam_half_angle)
			mmat.set_shader_parameter("beam_strength", beam_strength)
			mmat.set_shader_parameter("beam_is_burning", b_burn)

	var streak_count := int(round(float(MAX_RAIN_STREAKS) * _rain_intensity))
	if _rain_streak_mm and _rain_streak_mmi:
		_rain_streak_mm.visible_instance_count = streak_count
		_rain_streak_mmi.visible = streak_count > 0
	if _rain_streak_mat and streak_count > 0:
		_rain_streak_mat.set_shader_parameter("rain_intensity", _rain_intensity)
		_rain_streak_mat.set_shader_parameter("dawn_t", dawn_t)
		_rain_streak_mat.set_shader_parameter("lightning_flash", _lightning_flash)
		_rain_streak_mat.set_shader_parameter("beam_origin", beam_origin)
		_rain_streak_mat.set_shader_parameter("beam_dir", beam_dir)
		_rain_streak_mat.set_shader_parameter("beam_reach", beam_reach)
		_rain_streak_mat.set_shader_parameter("beam_half_angle", beam_half_angle)
		_rain_streak_mat.set_shader_parameter("beam_strength", beam_strength)

	var ring_count := int(round(float(MAX_RAIN_RINGS) * _rain_intensity))
	var rings_vis := ring_count > 0 and side_t < 0.65
	if _rain_ring_mm and _rain_ring_mmi:
		_rain_ring_mm.visible_instance_count = ring_count if rings_vis else 0
		_rain_ring_mmi.visible = rings_vis
	if _rain_ring_mat and rings_vis:
		_rain_ring_mat.set_shader_parameter("rain_intensity", _rain_intensity)
		_rain_ring_mat.set_shader_parameter("side_t", side_t)
		_rain_ring_mat.set_shader_parameter("dawn_t", dawn_t)
		_rain_ring_mat.set_shader_parameter("lightning_flash", _lightning_flash)
		_rain_ring_mat.set_shader_parameter("beam_origin", beam_origin)
		_rain_ring_mat.set_shader_parameter("beam_dir", beam_dir)
		_rain_ring_mat.set_shader_parameter("beam_reach", beam_reach)
		_rain_ring_mat.set_shader_parameter("beam_half_angle", beam_half_angle)
		_rain_ring_mat.set_shader_parameter("beam_strength", beam_strength)


func _eval_lightning_envelope(t: float) -> float:
	if t < 0.05:
		return clampf(t / 0.05, 0.0, 1.0)
	if t < 0.14:
		return lerpf(1.0, 0.22, (t - 0.05) / 0.09)
	if t < 0.21:
		return lerpf(0.22, 0.80, (t - 0.14) / 0.07)
	return 0.80 * pow(clampf(1.0 - (t - 0.21) / (LIGHTNING_DURATION - 0.21), 0.0, 1.0), 1.8)


func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _build_sky_and_clouds() -> void:
	var sky_shader := load("res://shaders/storm_sky.gdshader")

	# 1) Deep sky gradient backdrop behind moon (side view)
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = sky_shader
	_sky_mat.set_shader_parameter("layer_mode", 0)
	_sky_mat.render_priority = -3

	_sky_mesh = MeshInstance3D.new()
	var sky_plane := PlaneMesh.new()
	sky_plane.size = Vector2(340.0, 130.0)
	_sky_mesh.mesh = sky_plane
	_sky_mesh.material_override = _sky_mat
	_sky_mesh.rotation.x = PI * 0.5
	_sky_mesh.position = Vector3(0.0, 62.0, -84.0)
	_sky_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky_mesh.visible = false
	add_child(_sky_mesh)

	# 2) Side-view drifting moonlit storm clouds in front of moon
	_side_clouds_mat = ShaderMaterial.new()
	_side_clouds_mat.shader = sky_shader
	_side_clouds_mat.set_shader_parameter("layer_mode", 1)
	_side_clouds_mat.render_priority = -1

	_side_clouds_mesh = MeshInstance3D.new()
	var sc_plane := PlaneMesh.new()
	sc_plane.size = Vector2(300.0, 112.0)
	_side_clouds_mesh.mesh = sc_plane
	_side_clouds_mesh.material_override = _side_clouds_mat
	_side_clouds_mesh.rotation.x = PI * 0.5
	_side_clouds_mesh.position = Vector3(0.0, 54.0, -72.0)
	_side_clouds_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_side_clouds_mesh.visible = false
	add_child(_side_clouds_mesh)

	# 3) Top-down perimeter storm cloud banks at outer edges of the view
	_top_clouds_mat = ShaderMaterial.new()
	_top_clouds_mat.shader = sky_shader
	_top_clouds_mat.set_shader_parameter("layer_mode", 2)
	_top_clouds_mat.render_priority = 3

	_top_clouds_mesh = MeshInstance3D.new()
	var tc_plane := PlaneMesh.new()
	tc_plane.size = Vector2(150.0, 140.0)
	_top_clouds_mesh.mesh = tc_plane
	_top_clouds_mesh.material_override = _top_clouds_mat
	_top_clouds_mesh.position = Vector3(0.0, 16.0, 4.0)
	_top_clouds_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_top_clouds_mesh)

	# 4) 360-degree cylindrical sky & cloud layers used only during victory camera orbit
	_victory_sky_mat = ShaderMaterial.new()
	_victory_sky_mat.shader = sky_shader
	_victory_sky_mat.set_shader_parameter("layer_mode", 0)
	_victory_sky_mat.set_shader_parameter("is_cylindrical", 1.0)
	_victory_sky_mat.render_priority = -3

	_victory_sky_mesh = MeshInstance3D.new()
	var v_sky_cyl := CylinderMesh.new()
	v_sky_cyl.top_radius = 96.0
	v_sky_cyl.bottom_radius = 96.0
	v_sky_cyl.height = 130.0
	v_sky_cyl.radial_segments = 64
	v_sky_cyl.rings = 1
	v_sky_cyl.cap_top = false
	v_sky_cyl.cap_bottom = false
	_victory_sky_mesh.mesh = v_sky_cyl
	_victory_sky_mesh.material_override = _victory_sky_mat
	_victory_sky_mesh.position = Vector3(0.0, 62.0, 0.0)
	_victory_sky_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_victory_sky_mesh.visible = false
	add_child(_victory_sky_mesh)

	_victory_clouds_mat = ShaderMaterial.new()
	_victory_clouds_mat.shader = sky_shader
	_victory_clouds_mat.set_shader_parameter("layer_mode", 1)
	_victory_clouds_mat.set_shader_parameter("is_cylindrical", 1.0)
	_victory_clouds_mat.render_priority = -1

	_victory_clouds_mesh = MeshInstance3D.new()
	var v_cloud_cyl := CylinderMesh.new()
	v_cloud_cyl.top_radius = 84.0
	v_cloud_cyl.bottom_radius = 84.0
	v_cloud_cyl.height = 112.0
	v_cloud_cyl.radial_segments = 64
	v_cloud_cyl.rings = 1
	v_cloud_cyl.cap_top = false
	v_cloud_cyl.cap_bottom = false
	_victory_clouds_mesh.mesh = v_cloud_cyl
	_victory_clouds_mesh.material_override = _victory_clouds_mat
	_victory_clouds_mesh.position = Vector3(0.0, 54.0, 0.0)
	_victory_clouds_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_victory_clouds_mesh.visible = false
	add_child(_victory_clouds_mesh)


func _build_sea_mist() -> void:
	var mist_shader := load("res://shaders/sea_mist.gdshader")

	# Horizontal low sea mist layer over water (top-down view)
	_mist_surface_mat = ShaderMaterial.new()
	_mist_surface_mat.shader = mist_shader
	_mist_surface_mat.set_shader_parameter("is_side_plane", 0.0)
	_mist_surface_mat.render_priority = 2

	_mist_surface_mesh = MeshInstance3D.new()
	var mp := PlaneMesh.new()
	mp.size = Vector2(124.0, 124.0)
	_mist_surface_mesh.mesh = mp
	_mist_surface_mesh.material_override = _mist_surface_mat
	_mist_surface_mesh.position = Vector3(0.0, 0.34, 0.0)
	_mist_surface_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist_surface_mesh)

	# Vertical low sea mist banks hugging the waterline (side view)
	_mist_side_mat = ShaderMaterial.new()
	_mist_side_mat.shader = mist_shader
	_mist_side_mat.set_shader_parameter("is_side_plane", 1.0)
	_mist_side_mat.render_priority = 2

	var sp_plane := PlaneMesh.new()
	sp_plane.size = Vector2(136.0, 4.6)

	_mist_side_near_mesh = MeshInstance3D.new()
	_mist_side_near_mesh.mesh = sp_plane
	_mist_side_near_mesh.material_override = _mist_side_mat
	_mist_side_near_mesh.rotation.x = PI * 0.5
	_mist_side_near_mesh.position = Vector3(0.0, 2.25, -4.5)
	_mist_side_near_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist_side_near_mesh.visible = false
	add_child(_mist_side_near_mesh)

	_mist_side_far_mesh = MeshInstance3D.new()
	_mist_side_far_mesh.mesh = sp_plane
	_mist_side_far_mesh.material_override = _mist_side_mat
	_mist_side_far_mesh.rotation.x = PI * 0.5
	_mist_side_far_mesh.position = Vector3(0.0, 2.25, -16.5)
	_mist_side_far_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mist_side_far_mesh.visible = false
	add_child(_mist_side_far_mesh)


func _build_rain_streaks() -> void:
	_rain_streak_mat = ShaderMaterial.new()
	_rain_streak_mat.shader = load("res://shaders/rain_streak.gdshader")
	_rain_streak_mat.render_priority = 4

	var q := QuadMesh.new()
	q.size = Vector2(0.095, 2.15)
	q.material = _rain_streak_mat

	_rain_streak_mm = MultiMesh.new()
	_rain_streak_mm.transform_format = MultiMesh.TRANSFORM_3D
	_rain_streak_mm.use_colors = false
	_rain_streak_mm.use_custom_data = true
	_rain_streak_mm.instance_count = MAX_RAIN_STREAKS
	_rain_streak_mm.visible_instance_count = 0
	_rain_streak_mm.mesh = q

	var rng := RandomNumberGenerator.new()
	rng.seed = 918273
	for i in MAX_RAIN_STREAKS:
		var rx := rng.randf_range(-36.0, 36.0)
		var rz := rng.randf_range(-34.0, 18.0)
		_rain_streak_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rx, 0.0, rz)))
		_rain_streak_mm.set_instance_custom_data(i, Color(
			rng.randf(),
			rng.randf_range(0.95, 1.45),
			rng.randf_range(0.75, 1.35),
			rng.randf_range(0.55, 1.0)
		))

	_rain_streak_mmi = MultiMeshInstance3D.new()
	_rain_streak_mmi.multimesh = _rain_streak_mm
	_rain_streak_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_streak_mmi.custom_aabb = AABB(Vector3(-44.0, -2.0, -40.0), Vector3(88.0, 36.0, 64.0))
	_rain_streak_mmi.visible = false
	add_child(_rain_streak_mmi)


func _build_rain_rings() -> void:
	_rain_ring_mat = ShaderMaterial.new()
	_rain_ring_mat.shader = load("res://shaders/rain_ring.gdshader")
	_rain_ring_mat.render_priority = 1

	var p := PlaneMesh.new()
	p.size = Vector2(1.65, 1.65)
	p.material = _rain_ring_mat

	_rain_ring_mm = MultiMesh.new()
	_rain_ring_mm.transform_format = MultiMesh.TRANSFORM_3D
	_rain_ring_mm.use_colors = false
	_rain_ring_mm.use_custom_data = true
	_rain_ring_mm.instance_count = MAX_RAIN_RINGS
	_rain_ring_mm.visible_instance_count = 0
	_rain_ring_mm.mesh = p

	var rng := RandomNumberGenerator.new()
	rng.seed = 445566
	for i in MAX_RAIN_RINGS:
		var rx := rng.randf_range(-34.0, 34.0)
		var rz := rng.randf_range(-34.0, 16.0)
		# Keep rings off the rocky island center
		if rx * rx + rz * rz < 27.0:
			var ang := rng.randf_range(0.0, TAU)
			var rad := rng.randf_range(5.4, 28.0)
			rx = cos(ang) * rad
			rz = sin(ang) * rad
		_rain_ring_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rx, 0.17, rz)))
		_rain_ring_mm.set_instance_custom_data(i, Color(
			rng.randf(),
			rng.randf_range(0.75, 1.35),
			rng.randf_range(0.70, 1.25),
			rng.randf_range(0.55, 1.0)
		))

	_rain_ring_mmi = MultiMeshInstance3D.new()
	_rain_ring_mmi.multimesh = _rain_ring_mm
	_rain_ring_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain_ring_mmi.custom_aabb = AABB(Vector3(-42.0, -1.0, -42.0), Vector3(84.0, 3.0, 68.0))
	_rain_ring_mmi.visible = false
	add_child(_rain_ring_mmi)


func _build_lightning_light() -> void:
	_lightning_light = DirectionalLight3D.new()
	_lightning_light.light_color = Color(0.76, 0.88, 1.0)
	_lightning_light.light_energy = 0.0
	_lightning_light.shadow_enabled = false
	add_child(_lightning_light)
	_lightning_light.look_at_from_position(Vector3(8.0, 14.0, -34.0), Vector3.ZERO, Vector3.UP)
