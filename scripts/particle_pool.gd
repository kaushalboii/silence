extends Node3D
class_name ParticlePool

const MAX_SPARKS := 520
const MAX_SMOKE := 340
const MAX_DEBRIS := 260
const MAX_FLASHES := 28
const MAX_FLASH_LIGHTS := 3

var _spark_mm: MultiMesh
var _smoke_mm: MultiMesh
var _debris_mm: MultiMesh
var _flash_mm: MultiMesh
var _spark_mmi: MultiMeshInstance3D
var _smoke_mmi: MultiMeshInstance3D
var _debris_mmi: MultiMeshInstance3D
var _flash_mmi: MultiMeshInstance3D

# Particle arrays
var _sparks: Array[Dictionary] = []
var _smoke: Array[Dictionary] = []
var _debris: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _flash_lights: Array[Dictionary] = []

var _time_acc: float = 0.0


func _ready() -> void:
	var glow_tex := _make_radial_tex(32, 0.22, 0.65)
	var smoke_tex := _make_radial_tex(48, 0.35, 0.48)
	var flash_tex := _make_radial_tex(48, 0.14, 0.85)

	# 1) Additive sparks & glowing embers (soft radial billboards)
	_spark_mm = MultiMesh.new()
	_spark_mm.transform_format = MultiMesh.TRANSFORM_3D
	_spark_mm.use_colors = true
	_spark_mm.instance_count = MAX_SPARKS
	_spark_mm.visible_instance_count = 0
	var spark_quad := QuadMesh.new()
	spark_quad.size = Vector2(1.0, 1.0)
	_spark_mm.mesh = spark_quad

	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spark_mat.billboard_keep_scale = true
	spark_mat.albedo_texture = glow_tex
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.disable_fog = true
	spark_mat.render_priority = 4
	_spark_mm.mesh.surface_set_material(0, spark_mat)

	_spark_mmi = MultiMeshInstance3D.new()
	_spark_mmi.multimesh = _spark_mm
	_spark_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spark_mmi)

	# 2) Soft curling smoke & steam puffs (alpha-blended billboards)
	_smoke_mm = MultiMesh.new()
	_smoke_mm.transform_format = MultiMesh.TRANSFORM_3D
	_smoke_mm.use_colors = true
	_smoke_mm.instance_count = MAX_SMOKE
	_smoke_mm.visible_instance_count = 0
	var smoke_quad := QuadMesh.new()
	smoke_quad.size = Vector2(1.0, 1.0)
	_smoke_mm.mesh = smoke_quad

	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smoke_mat.billboard_keep_scale = true
	smoke_mat.albedo_texture = smoke_tex
	smoke_mat.vertex_color_use_as_albedo = true
	smoke_mat.render_priority = 3
	_smoke_mm.mesh.surface_set_material(0, smoke_mat)

	_smoke_mmi = MultiMeshInstance3D.new()
	_smoke_mmi.multimesh = _smoke_mm
	_smoke_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke_mmi)

	# 3) Ash flakes & wood debris chunks
	_debris_mm = MultiMesh.new()
	_debris_mm.transform_format = MultiMesh.TRANSFORM_3D
	_debris_mm.use_colors = true
	_debris_mm.instance_count = MAX_DEBRIS
	_debris_mm.visible_instance_count = 0
	var debris_mesh := BoxMesh.new()
	debris_mesh.size = Vector3(1.0, 1.0, 1.0)
	_debris_mm.mesh = debris_mesh

	var debris_mat := StandardMaterial3D.new()
	debris_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	debris_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	debris_mat.vertex_color_use_as_albedo = true
	debris_mat.render_priority = 3
	_debris_mm.mesh.surface_set_material(0, debris_mat)

	_debris_mmi = MultiMeshInstance3D.new()
	_debris_mmi.multimesh = _debris_mm
	_debris_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_debris_mmi)

	# 4) Brief additive kill flashes
	_flash_mm = MultiMesh.new()
	_flash_mm.transform_format = MultiMesh.TRANSFORM_3D
	_flash_mm.use_colors = true
	_flash_mm.instance_count = MAX_FLASHES
	_flash_mm.visible_instance_count = 0
	var flash_quad := QuadMesh.new()
	flash_quad.size = Vector2(1.0, 1.0)
	_flash_mm.mesh = flash_quad

	var flash_mat := StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flash_mat.billboard_keep_scale = true
	flash_mat.albedo_texture = flash_tex
	flash_mat.vertex_color_use_as_albedo = true
	flash_mat.disable_fog = true
	flash_mat.render_priority = 6
	_flash_mm.mesh.surface_set_material(0, flash_mat)

	_flash_mmi = MultiMeshInstance3D.new()
	_flash_mmi.multimesh = _flash_mm
	_flash_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash_mmi)

	for i in MAX_FLASH_LIGHTS:
		var fl := OmniLight3D.new()
		fl.name = "KillFlashLight_%d" % i
		fl.shadow_enabled = false
		fl.light_energy = 0.0
		fl.visible = false
		add_child(fl)
		_flash_lights.append({
			"light": fl,
			"life": 0.0,
			"max_life": 0.1,
			"peak_energy": 0.0,
		})


