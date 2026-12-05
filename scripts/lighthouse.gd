extends Node3D
class_name Lighthouse

const ISLAND_RADIUS := 4.6
const LAMP_Y := 6.6
const PANE_COUNT := 5

const ROCK_CLUSTER_COUNT := 28
const SMOKE_PUFF_COUNT := 16
const SURF_ZONE_COUNT := 16
const FOAM_BURST_MAX := 112
const GRASS_TUFT_COUNT := 76

var _underwater_rock: MeshInstance3D
var _underwater_mat: ShaderMaterial
var _lamp_core: MeshInstance3D
var _lamp_core_mat: StandardMaterial3D
var _lamp_light: OmniLight3D
var _lamp_halo_outer: MeshInstance3D
var _lamp_halo_outer_mat: StandardMaterial3D
var _lamp_halo_inner: MeshInstance3D
var _lamp_halo_inner_mat: StandardMaterial3D
var _pane_meshes: Array[MeshInstance3D] = []
var _pane_mats: Array[StandardMaterial3D] = []
var _pane_intact: Array[bool] = [true, true, true, true, true]
var _crack_meshes: Array[MeshInstance3D] = []
var _window_mats: Array[StandardMaterial3D] = []

var _env_time: float = 0.0
var _side_t: float = 0.0
var _dawn_t: float = 0.0
var _kraken_calm: float = 0.0
var _is_extinguished: bool = false
var _boulder_obstacles: Array[Dictionary] = []
var _piling_obstacles: Array[Vector2] = []

# Roof flag
var _flag_mesh: ArrayMesh
var _flag_inst: MeshInstance3D
var _flag_cols: int = 7

# Windswept shrubs & grass tufts
var _shrub_pivots: Array[Dictionary] = []
var _grass_mm: MultiMesh
var _grass_mmi: MultiMeshInstance3D
var _grass_data: Array[Dictionary] = []

# Cottage lights & smoke
var _cottage_light: OmniLight3D
var _smoke_mm: MultiMesh
var _smoke_mmi: MultiMeshInstance3D
var _smoke_puffs: Array[Dictionary] = []
var _chimney_top_world: Vector3 = Vector3.ZERO

# Jetty hanging lantern
var _jetty_lantern_pivot: Node3D
var _jetty_lantern_light: OmniLight3D
var _jetty_lantern_mat: StandardMaterial3D
var _jetty_lantern_halo_mat: StandardMaterial3D

# Breaking wave foam around shoreline rocks
var _surf_mm: MultiMesh
var _surf_mmi: MultiMeshInstance3D
var _surf_zones: Array[Dictionary] = []
var _foam_mm: MultiMesh
var _foam_mmi: MultiMeshInstance3D
var _foam_particles: Array[Dictionary] = []

# Underwater rock bioluminescent clusters (side-view only)
var _cluster_blobs_mm: MultiMesh
var _cluster_blobs_mmi: MultiMeshInstance3D
var _cluster_blobs: Array[Dictionary] = []
var _cluster_halos_mm: MultiMesh
var _cluster_halos_mmi: MultiMeshInstance3D
var _cluster_halos: Array[Dictionary] = []

static var _soft_halo_tex: GradientTexture2D = null
static var _foam_puff_tex: GradientTexture2D = null


static func _get_soft_halo_tex() -> GradientTexture2D:
	if _soft_halo_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.28, Color(1.0, 1.0, 1.0, 0.62))
		grad.add_point(0.58, Color(1.0, 1.0, 1.0, 0.22))
		grad.add_point(0.84, Color(1.0, 1.0, 1.0, 0.05))
		_soft_halo_tex = GradientTexture2D.new()
		_soft_halo_tex.gradient = grad
		_soft_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_halo_tex.fill_from = Vector2(0.5, 0.5)
		_soft_halo_tex.fill_to = Vector2(0.5, 0.0)
		_soft_halo_tex.width = 64
		_soft_halo_tex.height = 64
	return _soft_halo_tex


static func _get_foam_puff_tex() -> GradientTexture2D:
	if _foam_puff_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.38, Color(1.0, 1.0, 1.0, 0.68))
		grad.add_point(0.75, Color(1.0, 1.0, 1.0, 0.18))
		_foam_puff_tex = GradientTexture2D.new()
		_foam_puff_tex.gradient = grad
		_foam_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_foam_puff_tex.fill_from = Vector2(0.5, 0.5)
		_foam_puff_tex.fill_to = Vector2(0.5, 0.0)
		_foam_puff_tex.width = 48
		_foam_puff_tex.height = 48
	return _foam_puff_tex


func _ready() -> void:
	_build_island()
	_build_shrubs_and_grass()
	_build_shore_wave_foam()
	_build_underwater_rock()
	_build_rock_clusters()
	_build_tower()
	_build_roof_flag()
	_build_cottage()
	_build_steps_and_jetty()
	set_side_transition(0.0)


func _process(delta: float) -> void:
	_env_time += delta
	_update_roof_flag()
	_update_foliage_wind()
	_update_chimney_smoke(delta)
	_update_jetty_lantern()
	_update_shore_wave_foam(delta)
	if _side_t > 0.01:
		_update_rock_clusters()


func get_lamp_world_pos() -> Vector3:
	return global_position + Vector3(0.0, LAMP_Y, 0.0)


func get_waterline_obstacles() -> Dictionary:
	return {
		"boulders": _boulder_obstacles,
		"pilings": _piling_obstacles,
	}


func get_rock_radius_at(y: float) -> float:
	if y >= 0.0:
		return ISLAND_RADIUS
	var depth := clampf(-y / 28.0, 0.0, 1.0)
	return lerpf(4.3, 8.2, depth)


func set_side_transition(side_t: float) -> void:
	_side_t = clampf(side_t, 0.0, 1.0)
	if _underwater_rock and _underwater_mat:
		_underwater_rock.visible = _side_t > 0.01
		_underwater_mat.set_shader_parameter("side_t", _side_t)
	var clusters_vis := _side_t > 0.01
	if _cluster_blobs_mmi:
		_cluster_blobs_mmi.visible = clusters_vis
	if _cluster_halos_mmi:
		_cluster_halos_mmi.visible = clusters_vis
	if clusters_vis:
		_update_rock_clusters()


func set_kraken_calm(calm_t: float) -> void:
	_kraken_calm = clampf(calm_t, 0.0, 1.0)


func set_threat_dim(dim_01: float) -> void:
	if _underwater_mat:
		_underwater_mat.set_shader_parameter("threat_dim", clampf(dim_01, 0.0, 1.0))


func set_dawn_t(dawn_t: float) -> void:
	_dawn_t = clampf(dawn_t, 0.0, 1.0)
	if _underwater_mat:
		_underwater_mat.set_shader_parameter("dawn_t", _dawn_t)
	if not _is_extinguished:
		var pane_dim := lerpf(1.0, 0.14, _dawn_t)
		for i in mini(_pane_mats.size(), _pane_intact.size()):
			if _pane_intact[i]:
				_pane_mats[i].emission_energy_multiplier = 1.85 * pane_dim
		var win_dim := lerpf(1.0, 0.18, _dawn_t)
		for wm in _window_mats:
			wm.emission_energy_multiplier = 1.55 * win_dim
		if _cottage_light:
			_cottage_light.light_energy = 1.15 * win_dim


func set_lamp_flare(flare: float, is_out: bool, danger_close: float = 0.0) -> void:
	if is_out:
		_lamp_core_mat.emission_energy_multiplier = 0.0
		_lamp_core_mat.albedo_color = Color(0.08, 0.08, 0.09)
		_lamp_light.light_energy = 0.0
		if _lamp_halo_outer:
			_lamp_halo_outer.visible = false
		if _lamp_halo_inner:
			_lamp_halo_inner.visible = false
		return

	var danger_flicker := 1.0
	if danger_close > 0.005:
		var flick_wave := sin(_env_time * 29.0) * 0.50 + sin(_env_time * 47.0 + 1.1) * 0.35 + sin(_env_time * 13.0 + 2.4) * 0.15
		var dip := clampf(0.5 - flick_wave * 0.5, 0.0, 1.0)
		danger_flicker = 1.0 - clampf(danger_close, 0.0, 1.0) * (0.10 + 0.22 * dip)

	var dawn_dim := lerpf(1.0, 0.12, _dawn_t)
	var base_e := (2.8 + flare * 4.4) * danger_flicker * dawn_dim
	_lamp_core_mat.albedo_color = Color(1.0, 0.94, 0.74).lerp(Color(0.95, 0.82, 0.58), _dawn_t * 0.5)
	_lamp_core_mat.emission_energy_multiplier = base_e
	_lamp_light.light_energy = (1.85 + flare * 3.6) * danger_flicker * lerpf(1.0, 0.14, _dawn_t)

	var pulse := (0.94 + 0.06 * sin(_env_time * 3.8)) * lerpf(1.0, danger_flicker, 0.45)
	var halo_scale_dim := lerpf(1.0, 0.46, _dawn_t)
	var halo_alpha_dim := lerpf(1.0, 0.10, _dawn_t)
	if _lamp_halo_outer and _lamp_halo_outer_mat:
		_lamp_halo_outer.visible = halo_alpha_dim > 0.02
		var s_out := (10.6 + flare * 3.0) * pulse * halo_scale_dim
		_lamp_halo_outer.scale = Vector3.ONE * s_out
		_lamp_halo_outer_mat.albedo_color = Color(1.0, 0.78, 0.38, (0.34 + flare * 0.24) * danger_flicker * halo_alpha_dim)
	if _lamp_halo_inner and _lamp_halo_inner_mat:
		_lamp_halo_inner.visible = halo_alpha_dim > 0.02
		var s_in := (4.8 + flare * 2.0) * pulse * halo_scale_dim
		_lamp_halo_inner.scale = Vector3.ONE * s_in
		_lamp_halo_inner_mat.albedo_color = Color(1.0, 0.92, 0.64, (0.44 + flare * 0.42) * danger_flicker * halo_alpha_dim)