func _make_radial_tex(sz: int, mid_pos: float, mid_alpha: float) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(mid_pos, Color(1.0, 1.0, 1.0, mid_alpha))
	grad.add_point(0.72, Color(1.0, 1.0, 1.0, 0.12))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = sz
	tex.height = sz
	return tex


func clear_all() -> void:
	_sparks.clear()
	_smoke.clear()
	_debris.clear()
	_flashes.clear()
	_spark_mm.visible_instance_count = 0
	_smoke_mm.visible_instance_count = 0
	_debris_mm.visible_instance_count = 0
	if _flash_mm:
		_flash_mm.visible_instance_count = 0
	for fl_info in _flash_lights:
		var fl: OmniLight3D = fl_info["light"]
		fl.visible = false
		fl.light_energy = 0.0
		fl_info["life"] = 0.0


func spawn_smoulder(pos: Vector3, ember_count: int = 2, smoke_count: int = 1, ember_tint: Color = Color(1.0, 0.48, 0.10)) -> void:
	# Glowing orange embers drifting up with storm wind
	for i in ember_count:
		if _sparks.size() >= MAX_SPARKS:
			break
		var vel := Vector3(
			randf_range(0.15, 1.55),
			randf_range(1.4, 3.2),
			randf_range(-0.95, 0.75)
		)
		var col := ember_tint.lerp(Color(1.0, 0.78, 0.24), randf() * 0.45)
		col.a = 1.0
		_sparks.append({
			"pos": pos + Vector3(randf_range(-0.48, 0.48), randf_range(0.0, 0.4), randf_range(-0.48, 0.48)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.50, 1.05),
			"size": randf_range(0.20, 0.38),
			"color": col,
			"gravity": -0.75,
			"wind": 1.25,
			"drag": 1.1,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": randf_range(1.4, 2.8),
			"phase": randf_range(0.0, TAU),
		})

	# Curling smoke puffs with warm ember underglow
	for i in smoke_count:
		if _smoke.size() >= MAX_SMOKE:
			break
		var vel := Vector3(
			randf_range(0.35, 1.35),
			randf_range(1.35, 2.75),
			randf_range(-0.55, 0.45)
		)
		var warm_mix := 0.25 + randf() * 0.28
		var col := Color(0.28, 0.27, 0.30, 0.80).lerp(Color(0.68, 0.32, 0.12, 0.76), warm_mix)
		_smoke.append({
			"pos": pos + Vector3(randf_range(-0.35, 0.35), randf_range(0.10, 0.45), randf_range(-0.35, 0.35)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.95, 1.55),
			"size": randf_range(0.75, 1.25),
			"end_scale": randf_range(2.1, 3.0),
			"color": col,
			"gravity": -0.55,
			"wind": 1.5,
			"drag": 1.0,
			"phase": randf_range(0.0, TAU),
		})


func spawn_steam(pos: Vector3, count: int = 2, size_scale: float = 1.0, out_dir: Vector3 = Vector3.UP, is_burst: bool = false) -> void:
	var dir_n := out_dir.normalized() if out_dir.length_squared() > 0.001 else Vector3.UP
	var p_scale := pow(clampf(size_scale, 0.45, 3.6), 0.62)
	var spd_scale := lerpf(0.78, 1.52, clampf((size_scale - 0.55) / 2.85, 0.0, 1.0))
	var spread_r := (0.72 if is_burst else 0.48) * p_scale
	for i in count:
		if _smoke.size() >= MAX_SMOKE:
			break
		var ang := randf_range(0.0, TAU)
		var rad_spd := randf_range(1.2, 4.0) if is_burst else randf_range(0.55, 2.0)
		var vel := Vector3(
			cos(ang) * rad_spd * spd_scale + dir_n.x * 1.25 * spd_scale,
			randf_range(1.8, 4.5) * spd_scale + maxf(0.0, dir_n.y) * 1.15,
			sin(ang) * rad_spd * spd_scale + dir_n.z * 1.25 * spd_scale
		)
		var alpha := randf_range(0.58, 0.78) if is_burst else randf_range(0.46, 0.66)
		var col := Color(0.86, 0.93, 0.98, alpha).lerp(Color(0.98, 0.99, 1.0, alpha), randf() * 0.6)
		_smoke.append({
			"pos": pos + Vector3(randf_range(-spread_r, spread_r), randf_range(-0.15 * p_scale, 0.42 * p_scale), randf_range(-spread_r, spread_r)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.55, 0.96) if is_burst else randf_range(0.42, 0.78),
			"size": randf_range(0.56, 0.98) * p_scale * (1.22 if is_burst else 0.96),
			"end_scale": randf_range(2.3, 3.5),
			"color": col,
			"gravity": -0.95 * spd_scale,
			"wind": 1.35,
			"drag": 1.45 if is_burst else 1.25,
			"phase": randf_range(0.0, TAU),
			"fast_fade": true,
		})