func set_pane_state(pane_idx: int, intact: bool) -> void:
	if pane_idx < 0 or pane_idx >= PANE_COUNT:
		return
	if pane_idx < _pane_intact.size():
		_pane_intact[pane_idx] = intact
	var mat := _pane_mats[pane_idx]
	var crack := _crack_meshes[pane_idx]
	if intact:
		mat.albedo_color = Color(1.0, 0.88, 0.56, 0.84)
		mat.emission = Color(1.0, 0.80, 0.38)
		mat.emission_energy_multiplier = 1.85 * lerpf(1.0, 0.14, _dawn_t)
		crack.visible = false
	else:
		mat.albedo_color = Color(0.04, 0.05, 0.06, 0.96)
		mat.emission = Color(0.0, 0.0, 0.0)
		mat.emission_energy_multiplier = 0.0
		crack.visible = true


func reset_panes() -> void:
	_is_extinguished = false
	for i in PANE_COUNT:
		set_pane_state(i, true)
	for wm in _window_mats:
		wm.emission_energy_multiplier = 1.55
	if _cottage_light:
		_cottage_light.light_energy = 1.15
	set_lamp_flare(0.0, false)


func extinguish_tower() -> void:
	_is_extinguished = true
	for wm in _window_mats:
		wm.emission_energy_multiplier = 0.05
	set_lamp_flare(0.0, true)


func _island_height_and_color(r_frac: float, ang: float) -> Dictionary:
	# Smooth plateau inside, craggy rock cliffs around the perimeter
	var ridge := sin(ang * 5.0 + 0.6) * 0.5 + cos(ang * 8.0 - 1.1) * 0.5
	var crag := sin(ang * 13.0 + r_frac * 6.0) * 0.35 + cos(ang * 7.0 - r_frac * 4.5) * 0.35
	var rock_wob := 1.0 + 0.09 * sin(ang * 3.0 + 4.5) + 0.05 * cos(ang * 5.0 - 3.15)

	var rad := lerpf(0.0, 4.38, pow(r_frac, 0.92)) * rock_wob
	if r_frac > 0.35 and r_frac < 0.92:
		rad += crag * 0.16 * sin(r_frac * PI)

	var h := 1.48
	if r_frac <= 0.42:
		h = lerpf(1.48, 1.32, r_frac / 0.42) + 0.05 * ridge * r_frac
	elif r_frac <= 0.72:
		var t := (r_frac - 0.42) / 0.30
		h = lerpf(1.32, 0.84, pow(t, 1.15)) + 0.11 * crag * t
	else:
		var t := (r_frac - 0.72) / 0.28
		# Stepped craggy coastal cliff down into the surf
		h = lerpf(0.84, -0.34, pow(t, 1.25)) + 0.14 * ridge * (1.0 - t * 0.4)

	# Determine surface color: moss/grass on top plateau, craggy slate rock on cliffs, dark wet basalt at surf
	var wet_rock := Color(0.09, 0.11, 0.14)
	var cliff_rock := Color(0.24, 0.26, 0.29)
	var warm_rock := Color(0.31, 0.31, 0.30)
	var deep_moss := Color(0.14, 0.28, 0.13)
	var grass_green := Color(0.24, 0.39, 0.16)

	var turf_noise := 0.5 + 0.5 * sin(ang * 4.0 + r_frac * 7.0) * cos(ang * 3.0 - 0.8)
	var turf_col := deep_moss.lerp(grass_green, turf_noise * 0.75)

	var col: Color
	if r_frac < 0.56:
		# Upper grassy & mossy crown with occasional rocky shelf
		var rock_patch := clampf((crag - 0.15) * 1.4, 0.0, 0.45)
		col = turf_col.lerp(warm_rock, rock_patch)
	elif r_frac < 0.78:
		# Transition from moss-draped ledges to craggy rock face
		var t := (r_frac - 0.56) / 0.22
		var cliff := cliff_rock.lerp(warm_rock, clampf(0.5 + crag, 0.0, 1.0))
		var moss_spill := clampf(1.0 - t + ridge * 0.25, 0.0, 1.0)
		col = cliff.lerp(turf_col, moss_spill * 0.75)
	else:
		# Wet coastal sea cliffs
		var t := (r_frac - 0.78) / 0.22
		var cliff := cliff_rock.lerp(warm_rock, clampf(0.4 + ridge * 0.5, 0.0, 1.0))
		col = cliff.lerp(wet_rock, clampf(pow(t, 0.85), 0.0, 1.0))

	return {
		"pos": Vector3(cos(ang) * rad, h, sin(ang) * rad),
		"color": col,
	}


func _add_colored_tri(st: SurfaceTool, p0: Vector3, c0: Color, p1: Vector3, c1: Color, p2: Vector3, c2: Color) -> void:
	st.set_color(c0)
	st.add_vertex(p0)
	st.set_color(c1)
	st.add_vertex(p1)
	st.set_color(c2)
	st.add_vertex(p2)


func _build_island() -> void:
	# Craggy coastal rock island covered in moss and grass
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var segs := 32

	var ring_verts: Array[Array] = []
	var ring_cols: Array[Array] = []
	for r in rings:
		var r_frac := float(r) / float(rings - 1)
		var row_v: Array[Vector3] = []
		var row_c: Array[Color] = []
		for s in segs:
			var ang := float(s) / float(segs) * TAU
			var pt := _island_height_and_color(r_frac, ang)
			row_v.append(pt["pos"] as Vector3)
			row_c.append(pt["color"] as Color)
		ring_verts.append(row_v)
		ring_cols.append(row_c)

	for r in rings - 1:
		for s in segs:
			var sn := (s + 1) % segs
			var a: Vector3 = ring_verts[r][s]
			var b: Vector3 = ring_verts[r][sn]
			var c: Vector3 = ring_verts[r + 1][sn]
			var d: Vector3 = ring_verts[r + 1][s]
			var ca: Color = ring_cols[r][s]
			var cb: Color = ring_cols[r][sn]
			var cc: Color = ring_cols[r + 1][sn]
			var cd: Color = ring_cols[r + 1][s]
			if r > 0:
				_add_colored_tri(st, a, ca, c, cc, b, cb)
			_add_colored_tri(st, a, ca, d, cd, c, cc)

	st.generate_normals()
	var island_mi := MeshInstance3D.new()
	island_mi.mesh = st.commit()
	var island_mat := StandardMaterial3D.new()
	island_mat.vertex_color_use_as_albedo = true
	island_mat.roughness = 0.90
	island_mi.material_override = island_mat
	add_child(island_mi)

	# Craggy boulders around the waterline + upper rock outcrops
	var rock_mat := StandardMaterial3D.new()
	rock_mat.vertex_color_use_as_albedo = true
	rock_mat.roughness = 0.86

	var boulder_angles := [0.14, 0.38, 1.02, 1.38, 1.82, 2.24, 2.72, 3.12, 3.58, 4.06, 4.52, 5.04, 5.46, 5.90]
	for i in boulder_angles.size():
		var ang: float = boulder_angles[i]
		var dist := 3.92 + 0.42 * sin(float(i) * 2.3)
		var has_moss := (i % 2 == 0)
		var b_mesh := _make_craggy_boulder(i, has_moss)
		var bmi := MeshInstance3D.new()
		bmi.mesh = b_mesh
		bmi.material_override = rock_mat
		var sx := 0.62 + 0.36 * absf(sin(float(i) * 1.7))
		var sy := 0.48 + 0.30 * absf(cos(float(i) * 2.1))
		var sz := 0.58 + 0.32 * absf(sin(float(i) * 3.1))
		bmi.scale = Vector3(sx, sy, sz)
		var b_x := cos(ang) * dist
		var b_z := sin(ang) * dist
		bmi.position = Vector3(b_x, 0.22 + 0.14 * sin(float(i)), b_z)
		bmi.rotation = Vector3(sin(float(i)) * 0.22, ang + float(i) * 0.7, cos(float(i)) * 0.18)
		add_child(bmi)
		_boulder_obstacles.append({"pos": Vector2(b_x, b_z), "radius": maxf(sx, sz) * 0.85})

	# Additional craggy rock outcrops jutting out of the grassy slopes
	var outcrop_specs := [
		{"pos": Vector3(2.45, 0.78, -1.65), "scale": Vector3(0.85, 0.65, 0.72), "rot": Vector3(0.15, 0.9, -0.1)},
		{"pos": Vector3(-1.45, 0.76, 2.45), "scale": Vector3(0.92, 0.58, 0.78), "rot": Vector3(-0.12, 2.1, 0.15)},
		{"pos": Vector3(-3.05, 0.58, 1.35), "scale": Vector3(0.82, 0.62, 0.68), "rot": Vector3(0.18, -0.6, 0.12)},
		{"pos": Vector3(1.45, 0.82, -2.55), "scale": Vector3(0.75, 0.54, 0.68), "rot": Vector3(-0.1, 1.4, -0.15)},
	]
	for idx in outcrop_specs.size():
		var sp: Dictionary = outcrop_specs[idx]
		var omi := MeshInstance3D.new()
		omi.mesh = _make_craggy_boulder(30 + idx, true)
		omi.material_override = rock_mat
		omi.position = sp["pos"] as Vector3
		omi.scale = sp["scale"] as Vector3
		omi.rotation = sp["rot"] as Vector3
		add_child(omi)