func spawn_kill_burst(pos: Vector3, size_scale: float = 1.0, ember_tint: Color = Color(1.0, 0.55, 0.18)) -> void:
	var s_clamped := clampf(size_scale, 0.45, 3.6)
	var p_scale := pow(s_clamped, 0.62)
	var spd_scale := lerpf(0.75, 1.55, clampf((s_clamped - 0.55) / 2.85, 0.0, 1.0))

	# 1) Short burst of bright sparks & glowing embers
	var ember_n := clampi(int(round(16.0 * s_clamped)), 8, 52)
	for i in ember_n:
		if _sparks.size() >= MAX_SPARKS:
			break
		var ang := randf_range(0.0, TAU)
		var out_spd := randf_range(1.6, 5.8) * spd_scale
		var is_hot_spark := i < (ember_n * 3) / 5
		var vel := Vector3(
			cos(ang) * out_spd + 0.45,
			(randf_range(2.0, 6.2) if is_hot_spark else randf_range(1.2, 3.4)) * spd_scale,
			sin(ang) * out_spd
		)
		var col := Color(1.0, 0.92, 0.56, 1.0) if is_hot_spark else ember_tint.lerp(Color(1.0, 0.36, 0.06), randf() * 0.5)
		col.a = 1.0
		_sparks.append({
			"pos": pos + Vector3(randf_range(-0.42, 0.42) * p_scale, randf_range(-0.15, 0.40) * p_scale, randf_range(-0.42, 0.42) * p_scale),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.32, 0.68) if is_hot_spark else randf_range(0.75, 1.35),
			"size": (randf_range(0.20, 0.38) if is_hot_spark else randf_range(0.18, 0.34)) * p_scale,
			"color": col,
			"gravity": 5.8 if is_hot_spark else -0.65,
			"wind": 0.9 if is_hot_spark else 1.6,
			"drag": 1.8 if is_hot_spark else 1.15,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.65 if is_hot_spark else 2.1,
			"phase": randf_range(0.0, TAU),
		})

	# 2) Short burst of steam puffs at the point of the kill
	var steam_n := clampi(int(round(8.0 * s_clamped)), 4, 24)
	spawn_steam(pos, steam_n, s_clamped, Vector3.UP, true)

	# 3) Drifting ash flakes
	var ash_n := clampi(int(round(12.0 * s_clamped)), 6, 36)
	for i in ash_n:
		if _debris.size() >= MAX_DEBRIS:
			break
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(0.9, 3.0) * spd_scale
		var vel := Vector3(
			cos(ang) * spd + 0.65,
			randf_range(1.0, 3.2) * spd_scale,
			sin(ang) * spd
		)
		var is_ember := randf() < 0.30
		var col := ember_tint if is_ember else Color(0.16, 0.16, 0.18, 0.88)
		_debris.append({
			"pos": pos + Vector3(randf_range(-0.45, 0.45) * p_scale, randf_range(-0.15, 0.40) * p_scale, randf_range(-0.45, 0.45) * p_scale),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.85, 1.65),
			"size": randf_range(0.08, 0.17) * p_scale,
			"color": col,
			"gravity": -0.30,
			"wind": 1.45,
			"drag": 1.1,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-7.0, 7.0),
			"turbulence": 1.4,
			"phase": randf_range(0.0, TAU),
		})

	# 4) Warm dark smoke core puffs
	var puff_n := clampi(int(round(4.0 * s_clamped)), 2, 11)
	for i in puff_n:
		if _smoke.size() >= MAX_SMOKE:
			break
		var vel := Vector3(
			randf_range(-0.5, 1.6) * spd_scale,
			randf_range(0.9, 2.4) * spd_scale,
			randf_range(-1.0, 1.0) * spd_scale
		)
		var col := Color(0.18, 0.17, 0.20, 0.56).lerp(Color(0.42, 0.24, 0.14, 0.50), randf() * 0.28)
		_smoke.append({
			"pos": pos + Vector3(randf_range(-0.4, 0.4) * p_scale, randf_range(0.0, 0.35) * p_scale, randf_range(-0.4, 0.4) * p_scale),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.85, 1.45),
			"size": randf_range(0.65, 1.12) * p_scale,
			"end_scale": randf_range(2.0, 2.8),
			"color": col,
			"gravity": -0.35,
			"wind": 1.5,
			"drag": 1.0,
			"phase": randf_range(0.0, TAU),
		})


func spawn_kill_flash(pos: Vector3, size_scale: float = 1.0, flash_color: Color = Color(1.0, 0.88, 0.54)) -> void:
	var s_clamped := clampf(size_scale, 0.45, 3.6)
	var dur_scale := lerpf(0.78, 1.65, clampf((s_clamped - 0.55) / 2.85, 0.0, 1.0))

	# Intense white-hot inner flash
	if _flashes.size() < MAX_FLASHES:
		_flashes.append({
			"pos": pos,
			"life": 0.0,
			"max_life": 0.13 * dur_scale,
			"start_size": 1.3 * s_clamped,
			"end_size": 3.4 * s_clamped,
			"color": Color(1.0, 0.98, 0.90, 0.96),
		})
	# Broader colored bloom halo flash
	if _flashes.size() < MAX_FLASHES:
		_flashes.append({
			"pos": pos,
			"life": 0.0,
			"max_life": 0.21 * dur_scale,
			"start_size": 2.1 * s_clamped,
			"end_size": 5.6 * s_clamped,
			"color": Color(flash_color.r, flash_color.g, flash_color.b, 0.82),
		})

	# Pooled brief OmniLight3D illumination pulse around kill point
	if not _flash_lights.is_empty():
		var chosen_idx := 0
		var best_score := 999999.0
		for i in _flash_lights.size():
			var fl_info := _flash_lights[i]
			var rem := maxf(0.0, float(fl_info["max_life"]) - float(fl_info["life"]))
			var score := rem * float(fl_info["peak_energy"])
			if score < best_score:
				best_score = score
				chosen_idx = i
		var slot := _flash_lights[chosen_idx]
		var fl: OmniLight3D = slot["light"]
		var light_dur := 0.20 * dur_scale
		var peak_e := clampf(1.35 * s_clamped, 0.75, 5.2)
		fl.global_position = pos + Vector3(0.0, 0.45, 0.0)
		fl.light_color = flash_color
		fl.omni_range = clampf(4.6 * s_clamped, 2.4, 18.0)
		fl.light_energy = peak_e
		fl.visible = true
		slot["life"] = 0.0
		slot["max_life"] = light_dur
		slot["peak_energy"] = peak_e