func _make_craggy_boulder(seed_idx: int, moss_cap: bool = false) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 8
	sphere.rings = 5
	sphere.radius = 1.0
	sphere.height = 1.65
	var mdt := MeshDataTool.new()
	var arr := ArrayMesh.new()
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere.get_mesh_arrays())
	mdt.create_from_surface(arr, 0)

	var wet_col := Color(0.08, 0.10, 0.13)
	var dry_col := Color(0.24, 0.26, 0.29)
	var moss_col := Color(0.15, 0.28, 0.14)

	for v in mdt.get_vertex_count():
		var p := mdt.get_vertex(v)
		var n := 1.0 + 0.28 * sin(p.x * 3.4 + seed_idx) * cos(p.z * 2.9 - seed_idx) + 0.18 * sin(p.y * 4.5 + seed_idx * 2)
		var displaced := p * n
		mdt.set_vertex(v, displaced)

		var h_t := clampf((p.y + 0.6) / 1.3, 0.0, 1.0)
		var c := wet_col.lerp(dry_col, h_t)
		if moss_cap and p.y > 0.22:
			var m_t := clampf((p.y - 0.22) / 0.45, 0.0, 1.0) * (0.5 + 0.5 * sin(p.x * 4.0 + seed_idx))
			c = c.lerp(moss_col, m_t * 0.85)
		mdt.set_vertex_color(v, c)

	arr.clear_surfaces()
	mdt.commit_to_surface(arr)
	var st := SurfaceTool.new()
	st.create_from(arr, 0)
	st.generate_normals()
	return st.commit()


func _build_shrubs_and_grass() -> void:
	# 1) Windswept coastal shrubs leaning downwind (+X, +0.2 Z)
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.16, 0.12, 0.09)
	stem_mat.roughness = 0.92

	var leaf_mats: Array[StandardMaterial3D] = []
	for col in [Color(0.13, 0.27, 0.13), Color(0.18, 0.33, 0.15), Color(0.23, 0.36, 0.16)]:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = col
		lm.roughness = 0.88
		leaf_mats.append(lm)

	var shrub_spots := [
		{"pos": Vector3(-3.35, 0.72, -0.32), "scale": 1.24, "seed": 1},
		{"pos": Vector3(-1.35, 0.96, -2.28), "scale": 1.12, "seed": 2},
		{"pos": Vector3(1.85, 0.98, -1.95), "scale": 1.28, "seed": 3},
		{"pos": Vector3(2.85, 0.70, 0.35), "scale": 1.08, "seed": 4},
		{"pos": Vector3(-0.95, 0.92, 2.38), "scale": 1.18, "seed": 5},
		{"pos": Vector3(-2.85, 0.74, 1.85), "scale": 1.04, "seed": 6},
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 42421
	for s_info in shrub_spots:
		var pivot := Node3D.new()
		pivot.position = s_info["pos"] as Vector3
		var sc: float = float(s_info["scale"])
		pivot.scale = Vector3.ONE * sc
		add_child(pivot)

		# Gnarled leaning stem
		var stem := _make_cyl(0.055, 0.025, 0.44, 5, stem_mat, Vector3(0.08, 0.18, 0.02))
		stem.rotation.z = -0.34
		pivot.add_child(stem)

		# 5 windswept foliage puffs
		for k in 5:
			var puff := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = rng.randf_range(0.18, 0.27)
			sp.height = sp.radius * 1.35
			sp.radial_segments = 6
			sp.rings = 4
			puff.mesh = sp
			puff.material_override = leaf_mats[k % leaf_mats.size()]
			var ox := 0.12 + float(k) * 0.055 + rng.randf_range(-0.08, 0.08)
			var oy := 0.24 + rng.randf_range(0.02, 0.18)
			var oz := rng.randf_range(-0.14, 0.16)
			puff.position = Vector3(ox, oy, oz)
			puff.scale = Vector3(1.32, 0.78, 0.95)
			puff.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), -0.25)
			pivot.add_child(puff)

		_shrub_pivots.append({
			"node": pivot,
			"phase": rng.randf_range(0.0, TAU),
			"freq": rng.randf_range(2.2, 3.2),
		})

	# 2) Grass tuft clusters across the mossy/grassy upper slopes
	var tuft_st := SurfaceTool.new()
	tuft_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 3:
		var rot := float(b) / 3.0 * PI + 0.25
		var dx := cos(rot) * 0.11
		var dz := sin(rot) * 0.11
		var lean_x := 0.08
		tuft_st.add_vertex(Vector3(-dx, 0.0, -dz))
		tuft_st.add_vertex(Vector3(dx, 0.0, dz))
		tuft_st.add_vertex(Vector3(lean_x, 0.26, 0.02))
	tuft_st.generate_normals()

	_grass_mm = MultiMesh.new()
	_grass_mm.transform_format = MultiMesh.TRANSFORM_3D
	_grass_mm.use_colors = true
	_grass_mm.instance_count = GRASS_TUFT_COUNT
	_grass_mm.visible_instance_count = GRASS_TUFT_COUNT
	_grass_mm.mesh = tuft_st.commit()

	var gmat := StandardMaterial3D.new()
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gmat.vertex_color_use_as_albedo = true
	gmat.roughness = 0.88
	_grass_mm.mesh.surface_set_material(0, gmat)

	_grass_mmi = MultiMeshInstance3D.new()
	_grass_mmi.multimesh = _grass_mm
	_grass_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grass_mmi)

	var placed := 0
	var attempts := 0
	while placed < GRASS_TUFT_COUNT and attempts < 400:
		attempts += 1
		var r_frac := rng.randf_range(0.36, 0.72)
		var ang := rng.randf_range(0.0, TAU)
		var pt := _island_height_and_color(r_frac, ang)
		var pos: Vector3 = pt["pos"]
		# Keep clear of cottage & stone steps
		if Vector2(pos.x + 2.36, pos.z + 0.98).length() < 1.35:
			continue
		if absf(ang - 0.68) < 0.34:
			continue
		var yaw := rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(0.75, 1.35)
		var col := Color(0.18, 0.33, 0.14).lerp(Color(0.28, 0.42, 0.17), rng.randf())
		_grass_data.append({
			"pos": pos - Vector3(0.0, 0.03, 0.0),
			"yaw": yaw,
			"scale": sc,
			"phase": rng.randf_range(0.0, TAU),
		})
		_grass_mm.set_instance_color(placed, col)
		placed += 1

	_grass_mm.visible_instance_count = placed
	_update_foliage_wind()


func _update_foliage_wind() -> void:
	var calm := maxf(_dawn_t, _kraken_calm * 0.65)
	var wind_calm := lerpf(1.0, 0.25, calm)
	for sd in _shrub_pivots:
		var node: Node3D = sd["node"]
		var sway := sin(_env_time * float(sd["freq"]) + float(sd["phase"])) * 0.06 * wind_calm
		node.rotation.z = -0.08 * wind_calm + sway
		node.rotation.x = cos(_env_time * 1.9 + float(sd["phase"])) * 0.03 * wind_calm

	for i in _grass_data.size():
		var gd := _grass_data[i]
		var bend := (0.12 + 0.10 * sin(_env_time * 3.4 + float(gd["phase"]))) * wind_calm
		var b := Basis.from_euler(Vector3(0.0, float(gd["yaw"]), -bend)).scaled(Vector3.ONE * float(gd["scale"]))
		_grass_mm.set_instance_transform(i, Transform3D(b, gd["pos"] as Vector3))