func spawn_ash_burst(pos: Vector3, count: int, ember_tint: Color = Color(1.0, 0.55, 0.18)) -> void:
	# 1) Burst of bright additive sparks & glowing embers
	var spark_n := maxi(8, count)
	for i in spark_n:
		if _sparks.size() >= MAX_SPARKS:
			break
		var ang := randf_range(0.0, TAU)
		var out_spd := randf_range(1.4, 5.2)
		var is_hot_spark := i < spark_n / 2
		var vel := Vector3(
			cos(ang) * out_spd + 0.5,
			randf_range(1.8, 5.8) if is_hot_spark else randf_range(1.0, 3.0),
			sin(ang) * out_spd
		)
		var col := Color(1.0, 0.90, 0.52, 1.0) if is_hot_spark else ember_tint.lerp(Color(1.0, 0.36, 0.06), randf() * 0.5)
		col.a = 1.0
		_sparks.append({
			"pos": pos + Vector3(randf_range(-0.35, 0.35), randf_range(-0.1, 0.35), randf_range(-0.35, 0.35)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.35, 0.72) if is_hot_spark else randf_range(0.85, 1.55),
			"size": randf_range(0.18, 0.36) if is_hot_spark else randf_range(0.16, 0.30),
			"color": col,
			"gravity": 5.5 if is_hot_spark else -0.55,
			"wind": 0.9 if is_hot_spark else 1.6,
			"drag": 1.8 if is_hot_spark else 1.1,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.6 if is_hot_spark else 2.0,
			"phase": randf_range(0.0, TAU),
		})

	# 2) Drifting ash flakes
	for i in count:
		if _debris.size() >= MAX_DEBRIS:
			break
		var ang := randf_range(0.0, TAU)
		var spd := randf_range(0.8, 2.8)
		var vel := Vector3(
			cos(ang) * spd + 0.7,
			randf_range(0.9, 3.1),
			sin(ang) * spd
		)
		var is_ember := randf() < 0.25
		var col := ember_tint if is_ember else Color(0.16, 0.16, 0.18, 0.88)
		_debris.append({
			"pos": pos + Vector3(randf_range(-0.45, 0.45), randf_range(-0.15, 0.4), randf_range(-0.45, 0.45)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.95, 1.85),
			"size": randf_range(0.08, 0.17),
			"color": col,
			"gravity": -0.30, # catches updraft and drifts away
			"wind": 1.45,
			"drag": 1.1,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-7.0, 7.0),
			"turbulence": 1.4,
			"phase": randf_range(0.0, TAU),
		})

	# 3) Billowing smoke puffs
	var puff_n := clampi(count / 3, 4, 7)
	for i in puff_n:
		if _smoke.size() >= MAX_SMOKE:
			break
		var vel := Vector3(
			randf_range(-0.4, 1.5),
			randf_range(0.8, 2.2),
			randf_range(-0.9, 0.9)
		)
		var col := Color(0.18, 0.17, 0.20, 0.62).lerp(Color(0.42, 0.24, 0.14, 0.55), randf() * 0.25)
		_smoke.append({
			"pos": pos + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.35), randf_range(-0.4, 0.4)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.95, 1.65),
			"size": randf_range(0.65, 1.15),
			"end_scale": randf_range(2.1, 2.9),
			"color": col,
			"gravity": -0.35,
			"wind": 1.5,
			"drag": 1.0,
			"phase": randf_range(0.0, TAU),
		})


func spawn_waterline_sparks(pos: Vector3, beam_dir_x: float, count: int = 3) -> void:
	for i in count:
		if _sparks.size() >= MAX_SPARKS:
			break
		var vx := beam_dir_x * randf_range(2.0, 6.5) + randf_range(-2.5, 2.5)
		var vy := randf_range(2.2, 6.2)
		var vz := randf_range(-1.8, 1.8)
		var col := Color(1.0, 0.92, 0.72, 1.0) if randf() < 0.7 else Color(0.75, 0.95, 1.0, 1.0)
		_sparks.append({
			"pos": pos + Vector3(randf_range(-0.4, 0.4), 0.05, randf_range(-0.25, 0.25)),
			"vel": Vector3(vx, vy, vz),
			"life": 0.0,
			"max_life": randf_range(0.22, 0.48),
			"size": randf_range(0.14, 0.26),
			"color": col,
			"gravity": 13.0,
			"wind": 0.0,
			"drag": 1.4,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.0,
			"phase": 0.0,
		})


func spawn_deflect_sparks(pos: Vector3, rebound_dir: Vector3, count: int = 2) -> void:
	var rdir := rebound_dir
	if rdir.length_squared() < 0.001:
		rdir = Vector3.UP
	else:
		rdir = rdir.normalized()

	for i in count:
		if _sparks.size() >= MAX_SPARKS:
			break
		var bounce_speed := randf_range(2.8, 6.0)
		var vel := Vector3(
			rdir.x * bounce_speed * 0.65 + randf_range(-3.6, 3.6),
			randf_range(3.0, 6.8),
			rdir.z * bounce_speed * 0.65 + randf_range(-2.8, 2.8)
		)
		var roll := randf()
		var col: Color
		if roll < 0.45:
			col = Color(0.70, 0.88, 1.0, 1.0)
		elif roll < 0.80:
			col = Color(0.88, 0.96, 1.0, 1.0)
		else:
			col = Color(0.56, 0.80, 1.0, 1.0)
		_sparks.append({
			"pos": pos + Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.25), randf_range(-0.25, 0.25)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.28, 0.52),
			"size": randf_range(0.18, 0.32),
			"color": col,
			"gravity": 11.0,
			"wind": 0.0,
			"drag": 1.4,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.0,
			"phase": 0.0,
		})