func _build_shore_wave_foam() -> void:
	var foam_tex := _get_foam_puff_tex()

	# 1) Surf-wash foam sheets breaking against the shoreline rocks
	_surf_mm = MultiMesh.new()
	_surf_mm.transform_format = MultiMesh.TRANSFORM_3D
	_surf_mm.use_colors = true
	_surf_mm.instance_count = SURF_ZONE_COUNT
	_surf_mm.visible_instance_count = SURF_ZONE_COUNT

	var splane := PlaneMesh.new()
	splane.size = Vector2(2.1, 1.45)
	_surf_mm.mesh = splane

	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.albedo_texture = foam_tex
	smat.vertex_color_use_as_albedo = true
	smat.render_priority = 2
	_surf_mm.mesh.surface_set_material(0, smat)

	_surf_mmi = MultiMeshInstance3D.new()
	_surf_mmi.multimesh = _surf_mm
	_surf_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surf_mmi.custom_aabb = AABB(Vector3(-8.0, -1.0, -8.0), Vector3(16.0, 4.0, 16.0))
	add_child(_surf_mmi)

	# 2) Foam burst droplets splashing up when waves strike rocks
	_foam_mm = MultiMesh.new()
	_foam_mm.transform_format = MultiMesh.TRANSFORM_3D
	_foam_mm.use_colors = true
	_foam_mm.instance_count = FOAM_BURST_MAX
	_foam_mm.visible_instance_count = 0

	var fquad := QuadMesh.new()
	fquad.size = Vector2(1.0, 1.0)
	_foam_mm.mesh = fquad

	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.billboard_keep_scale = true
	fmat.albedo_texture = foam_tex
	fmat.vertex_color_use_as_albedo = true
	fmat.render_priority = 3
	_foam_mm.mesh.surface_set_material(0, fmat)

	_foam_mmi = MultiMeshInstance3D.new()
	_foam_mmi.multimesh = _foam_mm
	_foam_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_foam_mmi.custom_aabb = AABB(Vector3(-9.0, -1.0, -9.0), Vector3(18.0, 5.0, 18.0))
	add_child(_foam_mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 77312
	for i in SURF_ZONE_COUNT:
		var ang := (float(i) / float(SURF_ZONE_COUNT)) * TAU + rng.randf_range(-0.08, 0.08)
		var dist := 4.35 + rng.randf_range(-0.18, 0.24)
		_surf_zones.append({
			"ang": ang,
			"dist": dist,
			"cycle": rng.randf(),
			"speed": rng.randf_range(0.32, 0.48),
			"burst_fired": false,
			"scale": rng.randf_range(0.90, 1.35),
		})


func _update_shore_wave_foam(delta: float) -> void:
	if not _surf_mm or not _foam_mm:
		return

	var calm := maxf(_dawn_t, _kraken_calm * 0.72)
	var surf_calm := lerpf(1.0, 0.42, calm)
	var side_dim := (1.0 - _side_t * 0.45) * lerpf(1.0, 0.55, calm)
	for i in _surf_zones.size():
		var z := _surf_zones[i]
		var prev_c := float(z["cycle"])
		var c := prev_c + delta * float(z["speed"]) * surf_calm
		if c >= 1.0:
			c = fmod(c, 1.0)
			z["burst_fired"] = false
		z["cycle"] = c

		var ang := float(z["ang"])
		var radial := Vector3(cos(ang), 0.0, sin(ang))
		# Surge inward toward rock on impact (0..0.35), then recede slowly
		var surge := sin(clampf(c / 0.55, 0.0, 1.0) * PI) * surf_calm
		var d := float(z["dist"]) + lerpf(0.48, -0.32, surge)
		var pos := radial * d + Vector3(0.0, 0.17 + surge * 0.16, 0.0)

		var sz := float(z["scale"]) * (0.85 + 0.62 * surge)
		var basis := Basis.from_euler(Vector3(0.22 * surge, -ang + PI * 0.5, 0.0)).scaled(Vector3(sz * 1.22, 1.0, sz * (0.95 + 0.50 * surge)))
		_surf_mm.set_instance_transform(i, Transform3D(basis, pos))

		var alpha := sin(clampf(c, 0.0, 1.0) * PI) * (0.42 + 0.55 * surge) * side_dim
		_surf_mm.set_instance_color(i, Color(0.88, 0.95, 0.99, clampf(alpha, 0.0, 0.92)))

		# Trigger splash droplets right as wave breaks against the rock (suppressed once sea calms)
		if not bool(z["burst_fired"]) and c >= 0.22:
			z["burst_fired"] = true
			if calm < 0.75:
				var impact_pos := radial * (float(z["dist"]) - 0.12) + Vector3(0.0, 0.20, 0.0)
				var drop_n := int(round(float(randi_range(5, 7)) * (1.0 - calm)))
				for d_idx in drop_n:
					if _foam_particles.size() >= FOAM_BURST_MAX:
						break
					var out_ang := ang + randf_range(-0.55, 0.55)
					var out_dir := Vector3(cos(out_ang), 0.0, sin(out_ang))
					var vel := out_dir * randf_range(-1.0, 1.45) + Vector3(0.0, randf_range(1.7, 3.8) * surf_calm, 0.0)
					_foam_particles.append({
						"pos": impact_pos + Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.18), randf_range(-0.35, 0.35)),
						"vel": vel,
						"life": 0.0,
						"max_life": randf_range(0.42, 0.74),
						"size": randf_range(0.45, 0.82),
					})

	var pi := _foam_particles.size() - 1
	while pi >= 0:
		var p := _foam_particles[pi]
		p["life"] = float(p["life"]) + delta
		if float(p["life"]) >= float(p["max_life"]):
			_foam_particles.remove_at(pi)
		else:
			var vel: Vector3 = p["vel"]
			vel.y -= 9.2 * delta
			vel *= (1.0 - minf(delta * 1.5, 0.4))
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector3) + vel * delta
		pi -= 1

	var p_count := _foam_particles.size()
	_foam_mm.visible_instance_count = p_count
	for idx in p_count:
		var p := _foam_particles[idx]
		var t := float(p["life"]) / float(p["max_life"])
		var s := float(p["size"]) * lerpf(0.65, 1.45, t)
		_foam_mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), p["pos"] as Vector3))
		var a := sin(t * PI) * 0.78 * (1.0 - t * 0.3)
		_foam_mm.set_instance_color(idx, Color(0.88, 0.96, 1.0, clampf(a, 0.0, 0.85)))


func _build_underwater_rock() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var levels := 9
	var segs := 16
	var ring_verts: Array[Array] = []

	for l in levels:
		var t := float(l) / float(levels - 1)
		var y := lerpf(-0.15, -28.5, t)
		var base_r := lerpf(4.25, 8.6, pow(t, 0.9))
		var row: Array[Vector3] = []
		for s in segs:
			var ang := float(s) / float(segs) * TAU
			var crag := 1.0 + 0.16 * sin(ang * 3.0 + t * 5.0) + 0.11 * cos(ang * 5.0 - t * 7.0)
			var r := base_r * crag
			row.append(Vector3(cos(ang) * r, y, sin(ang) * r))
		ring_verts.append(row)

	for l in levels - 1:
		for s in segs:
			var sn := (s + 1) % segs
			var a: Vector3 = ring_verts[l][s]
			var b: Vector3 = ring_verts[l][sn]
			var c: Vector3 = ring_verts[l + 1][sn]
			var d: Vector3 = ring_verts[l + 1][s]
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(c)

	st.generate_normals()
	_underwater_rock = MeshInstance3D.new()
	_underwater_rock.mesh = st.commit()

	_underwater_mat = ShaderMaterial.new()
	_underwater_mat.shader = load("res://shaders/underwater_rock.gdshader")
	_underwater_mat.set_shader_parameter("side_t", 0.0)
	_underwater_mat.render_priority = -2
	_underwater_rock.material_override = _underwater_mat
	_underwater_rock.visible = false
	add_child(_underwater_rock)