func spawn_flotsam_break(pos: Vector3, accent_color: Color) -> void:
	# Wood chunks
	for i in 12:
		if _debris.size() >= MAX_DEBRIS:
			break
		var vel := Vector3(
			randf_range(-3.2, 3.2),
			randf_range(2.0, 5.2),
			randf_range(-2.5, 2.5)
		)
		var wood_col := Color(0.42, 0.27, 0.15, 1.0).lerp(Color(0.26, 0.18, 0.10, 1.0), randf())
		_debris.append({
			"pos": pos + Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.3), randf_range(-0.3, 0.3)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.6, 1.05),
			"size": randf_range(0.12, 0.24),
			"color": wood_col,
			"gravity": 9.0,
			"wind": 0.0,
			"drag": 1.4,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-9.0, 9.0),
			"turbulence": 0.0,
			"phase": 0.0,
		})

	# Bright colored upgrade sparks
	for i in 14:
		if _sparks.size() >= MAX_SPARKS:
			break
		var vel := Vector3(
			randf_range(-4.0, 4.0),
			randf_range(2.2, 6.2),
			randf_range(-3.0, 3.0)
		)
		var col := accent_color.lerp(Color(1.0, 0.94, 0.78), randf() * 0.45)
		_sparks.append({
			"pos": pos + Vector3(0.0, 0.25, 0.0),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.35, 0.72),
			"size": randf_range(0.20, 0.36),
			"color": col,
			"gravity": 7.5,
			"wind": 0.0,
			"drag": 1.4,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.0,
			"phase": 0.0,
		})


func spawn_kraken_thrash_spray(pos: Vector3, count: int = 8) -> void:
	# Dark seawater droplets and magenta ink flecks flying off a thrashing tentacle
	for i in count:
		if _debris.size() >= MAX_DEBRIS:
			break
		var ang := randf_range(0.0, TAU)
		var out_spd := randf_range(2.4, 6.2)
		var vel := Vector3(cos(ang) * out_spd, randf_range(1.6, 5.4), sin(ang) * out_spd)
		var is_ink := randf() < 0.58
		var col := Color(0.58, 0.08, 0.36, 0.92) if is_ink else Color(0.04, 0.11, 0.17, 0.90)
		_debris.append({
			"pos": pos + Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.6), randf_range(-0.6, 0.6)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.45, 0.95),
			"size": randf_range(0.14, 0.28),
			"color": col,
			"gravity": 9.8,
			"wind": 0.0,
			"drag": 1.2,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-10.0, 10.0),
			"turbulence": 0.5,
			"phase": randf_range(0.0, TAU),
		})

	for i in maxi(4, count / 2):
		if _sparks.size() >= MAX_SPARKS:
			break
		var ang := randf_range(0.0, TAU)
		var out_spd := randf_range(2.0, 5.0)
		var vel := Vector3(cos(ang) * out_spd, randf_range(1.4, 4.6), sin(ang) * out_spd)
		var col := Color(0.95, 0.20, 0.62, 1.0) if randf() < 0.72 else Color(1.0, 0.55, 0.82, 1.0)
		_sparks.append({
			"pos": pos + Vector3(randf_range(-0.45, 0.45), randf_range(-0.2, 0.4), randf_range(-0.45, 0.45)),
			"vel": vel,
			"life": 0.0,
			"max_life": randf_range(0.38, 0.78),
			"size": randf_range(0.22, 0.40),
			"color": col,
			"gravity": 7.5,
			"wind": 0.0,
			"drag": 1.4,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.8,
			"phase": randf_range(0.0, TAU),
		})


func spawn_kraken_ink_swirl(surface_pos: Vector3, deep_pos: Vector3, intensity: float = 1.0) -> void:
	# Swirling dark water & magenta ink clouds both on the water surface (top-down) and sinking underwater (side view)
	var puff_n := clampi(int(round(14.0 * intensity)), 8, 22)
	var swirl_dir := 1.0 if randf() < 0.5 else -1.0
	for i in puff_n:
		if _smoke.size() >= MAX_SMOKE:
			break
		var underwater_puff := (i % 3 == 2)
		var center := deep_pos if underwater_puff else surface_pos
		var ang := randf_range(0.0, TAU)
		var rad := randf_range(0.65, 3.05)
		var p_pos := center + Vector3(cos(ang) * rad, randf_range(-0.28, 0.30), sin(ang) * rad)
		var is_magenta := randf() < 0.54
		var col: Color
		if is_magenta:
			col = Color(0.56, 0.06, 0.36, 0.90).lerp(Color(0.88, 0.18, 0.56, 0.86), randf())
		else:
			col = Color(0.015, 0.04, 0.075, 0.92).lerp(Color(0.05, 0.025, 0.09, 0.88), randf())
		_smoke.append({
			"pos": p_pos,
			"vel": Vector3(0.0, randf_range(-0.55, -0.15) if underwater_puff else randf_range(-0.14, 0.24), 0.0),
			"life": 0.0,
			"max_life": randf_range(1.15, 1.95),
			"size": randf_range(1.25, 2.20),
			"end_scale": randf_range(1.7, 2.6),
			"color": col,
			"gravity": 0.0,
			"wind": 0.0,
			"drag": 1.1,
			"phase": randf_range(0.0, TAU),
			"swirl_center": center,
			"swirl_omega": swirl_dir * randf_range(2.8, 4.6),
			"swirl_radial": randf_range(-0.85, -0.30),
		})

	var fleck_n := clampi(int(round(12.0 * intensity)), 6, 18)
	for i in fleck_n:
		if _sparks.size() >= MAX_SPARKS:
			break
		var underwater_fleck := (i % 2 == 1)
		var center := deep_pos if underwater_fleck else surface_pos
		var ang := randf_range(0.0, TAU)
		var rad := randf_range(0.50, 2.70)
		var p_pos := center + Vector3(cos(ang) * rad, randf_range(-0.3, 0.35), sin(ang) * rad)
		var col := Color(0.98, 0.22, 0.62, 0.96) if randf() < 0.72 else Color(0.58, 0.12, 0.46, 0.90)
		_sparks.append({
			"pos": p_pos,
			"vel": Vector3(0.0, randf_range(-0.6, -0.1) if underwater_fleck else randf_range(0.05, 0.65), 0.0),
			"life": 0.0,
			"max_life": randf_range(0.80, 1.45),
			"size": randf_range(0.24, 0.44),
			"color": col,
			"gravity": 0.0,
			"wind": 0.0,
			"drag": 1.0,
			"rot": 0.0,
			"spin": 0.0,
			"turbulence": 0.4,
			"phase": randf_range(0.0, TAU),
			"swirl_center": center,
			"swirl_omega": swirl_dir * randf_range(3.4, 5.4),
			"swirl_radial": randf_range(-0.90, -0.30),
		})


func _process(delta: float) -> void:
	_time_acc += delta
	_step_sparks(delta)
	_step_smoke(delta)
	_step_debris(delta)
	_step_flashes(delta)


func _step_sparks(delta: float) -> void:
	var i := _sparks.size() - 1
	while i >= 0:
		var p := _sparks[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["max_life"]):
			_sparks.remove_at(i)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= float(p["gravity"]) * delta
			vel.x += float(p["wind"]) * delta
			var turb: float = float(p["turbulence"])
			if turb > 0.0:
				var ph: float = float(p["phase"])
				vel.x += sin(_time_acc * 5.2 + ph) * turb * delta
				vel.z += cos(_time_acc * 4.4 + ph) * turb * delta
			vel *= (1.0 - minf(delta * float(p["drag"]), 0.5))
			p["vel"] = vel
			var next_pos: Vector3 = (p["pos"] as Vector3) + vel * delta
			if p.has("swirl_center"):
				var sc: Vector3 = p["swirl_center"]
				var rel := Vector2(next_pos.x - sc.x, next_pos.z - sc.z)
				var ang := float(p["swirl_omega"]) * delta
				rel = rel.rotated(ang)
				var r_len := rel.length()
				if r_len > 0.08:
					rel = rel.normalized() * maxf(0.08, r_len + float(p.get("swirl_radial", 0.0)) * delta)
				next_pos.x = sc.x + rel.x
				next_pos.z = sc.z + rel.y
			p["pos"] = next_pos
		i -= 1

	var count := _sparks.size()
	_spark_mm.visible_instance_count = count
	for idx in count:
		var p := _sparks[idx]
		var t := float(p["life"]) / float(p["max_life"])
		var s := float(p["size"]) * (1.0 - t * 0.60)
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * s)
		_spark_mm.set_instance_transform(idx, Transform3D(basis, p["pos"] as Vector3))
		var col: Color = p["color"]
		col.a *= (1.0 - t * t)
		_spark_mm.set_instance_color(idx, col)