func _build_tower() -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.62, 0.60, 0.54)
	stone_mat.roughness = 0.86

	var band_mat := StandardMaterial3D.new()
	band_mat.albedo_color = Color(0.20, 0.21, 0.23)
	band_mat.roughness = 0.82

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.09, 0.10, 0.12)
	iron_mat.metallic = 0.55
	iron_mat.roughness = 0.48

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.12, 0.24, 0.21)
	roof_mat.metallic = 0.35
	roof_mat.roughness = 0.52

	# Stone foundation plinth
	var plinth := _make_cyl(1.42, 1.32, 0.65, 12, stone_mat, Vector3(0.0, 1.35, 0.0))
	add_child(plinth)

	# Main tapered stone shaft
	var shaft := _make_cyl(1.22, 0.92, 3.9, 12, stone_mat, Vector3(0.0, 3.6, 0.0))
	add_child(shaft)

	# Three dark stone bands along the shaft
	for band_info in [[1.15, 2.35], [1.05, 3.65], [0.95, 4.95]]:
		var b := _make_cyl(band_info[0] + 0.04, band_info[0] + 0.04, 0.20, 12, band_mat, Vector3(0.0, band_info[1], 0.0))
		add_child(b)

	# Door facing south (+Z)
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.22, 0.15, 0.10)
	door_mat.roughness = 0.84
	var door := MeshInstance3D.new()
	var door_box := BoxMesh.new()
	door_box.size = Vector3(0.55, 0.95, 0.22)
	door.mesh = door_box
	door.material_override = door_mat
	door.position = Vector3(0.0, 1.85, 1.15)
	add_child(door)

	# 3 lit windows on the visible southern side
	var win_positions := [
		Vector3(-0.38, 2.95, 1.02),
		Vector3(0.35, 3.95, 0.93),
		Vector3(-0.15, 4.65, 0.93),
	]
	for wp in win_positions:
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(1.0, 0.84, 0.46)
		wm.emission_enabled = true
		wm.emission = Color(1.0, 0.76, 0.34)
		wm.emission_energy_multiplier = 1.55
		_window_mats.append(wm)

		var win := MeshInstance3D.new()
		var wbox := BoxMesh.new()
		wbox.size = Vector3(0.24, 0.36, 0.14)
		win.mesh = wbox
		win.material_override = wm
		win.position = wp
		add_child(win)
		win.look_at_from_position(wp, Vector3(0.0, wp.y, 0.0), Vector3.UP)

	# Iron gallery deck & railing
	var gallery := _make_cyl(1.38, 1.32, 0.18, 16, iron_mat, Vector3(0.0, 5.58, 0.0))
	add_child(gallery)

	var rail_ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.24
	torus.outer_radius = 1.34
	torus.rings = 16
	torus.ring_segments = 8
	rail_ring.mesh = torus
	rail_ring.material_override = iron_mat
	rail_ring.position = Vector3(0.0, 6.02, 0.0)
	add_child(rail_ring)

	for i in 10:
		var ang := float(i) / 10.0 * TAU
		var post := _make_cyl(0.035, 0.035, 0.42, 6, iron_mat, Vector3(cos(ang) * 1.29, 5.82, sin(ang) * 1.29))
		add_child(post)

	# 5-pane lamp room (y = 5.75 to 7.45, center = LAMP_Y 6.6)
	var lamp_base := _make_cyl(0.95, 0.95, 0.22, 10, iron_mat, Vector3(0.0, 5.74, 0.0))
	add_child(lamp_base)
	var lamp_cap := _make_cyl(0.98, 0.98, 0.18, 10, iron_mat, Vector3(0.0, 7.46, 0.0))
	add_child(lamp_cap)

	var pane_r := 0.82
	var pane_w := 2.0 * pane_r * sin(PI / 5.0) * 0.94
	var pane_h := 1.48
	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_color = Color(0.02, 0.02, 0.03)
	crack_mat.roughness = 1.0

	for i in PANE_COUNT:
		var ang := (float(i) / float(PANE_COUNT)) * TAU + PI * 0.5
		var pos := Vector3(cos(ang) * pane_r, LAMP_Y, sin(ang) * pane_r)

		var m_ang := ang + PI / float(PANE_COUNT)
		var mullion := _make_cyl(0.045, 0.045, 1.66, 6, iron_mat, Vector3(cos(m_ang) * (pane_r + 0.06), LAMP_Y, sin(m_ang) * (pane_r + 0.06)))
		add_child(mullion)

		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(1.0, 0.88, 0.56, 0.84)
		pmat.emission_enabled = true
		pmat.emission = Color(1.0, 0.80, 0.38)
		pmat.emission_energy_multiplier = 1.85
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.roughness = 0.22
		pmat.render_priority = 1
		_pane_mats.append(pmat)

		var pane := MeshInstance3D.new()
		var pbox := BoxMesh.new()
		pbox.size = Vector3(pane_w, pane_h, 0.06)
		pane.mesh = pbox
		pane.material_override = pmat
		pane.position = pos
		pane.rotation.y = -ang + PI * 0.5
		add_child(pane)
		_pane_meshes.append(pane)

		var crack_root := MeshInstance3D.new()
		var cmesh := BoxMesh.new()
		cmesh.size = Vector3(pane_w * 0.88, 0.07, 0.09)
		crack_root.mesh = cmesh
		crack_root.material_override = crack_mat
		crack_root.position = Vector3(0.0, 0.05, 0.0)
		crack_root.rotation.z = 0.52 if i % 2 == 0 else -0.48
		var cross := MeshInstance3D.new()
		var cross_box := BoxMesh.new()
		cross_box.size = Vector3(pane_w * 0.52, 0.06, 0.09)
		cross.mesh = cross_box
		cross.material_override = crack_mat
		cross.position = Vector3(0.06, -0.14, 0.0)
		cross.rotation.z = -1.15 if i % 2 == 0 else 1.10
		crack_root.add_child(cross)
		crack_root.visible = false
		pane.add_child(crack_root)
		_crack_meshes.append(crack_root)

	# Bright warm lamp core inside lamp room
	_lamp_core_mat = StandardMaterial3D.new()
	_lamp_core_mat.albedo_color = Color(1.0, 0.94, 0.74)
	_lamp_core_mat.emission_enabled = true
	_lamp_core_mat.emission = Color(1.0, 0.88, 0.56)
	_lamp_core_mat.emission_energy_multiplier = 2.6
	_lamp_core = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.46
	sphere.height = 0.92
	_lamp_core.mesh = sphere
	_lamp_core.material_override = _lamp_core_mat
	_lamp_core.position = Vector3(0.0, LAMP_Y, 0.0)
	add_child(_lamp_core)

	# Faint outer atmospheric halo & warm inner bloom around the lamp room
	var halo_tex := _get_soft_halo_tex()
	_lamp_halo_outer_mat = StandardMaterial3D.new()
	_lamp_halo_outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_halo_outer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_lamp_halo_outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lamp_halo_outer_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lamp_halo_outer_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_lamp_halo_outer_mat.billboard_keep_scale = true
	_lamp_halo_outer_mat.albedo_texture = halo_tex
	_lamp_halo_outer_mat.albedo_color = Color(1.0, 0.76, 0.36, 0.24)
	_lamp_halo_outer_mat.disable_fog = true
	_lamp_halo_outer_mat.render_priority = 4

	_lamp_halo_outer = MeshInstance3D.new()
	var hq1 := QuadMesh.new()
	hq1.size = Vector2(1.0, 1.0)
	_lamp_halo_outer.mesh = hq1
	_lamp_halo_outer.material_override = _lamp_halo_outer_mat
	_lamp_halo_outer.position = Vector3(0.0, LAMP_Y, 0.0)
	_lamp_halo_outer.scale = Vector3.ONE * 9.2
	_lamp_halo_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp_halo_outer)

	_lamp_halo_inner_mat = StandardMaterial3D.new()
	_lamp_halo_inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_halo_inner_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_lamp_halo_inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lamp_halo_inner_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lamp_halo_inner_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_lamp_halo_inner_mat.billboard_keep_scale = true
	_lamp_halo_inner_mat.albedo_texture = halo_tex
	_lamp_halo_inner_mat.albedo_color = Color(1.0, 0.91, 0.62, 0.36)
	_lamp_halo_inner_mat.disable_fog = true
	_lamp_halo_inner_mat.render_priority = 5

	_lamp_halo_inner = MeshInstance3D.new()
	var hq2 := QuadMesh.new()
	hq2.size = Vector2(1.0, 1.0)
	_lamp_halo_inner.mesh = hq2
	_lamp_halo_inner.material_override = _lamp_halo_inner_mat
	_lamp_halo_inner.position = Vector3(0.0, LAMP_Y, 0.0)
	_lamp_halo_inner.scale = Vector3.ONE * 4.1
	_lamp_halo_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp_halo_inner)

	_lamp_light = OmniLight3D.new()
	_lamp_light.light_color = Color(1.0, 0.84, 0.50)
	_lamp_light.light_energy = 1.65
	_lamp_light.omni_range = 19.0
	_lamp_light.omni_attenuation = 1.35
	_lamp_light.position = Vector3(0.0, LAMP_Y, 0.0)
	add_child(_lamp_light)

	# Dark copper roof + spire
	var roof := _make_cyl(1.12, 0.02, 1.45, 10, roof_mat, Vector3(0.0, 8.22, 0.0))
	add_child(roof)
	var finial := _make_cyl(0.05, 0.015, 0.55, 6, iron_mat, Vector3(0.0, 9.15, 0.0))
	add_child(finial)