func _step_smoke(delta: float) -> void:
	var i := _smoke.size() - 1
	while i >= 0:
		var p := _smoke[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["max_life"]):
			_smoke.remove_at(i)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= float(p["gravity"]) * delta
			vel.x += float(p["wind"]) * delta
			var ph: float = float(p["phase"])
			vel.x += sin(_time_acc * 3.8 + ph * 1.3) * 1.25 * delta
			vel.z += cos(_time_acc * 3.2 + ph) * 1.25 * delta
			vel *= (1.0 - minf(delta * float(p["drag"]), 0.5))
			p["vel"] = vel
			var next_pos: Vector3 = (p["pos"] as Vector3) + vel * delta
			if p.has("swirl_center"):
				var sc: Vector3 = p["swirl_center"]
				var rel := Vector2(next_pos.x - sc.x, next_pos.z - sc.z)
				var ang := float(p["swirl_omega"]) * delta
				rel = rel.rotated(ang)
				var r_len := rel.length()
				if r_len > 0.12:
					rel = rel.normalized() * maxf(0.12, r_len + float(p.get("swirl_radial", 0.0)) * delta)
				next_pos.x = sc.x + rel.x
				next_pos.z = sc.z + rel.y
			p["pos"] = next_pos
		i -= 1

	var count := _smoke.size()
	_smoke_mm.visible_instance_count = count
	for idx in count:
		var p := _smoke[idx]
		var t := float(p["life"]) / float(p["max_life"])
		var s := float(p["size"]) * lerpf(0.75, float(p["end_scale"]), pow(t, 0.7))
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * s)
		_smoke_mm.set_instance_transform(idx, Transform3D(basis, p["pos"] as Vector3))
		var col: Color = p["color"]
		if bool(p.get("fast_fade", false)):
			var env_in := clampf(t / 0.12, 0.0, 1.0)
			var env_out := pow(clampf(1.0 - t, 0.0, 1.0), 1.35)
			col.a *= env_in * env_out
		else:
			var env := sin(minf(t, 1.0) * PI)
			col.a *= env * (1.0 - t * 0.35)
		_smoke_mm.set_instance_color(idx, col)


func _step_debris(delta: float) -> void:
	var i := _debris.size() - 1
	while i >= 0:
		var p := _debris[i]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["max_life"]):
			_debris.remove_at(i)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= float(p["gravity"]) * delta
			vel.x += float(p["wind"]) * delta
			var turb: float = float(p["turbulence"])
			if turb > 0.0:
				var ph: float = float(p["phase"])
				vel.x += sin(_time_acc * 4.5 + ph) * turb * delta
				vel.z += cos(_time_acc * 3.8 + ph) * turb * delta
			vel *= (1.0 - minf(delta * float(p["drag"]), 0.5))
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector3) + vel * delta
			p["rot"] = float(p["rot"]) + float(p["spin"]) * delta
		i -= 1

	var count := _debris.size()
	_debris_mm.visible_instance_count = count
	for idx in count:
		var p := _debris[idx]
		var t := float(p["life"]) / float(p["max_life"])
		var s := float(p["size"]) * (1.0 - t * 0.55)
		var r := float(p["rot"])
		var basis := Basis.from_euler(Vector3(r, r * 0.6, r * 0.4)).scaled(Vector3(s * 1.35, s * 0.45, s))
		_debris_mm.set_instance_transform(idx, Transform3D(basis, p["pos"] as Vector3))
		var col: Color = p["color"]
		col.a *= (1.0 - t)
		_debris_mm.set_instance_color(idx, col)


func _step_flashes(delta: float) -> void:
	var i := _flashes.size() - 1
	while i >= 0:
		var f := _flashes[i]
		f["life"] = float(f["life"]) + delta
		if float(f["life"]) >= float(f["max_life"]):
			_flashes.remove_at(i)
		i -= 1

	if _flash_mm:
		var count := _flashes.size()
		_flash_mm.visible_instance_count = count
		for idx in count:
			var f := _flashes[idx]
			var t := clampf(float(f["life"]) / maxf(0.001, float(f["max_life"])), 0.0, 1.0)
			var expand_t := 1.0 - pow(1.0 - t, 3.0)
			var s := lerpf(float(f["start_size"]), float(f["end_size"]), expand_t)
			var basis := Basis.IDENTITY.scaled(Vector3.ONE * s)
			_flash_mm.set_instance_transform(idx, Transform3D(basis, f["pos"] as Vector3))
			var col: Color = f["color"]
			var fade_in := clampf(t / 0.14, 0.25, 1.0)
			var fade_out := pow(1.0 - t, 1.85)
			col.a *= fade_in * fade_out
			_flash_mm.set_instance_color(idx, col)

	for fl_info in _flash_lights:
		var fl: OmniLight3D = fl_info["light"]
		if not fl.visible:
			continue
		fl_info["life"] = float(fl_info["life"]) + delta
		var max_l := maxf(0.001, float(fl_info["max_life"]))
		var t := float(fl_info["life"]) / max_l
		if t >= 1.0:
			fl.visible = false
			fl.light_energy = 0.0
		else:
			fl.light_energy = float(fl_info["peak_energy"]) * pow(1.0 - t, 2.0)