func _make_cyl(bottom_r: float, top_r: float, h: float, segs: int, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = bottom_r
	cyl.top_radius = top_r
	cyl.height = h
	cyl.radial_segments = segs
	cyl.rings = 1
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	return mi


func _rock_surface_pos(y: float, ang: float, extra_r: float = 0.0) -> Vector3:
	var t := clampf((-y - 0.15) / (28.5 - 0.15), 0.0, 1.0)
	var base_r := lerpf(4.25, 8.6, pow(t, 0.9))
	var crag := 1.0 + 0.16 * sin(ang * 3.0 + t * 5.0) + 0.11 * cos(ang * 5.0 - t * 7.0)
	var r := base_r * crag + extra_r
	return Vector3(cos(ang) * r, y, sin(ang) * r)


func _build_rock_clusters() -> void:
	var palette := [
		Color(0.14, 0.92, 0.80), # teal
		Color(0.50, 0.85, 1.00), # pale blue
		Color(0.58, 0.98, 0.30), # lime
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 84217

	for i in ROCK_CLUSTER_COUNT:
		var row_t := (float(i) + rng.randf_range(0.15, 0.85)) / float(ROCK_CLUSTER_COUNT)
		var cy := lerpf(-1.2, -21.2, row_t)
		var ang_frac := fmod(float(i) * 0.6180339887 + rng.randf_range(-0.07, 0.07), 1.0)
		if ang_frac < 0.0:
			ang_frac += 1.0
		var cang := lerpf(0.18, PI - 0.18, ang_frac)
		var col: Color = palette[i % 3]
		var phase := rng.randf_range(0.0, TAU)
		var speed := rng.randf_range(1.4, 2.6)
		var halo_pos := _rock_surface_pos(cy, cang, 0.24) + Vector3(0.0, 0.0, 0.12)

		_cluster_halos.append({
			"pos": halo_pos,
			"scale": rng.randf_range(1.35, 2.05),
			"color": col,
			"phase": phase,
			"speed": speed,
		})

		var blob_n := rng.randi_range(4, 6)
		for b in blob_n:
			var by := clampf(cy + rng.randf_range(-0.42, 0.42), -24.5, -0.8)
			var bang := clampf(cang + rng.randf_range(-0.09, 0.09), 0.12, PI - 0.12)
			var bpos := _rock_surface_pos(by, bang, rng.randf_range(0.05, 0.11))
			var bcol := col.lerp(palette[rng.randi_range(0, 2)], 0.18)
			_cluster_blobs.append({
				"pos": bpos,
				"size": rng.randf_range(0.11, 0.22),
				"color": bcol,
				"phase": phase + float(b) * 0.45,
				"speed": speed,
			})

	_cluster_blobs_mm = MultiMesh.new()
	_cluster_blobs_mm.transform_format = MultiMesh.TRANSFORM_3D
	_cluster_blobs_mm.use_colors = true
	_cluster_blobs_mm.instance_count = _cluster_blobs.size()
	_cluster_blobs_mm.visible_instance_count = _cluster_blobs.size()

	var bsp := SphereMesh.new()
	bsp.radius = 0.5
	bsp.height = 1.0
	bsp.radial_segments = 6
	bsp.rings = 4
	_cluster_blobs_mm.mesh = bsp

	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.vertex_color_use_as_albedo = true
	bmat.disable_fog = true
	bmat.render_priority = 0
	_cluster_blobs_mm.mesh.surface_set_material(0, bmat)

	_cluster_blobs_mmi = MultiMeshInstance3D.new()
	_cluster_blobs_mmi.multimesh = _cluster_blobs_mm
	_cluster_blobs_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cluster_blobs_mmi.visible = false
	add_child(_cluster_blobs_mmi)

	_cluster_halos_mm = MultiMesh.new()
	_cluster_halos_mm.transform_format = MultiMesh.TRANSFORM_3D
	_cluster_halos_mm.use_colors = true
	_cluster_halos_mm.instance_count = _cluster_halos.size()
	_cluster_halos_mm.visible_instance_count = _cluster_halos.size()

	var hquad := QuadMesh.new()
	hquad.size = Vector2(1.0, 1.0)
	_cluster_halos_mm.mesh = hquad

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.72))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.32, Color(1.0, 1.0, 1.0, 0.36))
	grad.add_point(0.68, Color(1.0, 1.0, 1.0, 0.10))
	var halo_tex := GradientTexture2D.new()
	halo_tex.gradient = grad
	halo_tex.fill = GradientTexture2D.FILL_RADIAL
	halo_tex.fill_from = Vector2(0.5, 0.5)
	halo_tex.fill_to = Vector2(0.5, 0.0)
	halo_tex.width = 64
	halo_tex.height = 64

	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hmat.albedo_texture = halo_tex
	hmat.vertex_color_use_as_albedo = true
	hmat.disable_fog = true
	hmat.render_priority = 1
	_cluster_halos_mm.mesh.surface_set_material(0, hmat)

	_cluster_halos_mmi = MultiMeshInstance3D.new()
	_cluster_halos_mmi.multimesh = _cluster_halos_mm
	_cluster_halos_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cluster_halos_mmi.visible = false
	add_child(_cluster_halos_mmi)

	for i in _cluster_blobs.size():
		var bd := _cluster_blobs[i]
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * float(bd["size"]))
		_cluster_blobs_mm.set_instance_transform(i, Transform3D(basis, bd["pos"] as Vector3))


func _update_rock_clusters() -> void:
	for i in _cluster_blobs.size():
		var bd := _cluster_blobs[i]
		var pulse := 0.72 + 0.28 * sin(_env_time * float(bd["speed"]) + float(bd["phase"]))
		var col: Color = bd["color"]
		var out_col := Color(col.r * pulse, col.g * pulse, col.b * pulse, _side_t * 0.94)
		_cluster_blobs_mm.set_instance_color(i, out_col)

	for i in _cluster_halos.size():
		var hd := _cluster_halos[i]
		var pulse := 0.55 + 0.45 * sin(_env_time * float(hd["speed"]) + float(hd["phase"]))
		var s := float(hd["scale"]) * (0.86 + 0.26 * pulse)
		var basis := Basis.IDENTITY.scaled(Vector3(s, s, 1.0))
		_cluster_halos_mm.set_instance_transform(i, Transform3D(basis, hd["pos"] as Vector3))
		var col: Color = hd["color"]
		var out_col := Color(col.r, col.g, col.b, (0.28 + 0.28 * pulse) * _side_t)
		_cluster_halos_mm.set_instance_color(i, out_col)


func _build_roof_flag() -> void:
	_flag_mesh = ArrayMesh.new()
	var flag_mat := StandardMaterial3D.new()
	flag_mat.albedo_color = Color(0.76, 0.22, 0.17)
	flag_mat.roughness = 0.85
	flag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	flag_mat.emission_enabled = true
	flag_mat.emission = Color(0.28, 0.06, 0.04)
	flag_mat.emission_energy_multiplier = 0.42

	_flag_inst = MeshInstance3D.new()
	_flag_inst.mesh = _flag_mesh
	_flag_inst.material_override = flag_mat
	_flag_inst.position = Vector3(0.0, 9.26, 0.0)
	add_child(_flag_inst)
	_update_roof_flag()


func _update_roof_flag() -> void:
	if not _flag_mesh:
		return
	var flag_len := 0.82
	var base_h := 0.28
	var tip_h := 0.05
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()

	var wind_calm := lerpf(1.0, 0.28, _dawn_t)
	for ix in _flag_cols:
		var u := float(ix) / float(_flag_cols - 1)
		var x := u * flag_len
		var half_h := lerpf(base_h * 0.5, tip_h * 0.5, pow(u, 0.85))
		var wave_z := sin(u * 5.6 - _env_time * 6.8) * (0.015 + u * 0.15) * wind_calm
		var flutter_y := cos(u * 4.4 - _env_time * 5.2) * (u * 0.04) * wind_calm - u * 0.09 * _dawn_t
		verts.append(Vector3(x, half_h + flutter_y, wave_z))
		verts.append(Vector3(x, -half_h + flutter_y, wave_z))
		normals.append(Vector3.BACK)
		normals.append(Vector3.BACK)

	for ix in _flag_cols - 1:
		var a := ix * 2
		var b := a + 1
		var c := a + 2
		var d := a + 3
		indices.append(a)
		indices.append(c)
		indices.append(b)
		indices.append(b)
		indices.append(c)
		indices.append(d)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	_flag_mesh.clear_surfaces()
	_flag_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _build_cottage() -> void:
	var cottage_root := Node3D.new()
	cottage_root.position = Vector3(-2.36, 0.0, -0.98)
	cottage_root.rotation.y = 0.28
	add_child(cottage_root)

	var found_mat := StandardMaterial3D.new()
	found_mat.albedo_color = Color(0.28, 0.29, 0.30)
	found_mat.roughness = 0.94

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.58, 0.56, 0.49)
	wall_mat.roughness = 0.88

	var slate_mat := StandardMaterial3D.new()
	slate_mat.albedo_color = Color(0.16, 0.21, 0.28)
	slate_mat.roughness = 0.70
	slate_mat.metallic = 0.12

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.16, 0.11, 0.08)
	trim_mat.roughness = 0.85

	# Stone foundation anchored deeply into the mossy slope
	var found := MeshInstance3D.new()
	var fbox := BoxMesh.new()
	fbox.size = Vector3(1.80, 0.98, 1.34)
	found.mesh = fbox
	found.material_override = found_mat
	found.position = Vector3(0.0, 0.82, 0.0)
	cottage_root.add_child(found)

	# Main whitewashed stone walls
	var walls := MeshInstance3D.new()
	var wbox := BoxMesh.new()
	wbox.size = Vector3(1.68, 1.08, 1.22)
	walls.mesh = wbox
	walls.material_override = wall_mat
	walls.position = Vector3(0.0, 1.79, 0.0)
	cottage_root.add_child(walls)

	# Stone gable end triangles
	var gable_st := SurfaceTool.new()
	gable_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gx := 0.84
	var gz := 0.61
	var gy_bot := 2.33
	var gy_top := 3.00
	gable_st.add_vertex(Vector3(-gx, gy_bot, gz))
	gable_st.add_vertex(Vector3(-gx, gy_bot, -gz))
	gable_st.add_vertex(Vector3(-gx, gy_top, 0.0))
	gable_st.add_vertex(Vector3(gx, gy_bot, -gz))
	gable_st.add_vertex(Vector3(gx, gy_bot, gz))
	gable_st.add_vertex(Vector3(gx, gy_top, 0.0))
	gable_st.generate_normals()
	var gable_mi := MeshInstance3D.new()
	gable_mi.mesh = gable_st.commit()
	gable_mi.material_override = wall_mat
	cottage_root.add_child(gable_mi)

	# Pitched slate roof with overhangs
	var roof_half_len := 0.98
	var slope_run := 0.75
	var slope_rise := 0.74
	var slope_len := sqrt(slope_run * slope_run + slope_rise * slope_rise)
	var slope_ang := atan2(slope_rise, slope_run)

	for s_sign in [-1.0, 1.0]:
		var rslab := MeshInstance3D.new()
		var rbox := BoxMesh.new()
		rbox.size = Vector3(roof_half_len * 2.0, 0.09, slope_len + 0.10)
		rslab.mesh = rbox
		rslab.material_override = slate_mat
		rslab.position = Vector3(0.0, 2.65, s_sign * (slope_run * 0.5))
		rslab.rotation.x = s_sign * slope_ang
		cottage_root.add_child(rslab)

	var ridge := MeshInstance3D.new()
	var ridge_box := BoxMesh.new()
	ridge_box.size = Vector3(roof_half_len * 2.04, 0.11, 0.14)
	ridge.mesh = ridge_box
	ridge.material_override = slate_mat
	ridge.position = Vector3(0.0, 3.03, 0.0)
	cottage_root.add_child(ridge)

	# Front wooden door + stone frame + doorstep + porch hood
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.32, 0.20, 0.12)
	door_mat.roughness = 0.80

	var door_frame := MeshInstance3D.new()
	var dfbox := BoxMesh.new()
	dfbox.size = Vector3(0.44, 0.80, 0.06)
	door_frame.mesh = dfbox
	door_frame.material_override = found_mat
	door_frame.position = Vector3(0.0, 1.64, 0.61)
	cottage_root.add_child(door_frame)

	var door := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(0.33, 0.74, 0.08)
	door.mesh = dbox
	door.material_override = door_mat
	door.position = Vector3(0.0, 1.62, 0.62)
	cottage_root.add_child(door)

	var step := MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.50, 0.12, 0.28)
	step.mesh = sbox
	step.material_override = found_mat
	step.position = Vector3(0.0, 1.25, 0.71)
	cottage_root.add_child(step)

	# Warm glowing windows on front (+Z) and east gable (+X)
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(1.0, 0.86, 0.46)
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.72, 0.26)
	win_mat.emission_energy_multiplier = 2.45

	var halo_tex := _get_soft_halo_tex()
	var win_halo_mat := StandardMaterial3D.new()
	win_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	win_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	win_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	win_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	win_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	win_halo_mat.billboard_keep_scale = true
	win_halo_mat.albedo_texture = halo_tex
	win_halo_mat.albedo_color = Color(1.0, 0.70, 0.28, 0.28)
	win_halo_mat.disable_fog = true
	win_halo_mat.render_priority = 3

	for wx in [-0.49, 0.49]:
		_add_cottage_window(cottage_root, Vector3(wx, 1.78, 0.615), 0.0, Vector2(0.34, 0.38), trim_mat, win_mat, win_halo_mat)

	# Side gable warm window (+X facing tower yard) & tiny attic window
	_add_cottage_window(cottage_root, Vector3(0.845, 1.78, 0.0), -PI * 0.5, Vector2(0.34, 0.38), trim_mat, win_mat, win_halo_mat)
	_add_cottage_window(cottage_root, Vector3(0.845, 2.46, 0.0), -PI * 0.5, Vector2(0.22, 0.24), trim_mat, win_mat, win_halo_mat)

	# Warm cottage window light spilling onto mossy yard and path
	_cottage_light = OmniLight3D.new()
	_cottage_light.light_color = Color(1.0, 0.72, 0.34)
	_cottage_light.light_energy = 1.15
	_cottage_light.omni_range = 4.8
	_cottage_light.omni_attenuation = 1.45
	_cottage_light.position = Vector3(0.18, 1.82, 1.05)
	cottage_root.add_child(_cottage_light)

	# Stone chimney on the left end of the roof
	var chimney := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.26, 1.08, 0.26)
	chimney.mesh = cbox
	chimney.material_override = found_mat
	chimney.position = Vector3(-0.56, 2.78, -0.14)
	cottage_root.add_child(chimney)

	var cap := MeshInstance3D.new()
	var capbox := BoxMesh.new()
	capbox.size = Vector3(0.35, 0.08, 0.35)
	cap.mesh = capbox
	cap.material_override = found_mat
	cap.position = Vector3(-0.56, 3.34, -0.14)
	cottage_root.add_child(cap)

	var local_smoke_origin := Vector3(-0.56, 3.44, -0.14)
	_chimney_top_world = cottage_root.position + local_smoke_origin.rotated(Vector3.UP, cottage_root.rotation.y)
	_build_chimney_smoke()


func _add_cottage_window(
	parent_node: Node3D,
	pos: Vector3,
	yaw: float,
	sz: Vector2,
	trim_mat: Material,
	win_mat: Material,
	halo_mat: Material
) -> void:
	var wroot := Node3D.new()
	wroot.position = pos
	wroot.rotation.y = yaw
	parent_node.add_child(wroot)

	var frame := MeshInstance3D.new()
	var fmbox := BoxMesh.new()
	fmbox.size = Vector3(sz.x + 0.06, sz.y + 0.06, 0.06)
	frame.mesh = fmbox
	frame.material_override = trim_mat
	wroot.add_child(frame)

	var glass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(sz.x, sz.y, 0.08)
	glass.mesh = gbox
	glass.material_override = win_mat
	glass.position = Vector3(0.0, 0.0, 0.01)
	wroot.add_child(glass)

	var vbar := MeshInstance3D.new()
	var vbox := BoxMesh.new()
	vbox.size = Vector3(0.03, sz.y + 0.01, 0.095)
	vbar.mesh = vbox
	vbar.material_override = trim_mat
	vbar.position = Vector3(0.0, 0.0, 0.012)
	wroot.add_child(vbar)

	var hbar := MeshInstance3D.new()
	var hbox := BoxMesh.new()
	hbox.size = Vector3(sz.x + 0.01, 0.03, 0.095)
	hbar.mesh = hbox
	hbar.material_override = trim_mat
	hbar.position = Vector3(0.0, 0.0, 0.012)
	wroot.add_child(hbar)

	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(sz.x * 3.1, sz.y * 3.1)
	halo.mesh = hq
	halo.material_override = halo_mat
	halo.position = Vector3(0.0, 0.0, 0.08)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wroot.add_child(halo)


func _build_chimney_smoke() -> void:
	_smoke_mm = MultiMesh.new()
	_smoke_mm.transform_format = MultiMesh.TRANSFORM_3D
	_smoke_mm.use_colors = true
	_smoke_mm.instance_count = SMOKE_PUFF_COUNT
	_smoke_mm.visible_instance_count = SMOKE_PUFF_COUNT

	var squ := QuadMesh.new()
	squ.size = Vector2(1.0, 1.0)
	_smoke_mm.mesh = squ

	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.billboard_keep_scale = true
	smat.albedo_texture = _get_soft_halo_tex()
	smat.vertex_color_use_as_albedo = true
	smat.render_priority = 2
	_smoke_mm.mesh.surface_set_material(0, smat)

	_smoke_mmi = MultiMeshInstance3D.new()
	_smoke_mmi.multimesh = _smoke_mm
	_smoke_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke_mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 99123
	for i in SMOKE_PUFF_COUNT:
		var max_life := rng.randf_range(2.6, 3.6)
		_smoke_puffs.append({
			"age": (float(i) / float(SMOKE_PUFF_COUNT)) * max_life,
			"max_life": max_life,
			"vx": rng.randf_range(0.48, 0.72),
			"vy": rng.randf_range(0.84, 1.15),
			"vz": rng.randf_range(-0.18, 0.12),
			"phase": rng.randf_range(0.0, TAU),
		})
	_update_chimney_smoke(0.0)


func _update_chimney_smoke(delta: float) -> void:
	if not _smoke_mm:
		return
	for i in _smoke_puffs.size():
		var p := _smoke_puffs[i]
		var age := float(p["age"]) + delta
		var max_life := float(p["max_life"])
		if age >= max_life:
			age = fmod(age, max_life)
		p["age"] = age

		var t := age / max_life
		var wobble_x := sin(_env_time * 2.1 + float(p["phase"]) + t * 4.0) * 0.16 * t
		var wobble_z := cos(_env_time * 1.7 + float(p["phase"]) + t * 3.5) * 0.12 * t
		var pos := _chimney_top_world + Vector3(
			float(p["vx"]) * age + wobble_x,
			float(p["vy"]) * age,
			float(p["vz"]) * age + wobble_z
		)
		var size := lerpf(0.38, 1.35, pow(t, 0.75))
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * size)
		_smoke_mm.set_instance_transform(i, Transform3D(basis, pos))

		var alpha := sin(t * PI) * (1.0 - t * 0.35) * 0.42
		_smoke_mm.set_instance_color(i, Color(0.56, 0.62, 0.70, clampf(alpha, 0.0, 0.45)))


func _build_steps_and_jetty() -> void:
	var ang := 0.68
	var dir := Vector3(cos(ang), 0.0, sin(ang))

	var step_mat_a := StandardMaterial3D.new()
	step_mat_a.albedo_color = Color(0.46, 0.46, 0.42)
	step_mat_a.roughness = 0.88

	var step_mat_b := StandardMaterial3D.new()
	step_mat_b.albedo_color = Color(0.38, 0.39, 0.36)
	step_mat_b.roughness = 0.90

	# 7 Stone steps descending from the tower plateau to the front-right waterline
	var step_count := 7
	for i in step_count:
		var t := float(i) / float(step_count - 1)
		var r := lerpf(1.88, 4.22, t)
		var top_y := lerpf(1.32, 0.35, t)
		var step_mi := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(0.86, 0.34, 0.54)
		step_mi.mesh = sbox
		step_mi.material_override = step_mat_a if i % 2 == 0 else step_mat_b
		step_mi.position = dir * r + Vector3(0.0, top_y - 0.17, 0.0)
		step_mi.rotation.y = -ang + PI * 0.5
		add_child(step_mi)

	# Wooden jetty extending out over the water on the front right
	var jetty_root := Node3D.new()
	jetty_root.position = dir * 4.20 + Vector3(0.0, 0.34, 0.0)
	jetty_root.rotation.y = -ang
	add_child(jetty_root)

	var wood_plank_mat := StandardMaterial3D.new()
	wood_plank_mat.albedo_color = Color(0.38, 0.27, 0.17)
	wood_plank_mat.roughness = 0.84

	var wood_beam_mat := StandardMaterial3D.new()
	wood_beam_mat.albedo_color = Color(0.22, 0.15, 0.10)
	wood_beam_mat.roughness = 0.90

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.11, 0.12, 0.14)
	iron_mat.metallic = 0.60
	iron_mat.roughness = 0.45

	# Longitudinal stringer beams under the planks
	for sz in [-0.46, 0.46]:
		var beam := MeshInstance3D.new()
		var bbox := BoxMesh.new()
		bbox.size = Vector3(3.32, 0.12, 0.11)
		beam.mesh = bbox
		beam.material_override = wood_beam_mat
		beam.position = Vector3(1.66, -0.08, sz)
		jetty_root.add_child(beam)

	# Individual weathered deck planks
	var plank_count := 11
	for i in plank_count:
		var px := 0.15 + float(i) * 0.295
		var plank := MeshInstance3D.new()
		var pbox := BoxMesh.new()
		pbox.size = Vector3(0.24, 0.07, 1.26 + 0.04 * sin(float(i) * 2.1))
		plank.mesh = pbox
		plank.material_override = wood_plank_mat
		plank.position = Vector3(px, 0.01 * sin(float(i) * 1.7), 0.0)
		jetty_root.add_child(plank)

	# Wooden pilings / posts extending below waterline (and registered for water foam rings)
	var post_xs: Array[float] = [0.45, 1.75, 3.05]
	for px in post_xs:
		var cross := MeshInstance3D.new()
		var cbox := BoxMesh.new()
		cbox.size = Vector3(0.12, 0.12, 1.24)
		cross.mesh = cbox
		cross.material_override = wood_beam_mat
		cross.position = Vector3(px, -0.18, 0.0)
		jetty_root.add_child(cross)

		var side_zs: Array[float] = [-0.56, 0.56]
		for sz in side_zs:
			var is_lantern_post: bool = is_equal_approx(px, 3.05) and sz > 0.0
			var top_y := 1.64 if is_lantern_post else 0.78
			var bot_y := -2.6
			var h := top_y - bot_y
			var post := _make_cyl(0.085, 0.078, h, 8, wood_beam_mat, Vector3(px, (top_y + bot_y) * 0.5, sz))
			jetty_root.add_child(post)

			var world_p := jetty_root.position + Vector3(px, 0.0, sz).rotated(Vector3.UP, jetty_root.rotation.y)
			_piling_obstacles.append(Vector2(world_p.x, world_p.z))

	# Gallows bracket arm + knee brace + hanging lantern with chain & swaying pivot
	var arm := MeshInstance3D.new()
	var abox := BoxMesh.new()
	abox.size = Vector3(0.44, 0.06, 0.06)
	arm.mesh = abox
	arm.material_override = iron_mat
	arm.position = Vector3(3.24, 1.56, 0.56)
	jetty_root.add_child(arm)

	var brace := MeshInstance3D.new()
	var brbox := BoxMesh.new()
	brbox.size = Vector3(0.34, 0.045, 0.045)
	brace.mesh = brbox
	brace.material_override = iron_mat
	brace.position = Vector3(3.16, 1.43, 0.56)
	brace.rotation.z = 0.72
	jetty_root.add_child(brace)

	_jetty_lantern_pivot = Node3D.new()
	_jetty_lantern_pivot.position = Vector3(3.41, 1.54, 0.56)
	jetty_root.add_child(_jetty_lantern_pivot)

	# Short hanging chain rod
	var chain := _make_cyl(0.015, 0.015, 0.22, 5, iron_mat, Vector3(0.0, -0.11, 0.0))
	_jetty_lantern_pivot.add_child(chain)

	var l_center := Vector3(0.0, -0.32, 0.0)
	var lcap := _make_cyl(0.125, 0.035, 0.09, 8, iron_mat, l_center + Vector3(0.0, 0.13, 0.0))
	_jetty_lantern_pivot.add_child(lcap)
	var lbase := _make_cyl(0.095, 0.11, 0.055, 8, iron_mat, l_center + Vector3(0.0, -0.12, 0.0))
	_jetty_lantern_pivot.add_child(lbase)

	_jetty_lantern_mat = StandardMaterial3D.new()
	_jetty_lantern_mat.albedo_color = Color(1.0, 0.84, 0.44)
	_jetty_lantern_mat.emission_enabled = true
	_jetty_lantern_mat.emission = Color(1.0, 0.70, 0.24)
	_jetty_lantern_mat.emission_energy_multiplier = 3.0
	var lglass := _make_cyl(0.085, 0.085, 0.19, 8, _jetty_lantern_mat, l_center)
	lglass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jetty_lantern_pivot.add_child(lglass)

	_jetty_lantern_halo_mat = StandardMaterial3D.new()
	_jetty_lantern_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_jetty_lantern_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_jetty_lantern_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_jetty_lantern_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_jetty_lantern_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_jetty_lantern_halo_mat.billboard_keep_scale = true
	_jetty_lantern_halo_mat.albedo_texture = _get_soft_halo_tex()
	_jetty_lantern_halo_mat.albedo_color = Color(1.0, 0.72, 0.30, 0.45)
	_jetty_lantern_halo_mat.disable_fog = true
	_jetty_lantern_halo_mat.render_priority = 4

	var lhalo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.45, 1.45)
	lhalo.mesh = hq
	lhalo.material_override = _jetty_lantern_halo_mat
	lhalo.position = l_center
	lhalo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jetty_lantern_pivot.add_child(lhalo)

	_jetty_lantern_light = OmniLight3D.new()
	_jetty_lantern_light.light_color = Color(1.0, 0.72, 0.30)
	_jetty_lantern_light.light_energy = 1.35
	_jetty_lantern_light.omni_range = 6.2
	_jetty_lantern_light.omni_attenuation = 1.45
	_jetty_lantern_light.position = l_center
	_jetty_lantern_pivot.add_child(_jetty_lantern_light)


func _update_jetty_lantern() -> void:
	var sway_calm := lerpf(1.0, 0.25, _dawn_t)
	if _jetty_lantern_pivot:
		_jetty_lantern_pivot.rotation.z = (sin(_env_time * 2.4) * 0.085 + 0.04) * sway_calm
		_jetty_lantern_pivot.rotation.x = cos(_env_time * 1.8) * 0.045 * sway_calm
	if not _jetty_lantern_light or not _jetty_lantern_mat:
		return
	var lantern_dim := lerpf(1.0, 0.18, _dawn_t)
	var flicker := 0.80 + 0.12 * sin(_env_time * 9.3) * cos(_env_time * 14.7) + 0.08 * sin(_env_time * 23.1)
	_jetty_lantern_light.light_energy = 1.35 * flicker * lantern_dim
	_jetty_lantern_mat.emission_energy_multiplier = 3.0 * flicker * lantern_dim
	if _jetty_lantern_halo_mat:
		_jetty_lantern_halo_mat.albedo_color = Color(1.0, 0.72, 0.30, 0.46 * flicker * lantern_dim)
