extends Node3D
class_name UnderwaterAtmosphere

const SHAFT_COUNT := 10
const SNOW_COUNT := 150
const BUBBLE_TRAIL_COUNT := 12
const BUBBLES_PER_TRAIL := 7
const BUBBLE_COUNT := BUBBLE_TRAIL_COUNT * BUBBLES_PER_TRAIL

const SCHOOL_COUNT := 4
const FISH_PER_SCHOOL := 14
const FISH_COUNT := SCHOOL_COUNT * FISH_PER_SCHOOL

const KELP_LAYERS := 3
const BOULDER_COUNT := 28
const MAX_SEDIMENT := 110
const MAX_WAKE_BUBBLES := 72

var _side_t: float = 0.0
var _dawn_t: float = 0.0
var _threat_dim: float = 0.0
var _time: float = 0.0
var _in_gameplay: bool = true

# Beam state for silver fish scatter
var _beam_origin: Vector3 = Vector3(0.0, 6.6, 0.0)
var _beam_dir: Vector3 = Vector3(1.0, 0.0, 0.0)
var _beam_reach: float = 30.0
var _beam_half_angle: float = 0.2
var _beam_active: bool = false
var _beam_burning: bool = false

# Light shafts & surface shimmer
var _shaft_mm: MultiMesh
var _shaft_mmi: MultiMeshInstance3D
var _shaft_mat: ShaderMaterial
var _shimmer_mesh: MeshInstance3D
var _shimmer_mat: ShaderMaterial

# Seabed, boulders, shipwreck, leviathan (sharing underwater_silhouette.gdshader)
var _silhouette_shader: Shader
var _seabed_mesh: MeshInstance3D
var _seabed_mat: ShaderMaterial
var _boulder_mm: MultiMesh
var _boulder_mmi: MultiMeshInstance3D
var _boulder_mat: ShaderMaterial
var _shipwreck_mesh: MeshInstance3D
var _shipwreck_mat: ShaderMaterial

# 3-layer kelp forests & mixed seabed flora/props (sea grass tufts, round sponges, small rocks)
var _kelp_shader: Shader
var _kelp_layers: Array[Dictionary] = []
var _flora_mmi_list: Array[MultiMeshInstance3D] = []
var _flora_mats: Array[ShaderMaterial] = []

# Marine snow & rising bubble trails
var _snow_mm: MultiMesh
var _snow_mmi: MultiMeshInstance3D
var _snow_data: Array[Dictionary] = []
var _bubble_tex: ImageTexture
var _bubble_mm: MultiMesh
var _bubble_mmi: MultiMeshInstance3D
var _bubbles: Array[Dictionary] = []

# Dynamic creature disturbance: sediment swirls & rising wake bubbles
var _sediment_mm: MultiMesh
var _sediment_mmi: MultiMeshInstance3D
var _sediment_data: Array[Dictionary] = []
var _sediment_idx: int = 0
var _wake_bubble_mm: MultiMesh
var _wake_bubble_mmi: MultiMeshInstance3D
var _wake_bubble_data: Array[Dictionary] = []
var _wake_bubble_idx: int = 0
var _disturb_emit_accum: float = 0.0

# Schools of silver fish
var _fish_mm: MultiMesh
var _fish_mmi: MultiMeshInstance3D
var _fish_mat: ShaderMaterial
var _schools: Array[Dictionary] = []
var _fishes: Array[Dictionary] = []

# Far-distance shadowy leviathan
var _leviathan_mesh: MeshInstance3D
var _leviathan_mat: ShaderMaterial
var _leviathan_active: bool = false
var _leviathan_timer: float = 48.0
var _leviathan_dir: float = 1.0
var _leviathan_x: float = -90.0
var _leviathan_y: float = -14.5
var _leviathan_z: float = -37.5
var _leviathan_speed: float = 7.6


func _ready() -> void:
	_silhouette_shader = load("res://shaders/underwater_silhouette.gdshader")
	_kelp_shader = load("res://shaders/underwater_kelp.gdshader")

	_build_seabed()
	_build_boulders()
	_build_shipwreck()
	_build_kelp_forests()
	_build_leviathan()
	_build_light_shafts()
	_build_surface_shimmer()
	_build_marine_snow()
	_build_bubble_trails()
	_build_disturbance_particles()
	_build_fish_schools()

	reset_atmosphere()
	set_side_transition(0.0)


func reset_atmosphere() -> void:
	_leviathan_active = false
	_leviathan_timer = randf_range(40.0, 60.0)
	if _leviathan_mesh:
		_leviathan_mesh.visible = false
	for sp in _sediment_data:
		sp["active"] = false
	for bp in _wake_bubble_data:
		bp["active"] = false
	if _sediment_mm:
		_sediment_mm.visible_instance_count = 0
	if _wake_bubble_mm:
		_wake_bubble_mm.visible_instance_count = 0


func set_gameplay_active(active: bool) -> void:
	_in_gameplay = active


func set_beam_state(
	origin: Vector3,
	dir: Vector3,
	reach: float,
	half_angle: float,
	active: bool,
	burning: bool
) -> void:
	_beam_origin = origin
	_beam_dir = dir
	_beam_reach = reach
	_beam_half_angle = half_angle
	_beam_active = active
	_beam_burning = burning


func set_side_transition(side_t: float) -> void:
	_side_t = clampf(side_t, 0.0, 1.0)
	var vis := _side_t > 0.01
	visible = vis

	if _seabed_mesh and _seabed_mat:
		_seabed_mesh.visible = vis
		_seabed_mat.set_shader_parameter("side_t", _side_t)
	if _boulder_mmi and _boulder_mat:
		_boulder_mmi.visible = vis
		_boulder_mat.set_shader_parameter("side_t", _side_t)
	if _shipwreck_mesh and _shipwreck_mat:
		_shipwreck_mesh.visible = vis
		_shipwreck_mat.set_shader_parameter("side_t", _side_t)
	for mmi in _flora_mmi_list:
		mmi.visible = vis
	for mat in _flora_mats:
		mat.set_shader_parameter("side_t", _side_t)
	if _shaft_mmi and _shaft_mat:
		_shaft_mmi.visible = vis
		_shaft_mat.set_shader_parameter("side_t", _side_t)
	if _shimmer_mesh and _shimmer_mat:
		_shimmer_mesh.visible = vis
		_shimmer_mat.set_shader_parameter("side_t", _side_t)
	if _snow_mmi:
		_snow_mmi.visible = vis
	if _bubble_mmi:
		_bubble_mmi.visible = vis
	if _sediment_mmi:
		_sediment_mmi.visible = vis
	if _wake_bubble_mmi:
		_wake_bubble_mmi.visible = vis
	if _fish_mmi and _fish_mat:
		_fish_mmi.visible = vis
		_fish_mat.set_shader_parameter("side_t", _side_t)
	if _leviathan_mesh and _leviathan_mat:
		_leviathan_mesh.visible = vis and _leviathan_active
		_leviathan_mat.set_shader_parameter("side_t", _side_t)

	if vis:
		_update_visuals(0.0)


func set_dawn_t(dawn_t: float) -> void:
	_dawn_t = clampf(dawn_t, 0.0, 1.0)
	if _shimmer_mat:
		_shimmer_mat.set_shader_parameter("dawn_t", _dawn_t)
	if _shaft_mat:
		_shaft_mat.set_shader_parameter("dawn_t", _dawn_t)
	for mat in [_seabed_mat, _boulder_mat, _shipwreck_mat, _leviathan_mat]:
		if mat:
			mat.set_shader_parameter("dawn_t", _dawn_t)
	for mat in _flora_mats:
		mat.set_shader_parameter("dawn_t", _dawn_t)


func set_threat_dim(dim_01: float) -> void:
	_threat_dim = clampf(dim_01, 0.0, 1.0)
	if _shaft_mat:
		_shaft_mat.set_shader_parameter("threat_dim", _threat_dim)
	for mat in [_seabed_mat, _boulder_mat, _shipwreck_mat, _leviathan_mat]:
		if mat:
			mat.set_shader_parameter("threat_dim", _threat_dim)
	for mat in _flora_mats:
		mat.set_shader_parameter("threat_dim", _threat_dim)


func _process(delta: float) -> void:
	if _side_t <= 0.01:
		return
	_time += delta
	_update_visuals(delta)


func _update_visuals(delta: float) -> void:
	_update_marine_snow(delta)
	_update_bubble_trails(delta)
	_update_disturbance_particles(delta)
	_update_fish_schools(delta)
	_update_leviathan(delta)


func _seabed_height(x: float, z: float) -> float:
	# z goes from -4.2 (near) to -38.0 (far). Gently terrace up across near -> mid -> far reef ridge
	# so all 3 depth layers are visible, then slope down behind z=-30 so the leviathan glides unobstructed
	var z_back := maxf(0.0, -z - 4.2)
	var ridge_rise := 2.7 * smoothstep_f(0.0, 21.0, z_back)
	var far_drop := -4.8 * smoothstep_f(23.5, 33.8, z_back)
	var base_y := -18.8 + ridge_rise + far_drop

	# Craggy natural rocky undulations
	var ridge := sin(x * 0.15 + z * 0.18) * 1.25 + cos(x * 0.31 - z * 0.23) * 0.72
	var crag := sin(x * 0.65 + z * 0.54) * 0.38 + cos(x * 0.91 - z * 0.77) * 0.24

	# Subtle rocky collar around central lighthouse rock base (x near 0, z near -5..-12)
	var center_dist := Vector2(x * 0.72, (z + 6.5)).length()
	var pillar_collar := 2.2 * exp(-(center_dist * center_dist) / 72.0)

	# Shipwreck resting shelf around (-22.5, -15.5)
	var wreck_d := Vector2(x + 22.5, z + 15.5).length()
	var wreck_shelf := 1.65 * exp(-(wreck_d * wreck_d) / 62.0)

	# Abyssal slope dropping away into darkness on the right side (x > +8.5)
	var drop_t := smoothstep_f(8.5, 25.5, x)
	var shelf_drop := -14.5 * pow(drop_t, 1.15)
	# Keep a subtle distant abyssal ridge far back beyond the trench
	var far_rim := 2.6 * smoothstep_f(25.0, 36.0, -z) * drop_t

	return base_y + ridge + crag + pillar_collar + wreck_shelf + shelf_drop + far_rim


func _build_seabed() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var cols := 54
	var rows := 22
	var x_min := -68.0
	var x_max := 68.0
	var z_near := -4.2
	var z_far := -38.0

	var grid_v: Array[Array] = []

	for r in rows:
		var z_t := float(r) / float(rows - 1)
		var wz := lerpf(z_near, z_far, z_t)
		var row_v: Array[Vector3] = []
		for c in cols:
			var x_t := float(c) / float(cols - 1)
			var wx := lerpf(x_min, x_max, x_t)
			var wy := _seabed_height(wx, wz)
			row_v.append(Vector3(wx, wy, wz))
		grid_v.append(row_v)

	for r in rows - 1:
		for c in cols - 1:
			var a: Vector3 = grid_v[r][c]
			var b: Vector3 = grid_v[r][c + 1]
			var d: Vector3 = grid_v[r + 1][c]
			var e: Vector3 = grid_v[r + 1][c + 1]

			st.add_vertex(a); st.add_vertex(e); st.add_vertex(b)
			st.add_vertex(a); st.add_vertex(d); st.add_vertex(e)

	st.generate_normals()

	_seabed_mat = ShaderMaterial.new()
	_seabed_mat.shader = _silhouette_shader
	_seabed_mat.set_shader_parameter("side_t", 0.0)
	_seabed_mat.set_shader_parameter("base_color", Color(0.014, 0.028, 0.044))
	_seabed_mat.set_shader_parameter("rim_color", Color(0.068, 0.215, 0.295))
	_seabed_mat.set_shader_parameter("base_haze_min", 0.08)
	_seabed_mat.set_shader_parameter("base_haze_max", 0.72)
	_seabed_mat.set_shader_parameter("top_rim_strength", 0.52)
	_seabed_mat.render_priority = -7

	_seabed_mesh = MeshInstance3D.new()
	_seabed_mesh.mesh = st.commit()
	_seabed_mesh.material_override = _seabed_mat
	_seabed_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seabed_mesh.visible = false
	add_child(_seabed_mesh)


func _make_boulder_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 8
	sphere.rings = 5
	sphere.radius = 1.0
	sphere.height = 1.55

	var arr := ArrayMesh.new()
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere.get_mesh_arrays())
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(arr, 0)

	for v in mdt.get_vertex_count():
		var p := mdt.get_vertex(v)
		var n := 1.0 + 0.26 * sin(p.x * 3.1 + 0.7) * cos(p.z * 2.7 - 0.5) + 0.16 * sin(p.y * 4.3 + 1.2)
		var disp := p * n
		if disp.y < -0.35:
			disp.y *= 0.65
		mdt.set_vertex(v, disp)
		var h_t := clampf((p.y + 0.7) / 1.4, 0.0, 1.0)
		var col := Color(0.012, 0.022, 0.036).lerp(Color(0.032, 0.062, 0.084), h_t)
		mdt.set_vertex_color(v, col)

	arr.clear_surfaces()
	mdt.commit_to_surface(arr)
	var st := SurfaceTool.new()
	st.create_from(arr, 0)
	st.generate_normals()
	return st.commit()


func _build_boulders() -> void:
	_boulder_mm = MultiMesh.new()
	_boulder_mm.transform_format = MultiMesh.TRANSFORM_3D
	_boulder_mm.use_colors = false
	_boulder_mm.instance_count = BOULDER_COUNT
	_boulder_mm.visible_instance_count = BOULDER_COUNT
	_boulder_mm.mesh = _make_boulder_mesh()

	_boulder_mat = ShaderMaterial.new()
	_boulder_mat.shader = _silhouette_shader
	_boulder_mat.set_shader_parameter("side_t", 0.0)
	_boulder_mat.set_shader_parameter("base_color", Color(0.010, 0.020, 0.034))
	_boulder_mat.set_shader_parameter("rim_color", Color(0.075, 0.235, 0.315))
	_boulder_mat.set_shader_parameter("base_haze_min", 0.06)
	_boulder_mat.set_shader_parameter("base_haze_max", 0.68)
	_boulder_mat.set_shader_parameter("top_rim_strength", 0.58)
	_boulder_mat.render_priority = -7
	_boulder_mm.mesh.surface_set_material(0, _boulder_mat)

	var rng := RandomNumberGenerator.new()
	rng.seed = 55109
	var specs := [
		Vector2(-38.0, -5.8), Vector2(-33.5, -9.2), Vector2(-29.0, -5.2),
		Vector2(-26.5, -12.0), Vector2(-16.5, -6.2), Vector2(-13.5, -10.5),
		Vector2(-10.5, -5.4), Vector2(9.2, -5.8), Vector2(11.6, -8.5),
		Vector2(13.8, -6.5), Vector2(15.8, -10.5), Vector2(-42.0, -14.0),
		Vector2(-35.0, -18.5), Vector2(-28.5, -19.5), Vector2(-14.5, -18.0),
		Vector2(-7.5, -14.5), Vector2(7.5, -14.0), Vector2(12.2, -15.5),
		Vector2(-31.0, -24.5), Vector2(-20.0, -26.0), Vector2(-10.0, -25.0),
		Vector2(4.0, -24.0), Vector2(10.5, -23.5), Vector2(-45.0, -22.0),
		Vector2(-24.5, -7.2), Vector2(-18.5, -22.5), Vector2(8.8, -19.5),
		Vector2(-4.5, -21.5),
	]

	for i in BOULDER_COUNT:
		var xz: Vector2 = specs[i % specs.size()]
		var wy := _seabed_height(xz.x, xz.y) - 0.10
		var sx := rng.randf_range(1.25, 2.9)
		var sy := rng.randf_range(1.0, 2.4)
		var sz := rng.randf_range(1.1, 2.3)
		var rot := Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.0, TAU), rng.randf_range(-0.25, 0.25))
		var basis := Basis.from_euler(rot).scaled(Vector3(sx, sy, sz))
		_boulder_mm.set_instance_transform(i, Transform3D(basis, Vector3(xz.x, wy + sy * 0.35, xz.y)))

	_boulder_mmi = MultiMeshInstance3D.new()
	_boulder_mmi.multimesh = _boulder_mm
	_boulder_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boulder_mmi.custom_aabb = AABB(Vector3(-75.0, -45.0, -45.0), Vector3(150.0, 45.0, 50.0))
	_boulder_mmi.visible = false
	add_child(_boulder_mmi)


func _add_quad_to_st(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c0: Color, c1: Color) -> void:
	st.set_color(c0); st.add_vertex(p0)
	st.set_color(c0); st.add_vertex(p1)
	st.set_color(c1); st.add_vertex(p2)
	st.set_color(c0); st.add_vertex(p0)
	st.set_color(c1); st.add_vertex(p2)
	st.set_color(c1); st.add_vertex(p3)


func _add_box_to_st(st: SurfaceTool, center: Vector3, size: Vector3, rot: Vector3, col_bot: Color, col_top: Color) -> void:
	var b := Basis.from_euler(rot)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var corners := [
		center + b * Vector3(-hx, -hy, -hz),
		center + b * Vector3(hx, -hy, -hz),
		center + b * Vector3(hx, -hy, hz),
		center + b * Vector3(-hx, -hy, hz),
		center + b * Vector3(-hx, hy, -hz),
		center + b * Vector3(hx, hy, -hz),
		center + b * Vector3(hx, hy, hz),
		center + b * Vector3(-hx, hy, hz),
	]
	_add_quad_to_st(st, corners[0], corners[1], corners[5], corners[4], col_bot, col_top)
	_add_quad_to_st(st, corners[1], corners[2], corners[6], corners[5], col_bot, col_top)
	_add_quad_to_st(st, corners[2], corners[3], corners[7], corners[6], col_bot, col_top)
	_add_quad_to_st(st, corners[3], corners[0], corners[4], corners[7], col_bot, col_top)
	_add_quad_to_st(st, corners[4], corners[5], corners[6], corners[7], col_top, col_top)
	_add_quad_to_st(st, corners[3], corners[2], corners[1], corners[0], col_bot, col_bot)


func _build_shipwreck() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hull_dark := Color(0.015, 0.024, 0.036)
	var hull_mid := Color(0.026, 0.044, 0.062)
	var timber_top := Color(0.036, 0.060, 0.082)

	# Curved hull stations along X (-5.2 stern to +5.4 bow)
	var stations := [
		{"x": -5.2, "hw": 0.95, "yb": 0.25, "yt": 2.45},
		{"x": -3.8, "hw": 1.38, "yb": 0.05, "yt": 2.25},
		{"x": -2.0, "hw": 1.52, "yb": -0.05, "yt": 1.75},
		{"x": -0.2, "hw": 1.50, "yb": -0.08, "yt": 1.48}, # broken low midship waist
		{"x": 1.6,  "hw": 1.36, "yb": 0.0,  "yt": 1.72},
		{"x": 3.4,  "hw": 0.95, "yb": 0.12, "yt": 2.15},
		{"x": 5.3,  "hw": 0.14, "yb": 0.55, "yt": 2.75}, # sharp bow prow
	]

	for i in stations.size() - 1:
		var s0: Dictionary = stations[i]
		var s1: Dictionary = stations[i + 1]
		var x0: float = s0["x"]; var x1: float = s1["x"]
		var hw0: float = s0["hw"]; var hw1: float = s1["hw"]
		var yb0: float = s0["yb"]; var yb1: float = s1["yb"]
		var yt0: float = s0["yt"]; var yt1: float = s1["yt"]

		# Starboard & port hull walls + deck floor
		_add_quad_to_st(st, Vector3(x0, yb0, hw0), Vector3(x1, yb1, hw1), Vector3(x1, yt1, hw1), Vector3(x0, yt0, hw0), hull_dark, hull_mid)
		_add_quad_to_st(st, Vector3(x1, yb1, -hw1), Vector3(x0, yb0, -hw0), Vector3(x0, yt0, -hw0), Vector3(x1, yt1, -hw1), hull_dark, hull_mid)
		_add_quad_to_st(st, Vector3(x0, yt0 * 0.72, -hw0 * 0.86), Vector3(x1, yt1 * 0.72, -hw1 * 0.86), Vector3(x1, yt1 * 0.72, hw1 * 0.86), Vector3(x0, yt0 * 0.72, hw0 * 0.86), hull_dark, hull_mid)

	# Stern transom
	var st_back: Dictionary = stations[0]
	_add_quad_to_st(
		st,
		Vector3(st_back["x"], st_back["yb"], -st_back["hw"]),
		Vector3(st_back["x"], st_back["yb"], st_back["hw"]),
		Vector3(st_back["x"], st_back["yt"], st_back["hw"]),
		Vector3(st_back["x"], st_back["yt"], -st_back["hw"]),
		hull_dark, timber_top
	)

	# Exposed broken hull ribs sticking up along the breached midship gunwale
	for r_i in 7:
		var rx := lerpf(-2.6, 2.2, float(r_i) / 6.0)
		var rib_h := 0.55 + 0.35 * sin(float(r_i) * 2.1)
		_add_box_to_st(st, Vector3(rx, 1.75 + rib_h * 0.4, 1.32), Vector3(0.14, rib_h, 0.14), Vector3(0.12, 0.0, -0.08 * sin(float(r_i))), hull_mid, timber_top)
		_add_box_to_st(st, Vector3(rx + 0.18, 1.70 + rib_h * 0.35, -1.28), Vector3(0.14, rib_h * 0.9, 0.14), Vector3(-0.12, 0.0, 0.06), hull_mid, timber_top)

	# Upturned broken bowsprit spar
	_add_box_to_st(st, Vector3(6.6, 3.05, 0.0), Vector3(3.6, 0.16, 0.16), Vector3(0.0, 0.0, 0.32), hull_mid, timber_top)

	# Broken mainmast (snapped high) + tilted yardarm
	_add_box_to_st(st, Vector3(-0.4, 4.75, 0.0), Vector3(0.28, 7.2, 0.28), Vector3(0.04, 0.0, -0.11), hull_dark, timber_top)
	_add_box_to_st(st, Vector3(-0.05, 6.25, 0.0), Vector3(0.14, 0.16, 4.2), Vector3(0.22, 0.15, 0.05), hull_mid, timber_top)

	# Foremast (shorter, leaning forward)
	_add_box_to_st(st, Vector3(2.45, 3.85, 0.0), Vector3(0.22, 4.9, 0.22), Vector3(-0.05, 0.0, -0.18), hull_dark, timber_top)
	_add_box_to_st(st, Vector3(2.75, 4.95, 0.0), Vector3(0.12, 0.13, 2.85), Vector3(-0.26, -0.12, 0.0), hull_mid, timber_top)

	# Fallen mizzen / rigging spars
	_add_box_to_st(st, Vector3(-3.3, 3.25, 0.0), Vector3(0.16, 3.4, 0.16), Vector3(0.06, 0.0, 0.24), hull_dark, timber_top)
	_add_box_to_st(st, Vector3(1.1, 4.95, 0.55), Vector3(3.8, 0.05, 0.05), Vector3(0.08, 0.14, -0.48), hull_mid, timber_top)

	st.generate_normals()

	_shipwreck_mat = ShaderMaterial.new()
	_shipwreck_mat.shader = _silhouette_shader
	_shipwreck_mat.set_shader_parameter("side_t", 0.0)
	_shipwreck_mat.set_shader_parameter("base_color", Color(0.010, 0.018, 0.032))
	_shipwreck_mat.set_shader_parameter("rim_color", Color(0.095, 0.275, 0.365))
	_shipwreck_mat.set_shader_parameter("base_haze_min", 0.14)
	_shipwreck_mat.set_shader_parameter("base_haze_max", 0.62)
	_shipwreck_mat.set_shader_parameter("top_rim_strength", 0.65)
	_shipwreck_mat.render_priority = -5

	var wx := -22.5
	var wz := -15.5
	var wy := _seabed_height(wx, wz) - 0.15

	_shipwreck_mesh = MeshInstance3D.new()
	_shipwreck_mesh.mesh = st.commit()
	_shipwreck_mesh.material_override = _shipwreck_mat
	_shipwreck_mesh.position = Vector3(wx, wy, wz)
	_shipwreck_mesh.rotation = Vector3(0.10, 0.22, -0.18)
	_shipwreck_mesh.scale = Vector3.ONE * 1.48
	_shipwreck_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shipwreck_mesh.visible = false
	add_child(_shipwreck_mesh)


func _kelp_spine_pos(t: float, freq1: float, phase1: float, amp1: float, freq2: float, amp2: float) -> Vector3:
	var root_fade := smoothstep_f(0.0, 0.14, t)
	var sx := (sin(t * freq1 + phase1) * amp1 + sin(t * freq2 + phase1 * 1.4) * amp2) * root_fade
	var sz := sin(t * freq1 * 0.75 + phase1 + 0.8) * 0.08 * root_fade
	return Vector3(sx, t, sz)


func _make_kelp_frond_mesh(variant: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng := RandomNumberGenerator.new()
	rng.seed = 91031 + variant * 1337

	var freq1 := 4.4
	var phase1 := 0.2
	var amp1 := 0.16
	var freq2 := 8.2
	var amp2 := 0.05
	var blade_count := 13
	var blade_len_scale := 1.0
	if variant == 1:
		freq1 = 3.6; phase1 = 1.9; amp1 = 0.19; freq2 = 6.8; amp2 = 0.06
		blade_count = 11; blade_len_scale = 1.18
	elif variant == 2:
		freq1 = 5.2; phase1 = 3.6; amp1 = 0.14; freq2 = 9.0; amp2 = 0.05
		blade_count = 14; blade_len_scale = 0.92

	# 1. Sinuous main ribbon stem + wavy terminal apical blade
	var segs := 22
	var left_pts: Array[Vector3] = []
	var mid_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []
	var t_vals: Array[float] = []

	for i in segs + 1:
		var t := float(i) / float(segs)
		var spine := _kelp_spine_pos(t, freq1, phase1, amp1, freq2, amp2)
		var half_w := 0.034 + 0.016 * sin(t * PI)
		if t < 0.05:
			half_w = lerpf(0.072, half_w, t / 0.05)
		elif t > 0.72:
			var tip_t := (t - 0.72) / 0.28
			var tip_env := sin(tip_t * PI)
			var ruffle := 1.0 + 0.20 * sin(tip_t * 11.0 + float(variant))
			half_w = maxf(0.009, lerpf(0.044, 0.135 * tip_env * ruffle, smoothstep_f(0.0, 0.25, tip_t)))
		if i == segs:
			half_w = 0.007

		var twist := sin(t * 5.5 + phase1) * 0.035
		var camber := 0.016 * (1.0 - t * 0.5)
		left_pts.append(Vector3(spine.x - half_w, spine.y, spine.z - twist))
		mid_pts.append(Vector3(spine.x, spine.y, spine.z + camber))
		right_pts.append(Vector3(spine.x + half_w, spine.y, spine.z + twist))
		t_vals.append(t)

	for i in segs:
		var t0 := t_vals[i]
		var t1 := t_vals[i + 1]
		var l0 := left_pts[i]; var m0 := mid_pts[i]; var r0 := right_pts[i]
		var l1 := left_pts[i + 1]; var m1 := mid_pts[i + 1]; var r1 := right_pts[i + 1]

		st.set_uv(Vector2(0.0, t0)); st.set_uv2(Vector2.ZERO); st.add_vertex(l0)
		st.set_uv(Vector2(0.5, t0)); st.set_uv2(Vector2.ZERO); st.add_vertex(m0)
		st.set_uv(Vector2(0.5, t1)); st.set_uv2(Vector2.ZERO); st.add_vertex(m1)
		st.set_uv(Vector2(0.0, t0)); st.set_uv2(Vector2.ZERO); st.add_vertex(l0)
		st.set_uv(Vector2(0.5, t1)); st.set_uv2(Vector2.ZERO); st.add_vertex(m1)
		st.set_uv(Vector2(0.0, t1)); st.set_uv2(Vector2.ZERO); st.add_vertex(l1)

		st.set_uv(Vector2(0.5, t0)); st.set_uv2(Vector2.ZERO); st.add_vertex(m0)
		st.set_uv(Vector2(1.0, t0)); st.set_uv2(Vector2.ZERO); st.add_vertex(r0)
		st.set_uv(Vector2(1.0, t1)); st.set_uv2(Vector2.ZERO); st.add_vertex(r1)
		st.set_uv(Vector2(0.5, t0)); st.set_uv2(Vector2.ZERO); st.add_vertex(m0)
		st.set_uv(Vector2(1.0, t1)); st.set_uv2(Vector2.ZERO); st.add_vertex(r1)
		st.set_uv(Vector2(0.5, t1)); st.set_uv2(Vector2.ZERO); st.add_vertex(m1)

	# 2. Leafy blades sprouting along both sides of the stem
	var b_segs := 5
	for b in blade_count:
		var frac := float(b) / float(maxi(1, blade_count - 1))
		var t_attach := clampf(lerpf(0.13, 0.85, frac) + rng.randf_range(-0.018, 0.018), 0.10, 0.88)
		var base_spine := _kelp_spine_pos(t_attach, freq1, phase1, amp1, freq2, amp2)
		var side := 1.0 if ((b + variant) % 2 == 0) else -1.0
		var blade_yaw := rng.randf_range(-0.42, 0.42)
		var env := sin(clampf((t_attach - 0.04) / 0.90, 0.0, 1.0) * PI)
		var b_len := (0.36 + 0.34 * pow(env, 0.72)) * blade_len_scale * rng.randf_range(0.86, 1.18)
		var b_half_h := (0.025 + 0.022 * pow(env, 0.72)) * blade_len_scale * rng.randf_range(0.88, 1.16)
		var b_phase := float(b) * 1.37 + float(variant) * 2.1

		var top_pts: Array[Vector3] = []
		var bot_pts: Array[Vector3] = []
		var uv_tops: Array[Vector2] = []
		var uv_bots: Array[Vector2] = []
		var uv2s: Array[Vector2] = []

		for k in b_segs + 1:
			var u := float(k) / float(b_segs)
			var along := u * b_len
			var arch_y := sin(u * PI * 0.85) * 0.042 - u * u * 0.028
			var dx := side * along * cos(blade_yaw)
			var dz := along * sin(blade_yaw)
			var cpt := Vector3(base_spine.x + dx, t_attach + arch_y, base_spine.z + dz)

			var ruffle := 1.0 + 0.20 * sin(u * PI * 3.2 + float(b))
			var w_prof := sin(pow(u, 0.65) * PI) * ruffle
			if k == 0:
				w_prof = 0.22
			elif k == b_segs:
				w_prof = 0.04

			var roll := side * (0.22 + 0.38 * u)
			var wy := b_half_h * w_prof * cos(roll)
			var wz := b_half_h * w_prof * 2.4 * sin(roll)
			var up_off := Vector3(0.0, wy, wz)

			var pt_t := cpt + up_off
			var pt_b := cpt - up_off
			top_pts.append(pt_t)
			bot_pts.append(pt_b)
			uv_tops.append(Vector2(0.0, clampf(pt_t.y, 0.0, 1.0)))
			uv_bots.append(Vector2(1.0, clampf(pt_b.y, 0.0, 1.0)))
			uv2s.append(Vector2(u, b_phase))

		for k in b_segs:
			st.set_uv(uv_tops[k]); st.set_uv2(uv2s[k]); st.add_vertex(top_pts[k])
			st.set_uv(uv_bots[k]); st.set_uv2(uv2s[k]); st.add_vertex(bot_pts[k])
			st.set_uv(uv_bots[k + 1]); st.set_uv2(uv2s[k + 1]); st.add_vertex(bot_pts[k + 1])

			st.set_uv(uv_tops[k]); st.set_uv2(uv2s[k]); st.add_vertex(top_pts[k])
			st.set_uv(uv_bots[k + 1]); st.set_uv2(uv2s[k + 1]); st.add_vertex(bot_pts[k + 1])
			st.set_uv(uv_tops[k + 1]); st.set_uv2(uv2s[k + 1]); st.add_vertex(top_pts[k + 1])

	st.generate_normals()
	return st.commit()


func _make_seagrass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng := RandomNumberGenerator.new()
	rng.seed = 44219
	var blade_count := 11
	var segs := 5

	for b in blade_count:
		var ang := float(b) / float(blade_count) * TAU + rng.randf_range(-0.22, 0.22)
		var dir_x := cos(ang)
		var dir_z := sin(ang) * 0.65
		var lean := rng.randf_range(0.28, 0.72)
		var bh := rng.randf_range(0.66, 1.0)
		var root_r := rng.randf_range(0.02, 0.14)
		var b_phase := float(b) * 1.73

		# Blade width vector stays mostly facing camera (+Z) so grass reads clearly in side view
		var side_v := Vector3(dir_z, 0.0, -dir_x).normalized()
		if absf(side_v.x) < 0.35:
			side_v = Vector3(1.0, 0.0, 0.25).normalized()

		var left_pts: Array[Vector3] = []
		var right_pts: Array[Vector3] = []
		var u_vals: Array[float] = []

		for k in segs + 1:
			var u := float(k) / float(segs)
			var r_out := root_r + lean * pow(u, 1.38)
			var py := bh * (u - 0.15 * u * u)
			var cpt := Vector3(dir_x * r_out, py, dir_z * r_out)
			var hw := lerpf(0.044, 0.005, pow(u, 0.85))
			left_pts.append(cpt - side_v * hw)
			right_pts.append(cpt + side_v * hw)
			u_vals.append(u)

		for k in segs:
			var u0 := u_vals[k]
			var u1 := u_vals[k + 1]
			var uv2_0 := Vector2(u0 * 0.65, b_phase)
			var uv2_1 := Vector2(u1 * 0.65, b_phase)

			st.set_uv(Vector2(0.0, u0)); st.set_uv2(uv2_0); st.add_vertex(left_pts[k])
			st.set_uv(Vector2(1.0, u0)); st.set_uv2(uv2_0); st.add_vertex(right_pts[k])
			st.set_uv(Vector2(1.0, u1)); st.set_uv2(uv2_1); st.add_vertex(right_pts[k + 1])

			st.set_uv(Vector2(0.0, u0)); st.set_uv2(uv2_0); st.add_vertex(left_pts[k])
			st.set_uv(Vector2(1.0, u1)); st.set_uv2(uv2_1); st.add_vertex(right_pts[k + 1])
			st.set_uv(Vector2(0.0, u1)); st.set_uv2(uv2_1); st.add_vertex(left_pts[k + 1])

	st.generate_normals()
	return st.commit()


func _append_sponge_lobe(st: SurfaceTool, offset: Vector3, scale_v: Vector3, seed_off: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 7
	sphere.radius = 0.5
	sphere.height = 0.88

	var arr := ArrayMesh.new()
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere.get_mesh_arrays())
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(arr, 0)

	for v in mdt.get_vertex_count():
		var p := mdt.get_vertex(v)
		var ht := clampf((p.y + 0.44) / 0.88, 0.0, 1.0)
		var r_xz := Vector2(p.x, p.z).length() * 2.0

		# Bulbous organic cushion shape with slightly tucked base and top osculum crater
		var bump := 1.0 + 0.11 * sin(p.x * 7.8 + seed_off) * cos(p.z * 7.2 - seed_off * 0.6) + 0.07 * sin(p.y * 9.5 + seed_off)
		var disp := Vector3(p.x * bump, p.y, p.z * bump)
		if ht < 0.20:
			disp.y = lerpf(-0.24, disp.y, ht / 0.20)
		if ht > 0.72 and r_xz < 0.46:
			var crater := 1.0 - smoothstep_f(0.0, 0.46, r_xz)
			disp.y -= crater * 0.15 * smoothstep_f(0.72, 0.96, ht)

		var final_p := Vector3(disp.x * scale_v.x, (disp.y + 0.24) * scale_v.y, disp.z * scale_v.z) + offset
		mdt.set_vertex(v, final_p)
		mdt.set_vertex_uv(v, Vector2(ht, r_xz))

	arr.clear_surfaces()
	mdt.commit_to_surface(arr)

	var arrays := arr.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for idx_i in indices.size():
		var vi := indices[idx_i]
		st.set_uv(uvs[vi])
		st.add_vertex(verts[vi])


func _make_sponge_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_sponge_lobe(st, Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.92, 0.95), 0.4)
	_append_sponge_lobe(st, Vector3(0.42, -0.02, 0.14), Vector3(0.62, 0.68, 0.60), 2.1)
	_append_sponge_lobe(st, Vector3(-0.34, -0.02, -0.16), Vector3(0.50, 0.54, 0.48), 4.3)
	st.generate_normals()
	return st.commit()


func _make_small_rock_mesh() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 4
	sphere.radius = 0.5
	sphere.height = 0.68

	var arr := ArrayMesh.new()
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere.get_mesh_arrays())
	var mdt := MeshDataTool.new()
	mdt.create_from_surface(arr, 0)

	for v in mdt.get_vertex_count():
		var p := mdt.get_vertex(v)
		var n := 1.0 + 0.28 * sin(p.x * 5.2 + 0.9) * cos(p.z * 4.8 - 0.4) + 0.18 * cos(p.y * 6.4 + 1.1)
		var disp := p * n
		if disp.y < -0.16:
			disp.y *= 0.48
		disp.y += 0.12
		mdt.set_vertex(v, disp)

	arr.clear_surfaces()
	mdt.commit_to_surface(arr)
	var st := SurfaceTool.new()
	st.create_from(arr, 0)
	st.generate_normals()
	return st.commit()


func _create_flora_material(
	render_prio: int,
	haze: float,
	blue_shift: float,
	prop_kind: float,
	base_col: Color,
	tip_col: Color,
	rim_col: Color,
	sway_scale: float
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _kelp_shader
	mat.set_shader_parameter("side_t", 0.0)
	mat.set_shader_parameter("layer_haze", haze)
	mat.set_shader_parameter("blue_shift", blue_shift)
	mat.set_shader_parameter("prop_kind", prop_kind)
	mat.set_shader_parameter("sway_scale", sway_scale)
	mat.set_shader_parameter("base_kelp_color", base_col)
	mat.set_shader_parameter("tip_kelp_color", tip_col)
	mat.set_shader_parameter("rim_tint_color", rim_col)
	mat.render_priority = render_prio
	_flora_mats.append(mat)
	return mat


func _create_flora_mmi(mesh: ArrayMesh, mat: ShaderMaterial, transforms: Array[Transform3D], custom_data: Array[Color]) -> MultiMeshInstance3D:
	var count := transforms.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = true
	mm.instance_count = count
	mm.visible_instance_count = count
	mm.mesh = mesh.duplicate()
	mm.mesh.surface_set_material(0, mat)

	for i in count:
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_custom_data(i, custom_data[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-85.0, -45.0, -48.0), Vector3(170.0, 50.0, 56.0))
	mmi.visible = false
	add_child(mmi)
	_flora_mmi_list.append(mmi)
	return mmi


func _is_clear_of_obstacles(x: float, z: float, layer_name: String) -> bool:
	# Keep clear of central lighthouse underwater rock pillar in near/mid layers
	if layer_name != "far" and Vector2(x, z).length() < 8.6:
		return false
	# Keep seabed props out of shipwreck hull interior
	if x > -27.5 and x < -17.5 and z > -17.2 and z < -13.8:
		return false
	return true


func _build_kelp_forests() -> void:
	var kelp_meshes: Array[ArrayMesh] = [
		_make_kelp_frond_mesh(0),
		_make_kelp_frond_mesh(1),
		_make_kelp_frond_mesh(2),
	]
	var seagrass_mesh := _make_seagrass_tuft_mesh()
	var sponge_mesh := _make_sponge_mesh()
	var small_rock_mesh := _make_small_rock_mesh()

	var rng := RandomNumberGenerator.new()
	rng.seed = 202604

	# 3 depth layers getting progressively hazier and bluer with distance
	var layer_configs := [
		{
			"name": "near",
			"render_priority": -3,
			"haze": 0.08,
			"blue_shift": 0.0,
			"z_min": -8.2, "z_max": -4.6,
			"kelp_base": Color(0.018, 0.072, 0.056),
			"kelp_tip": Color(0.070, 0.245, 0.165),
			"grass_base": Color(0.020, 0.082, 0.058),
			"grass_tip": Color(0.082, 0.268, 0.168),
			"sponge_base": Color(0.072, 0.050, 0.055),
			"sponge_tip": Color(0.265, 0.175, 0.115),
			"rock_base": Color(0.020, 0.036, 0.052),
			"rock_tip": Color(0.075, 0.150, 0.188),
			"rim_col": Color(0.095, 0.275, 0.345),
			"clumps": [
				Vector2(-41.5, -6.2), Vector2(-37.5, -5.1), Vector2(-32.8, -6.6), Vector2(-28.2, -5.0),
				Vector2(-23.5, -6.8), Vector2(-18.5, -5.5), Vector2(-14.2, -6.0), Vector2(-10.2, -4.9),
				Vector2(9.2, -4.9), Vector2(11.8, -6.2), Vector2(14.6, -5.4),
			],
			"fronds_per_clump": 4,
			"grass_count": 36,
			"sponge_count": 24,
			"rock_count": 40,
		},
		{
			"name": "middle",
			"render_priority": -4,
			"haze": 0.44,
			"blue_shift": 0.36,
			"z_min": -17.5, "z_max": -12.4,
			"kelp_base": Color(0.014, 0.054, 0.068),
			"kelp_tip": Color(0.045, 0.172, 0.178),
			"grass_base": Color(0.015, 0.062, 0.072),
			"grass_tip": Color(0.052, 0.188, 0.182),
			"sponge_base": Color(0.048, 0.050, 0.072),
			"sponge_tip": Color(0.155, 0.132, 0.135),
			"rock_base": Color(0.018, 0.036, 0.060),
			"rock_tip": Color(0.055, 0.118, 0.172),
			"rim_col": Color(0.075, 0.235, 0.325),
			"clumps": [
				Vector2(-44.0, -13.5), Vector2(-38.0, -15.2), Vector2(-32.0, -13.2),
				# Framing & partially veiling the shipwreck (-22.5, -15.5)
				Vector2(-26.4, -13.1), Vector2(-24.0, -13.6), Vector2(-18.6, -13.2), Vector2(-16.4, -14.2),
				Vector2(-12.5, -13.8), Vector2(-8.8, -15.2),
				Vector2(8.6, -13.2), Vector2(11.4, -14.8), Vector2(14.4, -12.9), Vector2(17.2, -15.2),
				Vector2(-34.5, -16.6), Vector2(-28.0, -16.8), Vector2(-14.0, -16.5),
			],
			"fronds_per_clump": 4,
			"grass_count": 42,
			"sponge_count": 28,
			"rock_count": 46,
		},
		{
			"name": "far",
			"render_priority": -6,
			"haze": 0.76,
			"blue_shift": 0.70,
			"z_min": -29.0, "z_max": -22.2,
			"kelp_base": Color(0.010, 0.038, 0.068),
			"kelp_tip": Color(0.030, 0.115, 0.162),
			"grass_base": Color(0.012, 0.044, 0.072),
			"grass_tip": Color(0.035, 0.125, 0.168),
			"sponge_base": Color(0.030, 0.048, 0.080),
			"sponge_tip": Color(0.085, 0.112, 0.148),
			"rock_base": Color(0.014, 0.034, 0.065),
			"rock_tip": Color(0.040, 0.095, 0.155),
			"rim_col": Color(0.060, 0.205, 0.305),
			"clumps": [
				Vector2(-52.0, -23.0), Vector2(-46.0, -25.8), Vector2(-40.0, -22.8), Vector2(-35.0, -26.8),
				Vector2(-30.0, -23.5), Vector2(-25.0, -27.2), Vector2(-20.0, -24.0), Vector2(-15.0, -26.5),
				Vector2(-10.0, -22.8), Vector2(-5.5, -25.8), Vector2(0.0, -27.5), Vector2(5.5, -24.5),
				Vector2(10.0, -26.5), Vector2(14.0, -23.5), Vector2(17.5, -27.0),
				Vector2(-48.5, -28.2), Vector2(-37.5, -28.8), Vector2(-27.5, -28.5), Vector2(-17.5, -28.2),
				Vector2(-7.5, -28.8), Vector2(21.0, -26.5),
			],
			"fronds_per_clump": 4,
			"grass_count": 42,
			"sponge_count": 26,
			"rock_count": 44,
		},
	]

	for cfg in layer_configs:
		var layer_name: String = cfg["name"]
		var prio: int = int(cfg["render_priority"])
		var haze: float = float(cfg["haze"])
		var blue_shift: float = float(cfg["blue_shift"])
		var rim_col: Color = cfg["rim_col"]
		var clumps: Array = cfg["clumps"]
		var fpc: int = int(cfg["fronds_per_clump"])

		# --- 1. Kelp fronds (3 mesh variants, varied heights 2.0 to 8.0 m) ---
		var kelp_mat := _create_flora_material(
			prio, haze, blue_shift, 0.0,
			cfg["kelp_base"] as Color, cfg["kelp_tip"] as Color, rim_col, 1.0
		)
		var v_xf: Array[Array] = [[], [], []]
		var v_cd: Array[Array] = [[], [], []]
		for _vi in 3:
			var arr_x: Array[Transform3D] = []
			var arr_c: Array[Color] = []
			v_xf[_vi] = arr_x
			v_cd[_vi] = arr_c

		for c_pos in clumps:
			var cp: Vector2 = c_pos
			for f in fpc:
				var fx := cp.x + rng.randf_range(-1.35, 1.35)
				var fz := cp.y + rng.randf_range(-0.95, 0.95)
				if not _is_clear_of_obstacles(fx, fz, layer_name):
					continue
				var fy := _seabed_height(fx, fz) - 0.25

				# Varied heights from 2.0 to 8.0 m: mix of short understory, medium, and tall canopy fronds
				var band := f % 3
				var fh := 4.5
				if band == 0:
					fh = rng.randf_range(2.0, 3.6)
				elif band == 1:
					fh = rng.randf_range(3.6, 5.9)
				else:
					fh = rng.randf_range(5.9, 8.0)

				var h_norm := clampf((fh - 2.0) / 6.0, 0.0, 1.0)
				var fw := lerpf(0.82, 1.35, h_norm) * rng.randf_range(0.86, 1.18)
				var yaw := rng.randf_range(-0.62, 0.62)
				var tilt := rng.randf_range(-0.18, 0.18)
				var basis := Basis.from_euler(Vector3(0.0, yaw, tilt)).scaled(Vector3(fw, fh, fw))
				var variant_idx := rng.randi_range(0, 2)
				var sway_amp := lerpf(0.45, 1.15, h_norm) * rng.randf_range(0.85, 1.15)

				v_xf[variant_idx].append(Transform3D(basis, Vector3(fx, fy, fz)))
				v_cd[variant_idx].append(Color(
					rng.randf_range(0.0, TAU),
					rng.randf_range(0.78, 1.25),
					sway_amp,
					rng.randf()
				))

		for vi in 3:
			var xfs: Array[Transform3D] = v_xf[vi]
			var cds: Array[Color] = v_cd[vi]
			if xfs.size() > 0:
				var mmi := _create_flora_mmi(kelp_meshes[vi], kelp_mat, xfs, cds)
				_kelp_layers.append({"mmi": mmi, "mat": kelp_mat})

		# --- 2. Sea grass tufts ---
		var grass_mat := _create_flora_material(
			prio, haze, blue_shift, 1.0,
			cfg["grass_base"] as Color, cfg["grass_tip"] as Color, rim_col, 1.0
		)
		var g_xf: Array[Transform3D] = []
		var g_cd: Array[Color] = []
		var g_target: int = int(cfg["grass_count"])
		for gi in g_target:
			var gx := 0.0
			var gz := 0.0
			if gi < clumps.size():
				var cp2: Vector2 = clumps[gi]
				gx = cp2.x + rng.randf_range(-2.3, 2.3)
				gz = cp2.y + rng.randf_range(-1.2, 1.2)
			else:
				gx = rng.randf_range(-46.0, -9.0) if rng.randf() < 0.74 else rng.randf_range(8.8, 16.5)
				gz = rng.randf_range(float(cfg["z_min"]), float(cfg["z_max"]))
			if not _is_clear_of_obstacles(gx, gz, layer_name):
				continue
			var gy := _seabed_height(gx, gz) - 0.12
			var gh := rng.randf_range(0.90, 1.75)
			var gw := rng.randf_range(0.80, 1.45)
			var gyaw := rng.randf_range(0.0, TAU)
			var gbasis := Basis.from_euler(Vector3(0.0, gyaw, rng.randf_range(-0.12, 0.12))).scaled(Vector3(gw, gh, gw))
			g_xf.append(Transform3D(gbasis, Vector3(gx, gy, gz)))
			g_cd.append(Color(
				rng.randf_range(0.0, TAU),
				rng.randf_range(0.85, 1.35),
				rng.randf_range(0.28, 0.44),
				rng.randf()
			))
		if g_xf.size() > 0:
			_create_flora_mmi(seagrass_mesh, grass_mat, g_xf, g_cd)

		# --- 3. Round sponges ---
		var sponge_mat := _create_flora_material(
			prio, haze, blue_shift, 2.0,
			cfg["sponge_base"] as Color, cfg["sponge_tip"] as Color, rim_col, 0.0
		)
		var s_xf: Array[Transform3D] = []
		var s_cd: Array[Color] = []
		var s_target: int = int(cfg["sponge_count"])
		for si in s_target:
			var sx_pos := 0.0
			var sz_pos := 0.0
			if si < clumps.size() and rng.randf() < 0.65:
				var cp3: Vector2 = clumps[si]
				sx_pos = cp3.x + rng.randf_range(-2.6, 2.6)
				sz_pos = cp3.y + rng.randf_range(-1.4, 1.4)
			else:
				sx_pos = rng.randf_range(-46.0, -9.0) if rng.randf() < 0.74 else rng.randf_range(8.8, 16.5)
				sz_pos = rng.randf_range(float(cfg["z_min"]), float(cfg["z_max"]))
			if not _is_clear_of_obstacles(sx_pos, sz_pos, layer_name):
				continue
			var sy_pos := _seabed_height(sx_pos, sz_pos) - 0.14
			var sc_xz := rng.randf_range(0.78, 1.48)
			var sc_y := sc_xz * rng.randf_range(0.82, 1.15)
			var s_rot := Vector3(rng.randf_range(-0.14, 0.14), rng.randf_range(0.0, TAU), rng.randf_range(-0.14, 0.14))
			var s_basis := Basis.from_euler(s_rot).scaled(Vector3(sc_xz, sc_y, sc_xz))
			s_xf.append(Transform3D(s_basis, Vector3(sx_pos, sy_pos, sz_pos)))
			s_cd.append(Color(0.0, 1.0, 0.0, rng.randf()))
		if s_xf.size() > 0:
			_create_flora_mmi(sponge_mesh, sponge_mat, s_xf, s_cd)

		# --- 4. Small rocks on the seabed ---
		var rock_mat := _create_flora_material(
			prio, haze, blue_shift, 3.0,
			cfg["rock_base"] as Color, cfg["rock_tip"] as Color, rim_col, 0.0
		)
		var r_xf: Array[Transform3D] = []
		var r_cd: Array[Color] = []
		var r_target: int = int(cfg["rock_count"])
		for ri in r_target:
			var rx := 0.0
			var rz := 0.0
			if ri < clumps.size() and rng.randf() < 0.55:
				var cp4: Vector2 = clumps[ri]
				rx = cp4.x + rng.randf_range(-2.4, 2.4)
				rz = cp4.y + rng.randf_range(-1.4, 1.4)
			else:
				rx = rng.randf_range(-48.0, -9.0) if rng.randf() < 0.72 else rng.randf_range(8.8, 16.5)
				rz = rng.randf_range(float(cfg["z_min"]), float(cfg["z_max"]))
			if not _is_clear_of_obstacles(rx, rz, layer_name):
				continue
			var ry := _seabed_height(rx, rz) - 0.12
			var rsx := rng.randf_range(0.48, 1.18)
			var rsy := rng.randf_range(0.35, 0.80)
			var rsz := rng.randf_range(0.48, 1.05)
			var r_rot := Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0.0, TAU), rng.randf_range(-0.18, 0.18))
			var r_basis := Basis.from_euler(r_rot).scaled(Vector3(rsx, rsy, rsz))
			r_xf.append(Transform3D(r_basis, Vector3(rx, ry, rz)))
			r_cd.append(Color(0.0, 1.0, 0.0, rng.randf()))
		if r_xf.size() > 0:
			_create_flora_mmi(small_rock_mesh, rock_mat, r_xf, r_cd)


func _build_leviathan() -> void:
	# Massive ~32m long abyssal creature silhouette oriented along +X (head +16, tail -16)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Profile stations: [x, half_height, half_width, y_center_offset]
	var profile := [
		[16.0,  0.35, 0.30, -0.35],
		[14.2,  1.55, 0.90, -0.10],
		[11.0,  2.45, 1.35,  0.10],
		[6.5,   2.85, 1.45,  0.15],
		[1.5,   2.40, 1.25,  0.08],
		[-3.8,  1.70, 0.90,  0.0],
		[-8.8,  1.05, 0.55, -0.05],
		[-13.0, 0.60, 0.30, -0.05],
		[-16.2, 3.65, 0.15,  0.10], # huge sweeping tail fluke!
	]

	var body_dark := Color(0.004, 0.008, 0.015)
	var body_dorsal := Color(0.010, 0.022, 0.036)

	for i in profile.size() - 1:
		var a: Array = profile[i]
		var b: Array = profile[i + 1]
		var xa: float = a[0]; var hha: float = a[1]; var hwa: float = a[2]; var yca: float = a[3]
		var xb: float = b[0]; var hhb: float = b[1]; var hwb: float = b[2]; var ycb: float = b[3]
		var uva := clampf((16.0 - xa) / 32.2, 0.0, 1.0)
		var uvb := clampf((16.0 - xb) / 32.2, 0.0, 1.0)

		# Side-view silhouette extruded with thickness in Z
		var top_a := Vector3(xa, yca + hha, 0.0)
		var top_b := Vector3(xb, ycb + hhb, 0.0)
		var bot_a := Vector3(xa, yca - hha, 0.0)
		var bot_b := Vector3(xb, ycb - hhb, 0.0)
		var front_a := Vector3(xa, yca, hwa)
		var front_b := Vector3(xb, ycb, hwb)
		var back_a := Vector3(xa, yca, -hwa)
		var back_b := Vector3(xb, ycb, -hwb)

		# Upper front & lower front
		st.set_uv(Vector2(uva, 0.0)); st.set_color(body_dorsal); st.add_vertex(top_a)
		st.set_uv(Vector2(uvb, 0.0)); st.set_color(body_dorsal); st.add_vertex(top_b)
		st.set_uv(Vector2(uvb, 0.5)); st.set_color(body_dark); st.add_vertex(front_b)
		st.set_uv(Vector2(uva, 0.0)); st.set_color(body_dorsal); st.add_vertex(top_a)
		st.set_uv(Vector2(uvb, 0.5)); st.set_color(body_dark); st.add_vertex(front_b)
		st.set_uv(Vector2(uva, 0.5)); st.set_color(body_dark); st.add_vertex(front_a)

		st.set_uv(Vector2(uva, 0.5)); st.set_color(body_dark); st.add_vertex(front_a)
		st.set_uv(Vector2(uvb, 0.5)); st.set_color(body_dark); st.add_vertex(front_b)
		st.set_uv(Vector2(uvb, 1.0)); st.set_color(body_dark); st.add_vertex(bot_b)
		st.set_uv(Vector2(uva, 0.5)); st.set_color(body_dark); st.add_vertex(front_a)
		st.set_uv(Vector2(uvb, 1.0)); st.set_color(body_dark); st.add_vertex(bot_b)
		st.set_uv(Vector2(uva, 1.0)); st.set_color(body_dark); st.add_vertex(bot_a)

		# Back faces
		st.set_uv(Vector2(uva, 0.0)); st.set_color(body_dorsal); st.add_vertex(top_a)
		st.set_uv(Vector2(uvb, 0.5)); st.set_color(body_dark); st.add_vertex(back_b)
		st.set_uv(Vector2(uvb, 0.0)); st.set_color(body_dorsal); st.add_vertex(top_b)
		st.set_uv(Vector2(uva, 0.0)); st.set_color(body_dorsal); st.add_vertex(top_a)
		st.set_uv(Vector2(uva, 0.5)); st.set_color(body_dark); st.add_vertex(back_a)
		st.set_uv(Vector2(uvb, 0.5)); st.set_color(body_dark); st.add_vertex(back_b)

		st.set_uv(Vector2(uva, 0.5)); st.set_color(body_dark); st.add_vertex(back_a)
		st.set_uv(Vector2(uvb, 1.0)); st.set_color(body_dark); st.add_vertex(bot_b)
		st.set_uv(Vector2(uvb, 0.5)); st.set_color(body_dark); st.add_vertex(back_b)
		st.set_uv(Vector2(uva, 0.5)); st.set_color(body_dark); st.add_vertex(back_a)
		st.set_uv(Vector2(uva, 1.0)); st.set_color(body_dark); st.add_vertex(bot_a)
		st.set_uv(Vector2(uvb, 1.0)); st.set_color(body_dark); st.add_vertex(bot_b)

	# Swept dorsal fin (+3.5 to -2.5)
	st.set_uv(Vector2(0.38, 0.0)); st.set_color(body_dorsal); st.add_vertex(Vector3(3.8, 2.55, 0.0))
	st.set_uv(Vector2(0.56, 0.0)); st.set_color(body_dorsal); st.add_vertex(Vector3(-2.6, 5.15, 0.0))
	st.set_uv(Vector2(0.54, 0.0)); st.set_color(body_dark); st.add_vertex(Vector3(-1.4, 1.85, 0.0))

	# Sweeping long pectoral flipper (+6.8 to +1.0)
	st.set_uv(Vector2(0.28, 0.5)); st.set_color(body_dark); st.add_vertex(Vector3(7.2, -1.5, 1.05))
	st.set_uv(Vector2(0.42, 1.0)); st.set_color(body_dark); st.add_vertex(Vector3(1.2, -5.2, 1.55))
	st.set_uv(Vector2(0.38, 0.7)); st.set_color(body_dark); st.add_vertex(Vector3(4.2, -2.0, 1.15))

	st.generate_normals()

	_leviathan_mat = ShaderMaterial.new()
	_leviathan_mat.shader = _silhouette_shader
	_leviathan_mat.set_shader_parameter("side_t", 0.0)
	_leviathan_mat.set_shader_parameter("base_color", Color(0.002, 0.005, 0.011))
	_leviathan_mat.set_shader_parameter("rim_color", Color(0.018, 0.060, 0.095))
	_leviathan_mat.set_shader_parameter("base_haze_min", 0.72)
	_leviathan_mat.set_shader_parameter("base_haze_max", 0.82)
	_leviathan_mat.set_shader_parameter("haze_z_start", 10.0)
	_leviathan_mat.set_shader_parameter("haze_z_end", 44.0)
	_leviathan_mat.set_shader_parameter("top_rim_strength", 0.08)
	_leviathan_mat.set_shader_parameter("swim_amp", 1.35)
	_leviathan_mat.set_shader_parameter("swim_freq", 1.05)
	_leviathan_mat.render_priority = -9

	_leviathan_mesh = MeshInstance3D.new()
	_leviathan_mesh.mesh = st.commit()
	_leviathan_mesh.material_override = _leviathan_mat
	_leviathan_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leviathan_mesh.visible = false
	add_child(_leviathan_mesh)


func _update_leviathan(delta: float) -> void:
	if not _leviathan_mesh or not _leviathan_mat:
		return

	if not _leviathan_active:
		if _in_gameplay and _side_t > 0.1:
			_leviathan_timer -= delta
			if _leviathan_timer <= 0.0:
				_start_leviathan_pass()
		return

	_leviathan_x += _leviathan_dir * _leviathan_speed * delta
	var edge_fade := 1.0 - smoothstep_f(68.0, 88.0, absf(_leviathan_x))
	_leviathan_mat.set_shader_parameter("local_alpha", edge_fade)
	_leviathan_mesh.position = Vector3(_leviathan_x, _leviathan_y + sin(_time * 0.35) * 0.65, _leviathan_z)
	_leviathan_mesh.visible = _side_t > 0.01

	if (_leviathan_dir > 0.0 and _leviathan_x > 90.0) or (_leviathan_dir < 0.0 and _leviathan_x < -90.0):
		_leviathan_active = false
		_leviathan_mesh.visible = false
		_leviathan_timer = randf_range(40.0, 60.0)


func _start_leviathan_pass() -> void:
	_leviathan_active = true
	_leviathan_dir = 1.0 if randf() < 0.5 else -1.0
	_leviathan_x = -_leviathan_dir * 86.0
	_leviathan_y = randf_range(-19.5, -13.8)
	_leviathan_z = randf_range(-40.5, -36.0)
	_leviathan_speed = randf_range(7.0, 8.6)
	_leviathan_mesh.scale = Vector3(_leviathan_dir, 1.0, 1.0)
	_leviathan_mesh.position = Vector3(_leviathan_x, _leviathan_y, _leviathan_z)
	_leviathan_mat.set_shader_parameter("local_alpha", 0.0)
	_leviathan_mesh.visible = _side_t > 0.01


func _make_unit_shaft_trapezoid() -> ArrayMesh:
	var ht := 0.5
	var hb := 1.25
	var verts := PackedVector3Array([
		Vector3(-ht, 0.0, 0.0),
		Vector3(ht, 0.0, 0.0),
		Vector3(hb, -1.0, 0.0),
		Vector3(-hb, -1.0, 0.0),
	])
	var uvs := PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0),
	])
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _build_light_shafts() -> void:
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = load("res://shaders/underwater_light_shaft.gdshader")
	_shaft_mat.set_shader_parameter("side_t", 0.0)
	_shaft_mat.render_priority = -1

	_shaft_mm = MultiMesh.new()
	_shaft_mm.transform_format = MultiMesh.TRANSFORM_3D
	_shaft_mm.use_colors = false
	_shaft_mm.use_custom_data = true
	_shaft_mm.instance_count = SHAFT_COUNT
	_shaft_mm.visible_instance_count = SHAFT_COUNT
	_shaft_mm.mesh = _make_unit_shaft_trapezoid()
	_shaft_mm.mesh.surface_set_material(0, _shaft_mat)

	var configs := [
		{"x": -35.0, "z": -13.0, "w": 2.4, "len": 24.0, "slant": 0.24, "alpha": 0.13},
		{"x": -27.5, "z": -8.5,  "w": 2.6, "len": 25.5, "slant": 0.21, "alpha": 0.16},
		{"x": -19.5, "z": -16.0, "w": 3.0, "len": 27.0, "slant": 0.25, "alpha": 0.15},
		{"x": -12.5, "z": -9.5,  "w": 2.2, "len": 23.0, "slant": 0.22, "alpha": 0.15},
		{"x": -6.8,  "z": -14.0, "w": 2.5, "len": 24.5, "slant": 0.23, "alpha": 0.13},
		{"x": 8.0,   "z": -9.0,  "w": 2.3, "len": 23.5, "slant": 0.21, "alpha": 0.15},
		{"x": 14.5,  "z": -7.5,  "w": 2.7, "len": 25.0, "slant": 0.23, "alpha": 0.16},
		{"x": 22.0,  "z": -14.5, "w": 2.9, "len": 26.5, "slant": 0.20, "alpha": 0.14},
		{"x": 29.5,  "z": -10.0, "w": 2.4, "len": 24.0, "slant": 0.24, "alpha": 0.13},
		{"x": 36.5,  "z": -18.0, "w": 3.1, "len": 27.0, "slant": 0.22, "alpha": 0.11},
	]

	for i in SHAFT_COUNT:
		var cfg: Dictionary = configs[i]
		var basis := Basis.from_euler(Vector3(0.0, 0.0, float(cfg["slant"]))).scaled(Vector3(float(cfg["w"]), float(cfg["len"]), 1.0))
		_shaft_mm.set_instance_transform(i, Transform3D(basis, Vector3(float(cfg["x"]), 0.02, float(cfg["z"]))))
		_shaft_mm.set_instance_custom_data(i, Color(
			float(i) * 1.17,
			0.38 + 0.14 * float(i % 3),
			0.038 + 0.015 * absf(sin(float(i) * 1.9)),
			float(cfg["alpha"])
		))

	_shaft_mmi = MultiMeshInstance3D.new()
	_shaft_mmi.multimesh = _shaft_mm
	_shaft_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft_mmi.custom_aabb = AABB(Vector3(-60.0, -32.0, -30.0), Vector3(120.0, 34.0, 32.0))
	_shaft_mmi.visible = false
	add_child(_shaft_mmi)


func _build_surface_shimmer() -> void:
	_shimmer_mat = ShaderMaterial.new()
	_shimmer_mat.shader = load("res://shaders/underwater_shimmer.gdshader")
	_shimmer_mat.render_priority = 1

	_shimmer_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(104.0, 1.85)
	plane.subdivide_width = 1
	plane.subdivide_depth = 1
	_shimmer_mesh.mesh = plane
	_shimmer_mesh.material_override = _shimmer_mat
	_shimmer_mesh.rotation.x = PI * 0.5
	_shimmer_mesh.position = Vector3(0.0, -0.90, -0.25)
	_shimmer_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shimmer_mesh)


func _build_marine_snow() -> void:
	_snow_mm = MultiMesh.new()
	_snow_mm.transform_format = MultiMesh.TRANSFORM_3D
	_snow_mm.use_colors = true
	_snow_mm.instance_count = SNOW_COUNT
	_snow_mm.visible_instance_count = SNOW_COUNT

	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	_snow_mm.mesh = q

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.58))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 24
	tex.height = 24

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	mat.render_priority = 1
	_snow_mm.mesh.surface_set_material(0, mat)

	_snow_mmi = MultiMeshInstance3D.new()
	_snow_mmi.multimesh = _snow_mm
	_snow_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snow_mmi.custom_aabb = AABB(Vector3(-55.0, -32.0, -30.0), Vector3(110.0, 34.0, 36.0))
	add_child(_snow_mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261119
	for i in SNOW_COUNT:
		var sx := rng.randf_range(-42.0, 42.0)
		var sy := rng.randf_range(-25.0, -0.3)
		var sz := rng.randf_range(-22.0, 2.5)
		if absf(sx) < 5.5 and sz > -4.5:
			sx += 6.5 if sx >= 0.0 else -6.5
		var col := Color(0.84, 0.92, 0.96).lerp(Color(0.68, 0.84, 0.92), clampf((-sz) / 22.0, 0.0, 1.0))
		_snow_data.append({
			"x": sx,
			"y": sy,
			"z": sz,
			"speed": rng.randf_range(0.22, 0.52),
			"size": rng.randf_range(0.09, 0.18),
			"freq": rng.randf_range(0.45, 1.05),
			"amp": rng.randf_range(0.22, 0.58),
			"phase": rng.randf_range(0.0, TAU),
			"alpha": rng.randf_range(0.42, 0.78),
			"color": col,
		})


func _update_marine_snow(delta: float) -> void:
	for i in _snow_data.size():
		var sp := _snow_data[i]
		var y: float = float(sp["y"]) - float(sp["speed"]) * delta
		if y < -25.0:
			y = -0.25 - fmod(-25.0 - y, 1.0)
		sp["y"] = y

		var phase: float = float(sp["phase"])
		var freq: float = float(sp["freq"])
		var amp: float = float(sp["amp"])
		var x: float = float(sp["x"]) + sin(_time * freq + phase) * amp
		var z: float = float(sp["z"]) + cos(_time * freq * 0.72 + phase) * (amp * 0.4)

		var size: float = float(sp["size"])
		var basis := Basis.IDENTITY.scaled(Vector3.ONE * size)
		_snow_mm.set_instance_transform(i, Transform3D(basis, Vector3(x, y, z)))

		var bottom_fade := smoothstep_f(-25.0, -21.5, y)
		var top_fade := 1.0 - smoothstep_f(-1.2, -0.25, y)
		var twinkle := 0.76 + 0.24 * sin(_time * 1.6 + phase * 2.1)
		var c: Color = sp["color"]
		c.a = float(sp["alpha"]) * bottom_fade * top_fade * twinkle * _side_t
		_snow_mm.set_instance_color(i, c)


func _make_bubble_texture() -> ImageTexture:
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(sz * 0.5 - 0.5, sz * 0.5 - 0.5)
	var max_r := sz * 0.44
	for py in sz:
		for px in sz:
			var p := Vector2(px, py)
			var d := p.distance_to(center) / max_r
			if d > 1.05:
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 0.0))
				continue
			# Hollow rim + subtle interior + upper-left specular dot
			var rim := exp(-pow((d - 0.84) / 0.14, 2.0)) * 0.90
			var fill := clampf(1.0 - d, 0.0, 1.0) * 0.16
			var glint_d := p.distance_to(center + Vector2(-max_r * 0.34, -max_r * 0.34)) / (max_r * 0.28)
			var glint := exp(-glint_d * glint_d) * 0.95
			var edge_clip := 1.0 - smoothstep_f(0.88, 1.05, d)
			var a := clampf((rim + fill + glint) * edge_clip, 0.0, 1.0)
			img.set_pixel(px, py, Color(0.88, 0.97, 1.0, a))
	return ImageTexture.create_from_image(img)


func _build_bubble_trails() -> void:
	_bubble_mm = MultiMesh.new()
	_bubble_mm.transform_format = MultiMesh.TRANSFORM_3D
	_bubble_mm.use_colors = true
	_bubble_mm.instance_count = BUBBLE_COUNT
	_bubble_mm.visible_instance_count = BUBBLE_COUNT

	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	_bubble_mm.mesh = q

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	_bubble_tex = _make_bubble_texture()
	mat.albedo_texture = _bubble_tex
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	mat.render_priority = 2
	_bubble_mm.mesh.surface_set_material(0, mat)

	_bubble_mmi = MultiMeshInstance3D.new()
	_bubble_mmi.multimesh = _bubble_mm
	_bubble_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble_mmi.custom_aabb = AABB(Vector3(-55.0, -34.0, -30.0), Vector3(110.0, 36.0, 34.0))
	add_child(_bubble_mmi)

	var vents := [
		Vector2(-35.5, -7.0), Vector2(-28.5, -5.2), Vector2(-22.0, -14.8),
		Vector2(-18.2, -13.2), Vector2(-13.8, -6.5), Vector2(-9.5, -5.0),
		Vector2(8.8, -5.2), Vector2(12.2, -8.0), Vector2(15.2, -6.4),
		Vector2(18.5, -11.5), Vector2(-25.5, -18.0), Vector2(10.5, -15.5),
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 88412
	for t_idx in BUBBLE_TRAIL_COUNT:
		var vxz: Vector2 = vents[t_idx]
		var start_y := _seabed_height(vxz.x, vxz.y) + 0.35
		var trail_speed := rng.randf_range(1.45, 2.25)
		for b in BUBBLES_PER_TRAIL:
			var frac := float(b) / float(BUBBLES_PER_TRAIL)
			var y := lerpf(start_y, -0.25, frac)
			_bubbles.append({
				"vx": vxz.x + rng.randf_range(-0.22, 0.22),
				"vz": vxz.y + rng.randf_range(-0.18, 0.18),
				"start_y": start_y,
				"y": y,
				"speed": trail_speed * rng.randf_range(0.92, 1.08),
				"size": rng.randf_range(0.14, 0.28),
				"phase": rng.randf_range(0.0, TAU),
				"alpha": rng.randf_range(0.55, 0.88),
			})


func _update_bubble_trails(delta: float) -> void:
	for i in _bubbles.size():
		var b := _bubbles[i]
		var start_y: float = float(b["start_y"])
		var y: float = float(b["y"]) + float(b["speed"]) * delta
		if y > -0.22:
			y = start_y + fmod(y + 0.22, 1.2)
		b["y"] = y

		var rise_t := clampf((y - start_y) / maxf(1.0, -0.22 - start_y), 0.0, 1.0)
		var phase: float = float(b["phase"])
		var wobble := 0.10 + 0.20 * rise_t
		var x: float = float(b["vx"]) + sin(_time * 3.1 + phase + y * 0.45) * wobble
		var z: float = float(b["vz"]) + cos(_time * 2.5 + phase) * (wobble * 0.45)

		var size: float = float(b["size"]) * lerpf(0.72, 1.28, rise_t)
		_bubble_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(x, y, z)))

		var fade_in := smoothstep_f(0.0, 0.08, rise_t)
		var fade_out := 1.0 - smoothstep_f(0.88, 1.0, rise_t)
		var a := float(b["alpha"]) * fade_in * fade_out * _side_t
		_bubble_mm.set_instance_color(i, Color(0.82, 0.96, 1.0, a))


func _build_disturbance_particles() -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.42, Color(1.0, 1.0, 1.0, 0.48))
	var silt_tex := GradientTexture2D.new()
	silt_tex.gradient = grad
	silt_tex.fill = GradientTexture2D.FILL_RADIAL
	silt_tex.fill_from = Vector2(0.5, 0.5)
	silt_tex.fill_to = Vector2(0.5, 0.0)
	silt_tex.width = 32
	silt_tex.height = 32

	_sediment_mm = MultiMesh.new()
	_sediment_mm.transform_format = MultiMesh.TRANSFORM_3D
	_sediment_mm.use_colors = true
	_sediment_mm.instance_count = MAX_SEDIMENT
	_sediment_mm.visible_instance_count = 0
	var sq := QuadMesh.new()
	sq.size = Vector2(1.0, 1.0)
	_sediment_mm.mesh = sq

	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.billboard_keep_scale = true
	smat.albedo_texture = silt_tex
	smat.vertex_color_use_as_albedo = true
	smat.disable_fog = true
	smat.render_priority = 2
	_sediment_mm.mesh.surface_set_material(0, smat)

	_sediment_mmi = MultiMeshInstance3D.new()
	_sediment_mmi.multimesh = _sediment_mm
	_sediment_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sediment_mmi.custom_aabb = AABB(Vector3(-60.0, -35.0, -35.0), Vector3(120.0, 38.0, 40.0))
	_sediment_mmi.visible = false
	add_child(_sediment_mmi)

	for i in MAX_SEDIMENT:
		_sediment_data.append({"active": false})

	_wake_bubble_mm = MultiMesh.new()
	_wake_bubble_mm.transform_format = MultiMesh.TRANSFORM_3D
	_wake_bubble_mm.use_colors = true
	_wake_bubble_mm.instance_count = MAX_WAKE_BUBBLES
	_wake_bubble_mm.visible_instance_count = 0
	var bq := QuadMesh.new()
	bq.size = Vector2(1.0, 1.0)
	_wake_bubble_mm.mesh = bq

	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bmat.billboard_keep_scale = true
	bmat.albedo_texture = _bubble_tex if _bubble_tex != null else _make_bubble_texture()
	bmat.vertex_color_use_as_albedo = true
	bmat.disable_fog = true
	bmat.render_priority = 3
	_wake_bubble_mm.mesh.surface_set_material(0, bmat)

	_wake_bubble_mmi = MultiMeshInstance3D.new()
	_wake_bubble_mmi.multimesh = _wake_bubble_mm
	_wake_bubble_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake_bubble_mmi.custom_aabb = AABB(Vector3(-60.0, -35.0, -35.0), Vector3(120.0, 38.0, 40.0))
	_wake_bubble_mmi.visible = false
	add_child(_wake_bubble_mmi)

	for i in MAX_WAKE_BUBBLES:
		_wake_bubble_data.append({"active": false})


func _spawn_sediment_puff(pos: Vector3, vel: Vector3, start_sz: float, end_sz: float, max_life: float, alpha: float) -> void:
	if _sediment_data.is_empty():
		return
	var slot := _sediment_idx
	_sediment_idx = (_sediment_idx + 1) % MAX_SEDIMENT
	_sediment_data[slot] = {
		"active": true,
		"pos": pos,
		"vel": vel,
		"age": 0.0,
		"max_life": max_life,
		"start_sz": start_sz,
		"end_sz": end_sz,
		"alpha": alpha,
		"phase": randf_range(0.0, TAU),
		"swirl_dir": 1.0 if randf() < 0.5 else -1.0,
	}


func _spawn_wake_bubble(pos: Vector3, vel: Vector3, size: float, max_life: float, alpha: float) -> void:
	if _wake_bubble_data.is_empty():
		return
	var slot := _wake_bubble_idx
	_wake_bubble_idx = (_wake_bubble_idx + 1) % MAX_WAKE_BUBBLES
	_wake_bubble_data[slot] = {
		"active": true,
		"pos": pos,
		"vel": vel,
		"age": 0.0,
		"max_life": max_life,
		"size": size,
		"alpha": alpha,
		"phase": randf_range(0.0, TAU),
	}


func update_creature_disturbances(delta: float, lurkers: Array[Dictionary], repulsors: Array[Vector4]) -> void:
	var r_count := mini(repulsors.size(), 8)
	var rep_arr: Array[Vector4] = []
	for i in r_count:
		rep_arr.append(repulsors[i])
	while rep_arr.size() < 8:
		rep_arr.append(Vector4.ZERO)

	for mat in _flora_mats:
		var pk: Variant = mat.get_shader_parameter("prop_kind")
		if pk == null or float(pk) < 1.5:
			mat.set_shader_parameter("repulsor_count", r_count)
			mat.set_shader_parameter("repulsor_pos_rad", rep_arr)

	if _side_t <= 0.05 or lurkers.is_empty():
		return

	_disturb_emit_accum += delta
	if _disturb_emit_accum < 0.065:
		return
	_disturb_emit_accum = 0.0

	for linfo in lurkers:
		var pos: Vector3 = linfo["pos"]
		var vel: Vector3 = linfo["vel"]
		var spd := vel.length()
		var fwd := vel.normalized() if spd > 0.05 else Vector3.UP
		var seabed_y := _seabed_height(pos.x, pos.z)
		var clearance := pos.y - seabed_y
		var near_bed := clampf(1.0 - (clearance - 1.5) / 10.0, 0.0, 1.0)
		var move_t := clampf(spd / 2.0, 0.35, 1.4)

		# Swirls of sediment kicked up around and behind the heavy underwater creature
		var puff_n := 3 if near_bed > 0.25 else 2
		for _p in puff_n:
			var jitter := Vector3(randf_range(-2.6, 2.6), randf_range(-2.2, 1.0), randf_range(-1.8, 1.8))
			var base_y := pos.y - 1.4 if near_bed < 0.40 else lerpf(pos.y - 1.4, seabed_y + 0.65, 0.52)
			var spos := Vector3(pos.x, base_y, pos.z) - fwd * randf_range(0.4, 3.6) + jitter
			var svel := Vector3(randf_range(-0.75, 0.75), randf_range(0.22, 0.78), randf_range(-0.55, 0.55)) - vel * 0.25
			var start_sz := randf_range(1.6, 2.8)
			var end_sz := start_sz + randf_range(2.6, 4.4)
			var puff_a := lerpf(0.32, 0.58, maxf(near_bed, move_t * 0.55))
			_spawn_sediment_puff(spos, svel, start_sz, end_sz, randf_range(1.5, 2.5), puff_a)

		# Rising bubbles torn off by heavy body wake
		for _b in 2:
			var bpos := pos - fwd * randf_range(0.2, 3.0) + Vector3(randf_range(-2.2, 2.2), randf_range(-1.2, 1.4), randf_range(-1.4, 1.4))
			var bvel := Vector3(randf_range(-0.4, 0.4), randf_range(1.8, 3.2), randf_range(-0.3, 0.3)) + vel * 0.12
			_spawn_wake_bubble(bpos, bvel, randf_range(0.20, 0.40), randf_range(1.4, 2.6), randf_range(0.72, 0.96))


func _update_disturbance_particles(delta: float) -> void:
	if _sediment_mm and _sediment_mmi:
		var vis_s := 0
		for sp in _sediment_data:
			if not sp["active"]:
				continue
			var age := float(sp["age"]) + delta
			var max_life := float(sp["max_life"])
			if age >= max_life:
				sp["active"] = false
				continue
			sp["age"] = age
			var t := age / max_life
			var vel: Vector3 = sp["vel"]
			var phase := float(sp["phase"])
			var sdir := float(sp["swirl_dir"])
			var swirl := Vector3(cos(_time * 2.2 + phase) * 0.65 * sdir, sin(_time * 1.7 + phase) * 0.22, sin(_time * 2.0 + phase) * 0.40)
			var pos: Vector3 = (sp["pos"] as Vector3) + (vel + swirl) * delta
			vel *= maxf(0.0, 1.0 - delta * 0.85)
			sp["vel"] = vel
			sp["pos"] = pos

			var sz := lerpf(float(sp["start_sz"]), float(sp["end_sz"]), smoothstep_f(0.0, 1.0, t))
			_sediment_mm.set_instance_transform(vis_s, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sz), pos))
			var env := smoothstep_f(0.0, 0.16, t) * (1.0 - smoothstep_f(0.45, 1.0, t))
			var a := float(sp["alpha"]) * env * _side_t
			var silt_col := Color(0.24, 0.46, 0.52).lerp(Color(0.14, 0.28, 0.34), _threat_dim * 0.40)
			silt_col.a = a
			_sediment_mm.set_instance_color(vis_s, silt_col)
			vis_s += 1
		_sediment_mm.visible_instance_count = vis_s

	if _wake_bubble_mm and _wake_bubble_mmi:
		var vis_b := 0
		for bp in _wake_bubble_data:
			if not bp["active"]:
				continue
			var age := float(bp["age"]) + delta
			var max_life := float(bp["max_life"])
			var pos: Vector3 = bp["pos"]
			if age >= max_life or pos.y > -0.18:
				bp["active"] = false
				continue
			bp["age"] = age
			var t := age / max_life
			var vel: Vector3 = bp["vel"]
			var phase := float(bp["phase"])
			var wobble := Vector3(sin(_time * 4.2 + phase) * 0.35, 0.0, cos(_time * 3.4 + phase) * 0.24)
			pos += (vel + wobble) * delta
			vel.x *= maxf(0.0, 1.0 - delta * 1.4)
			vel.z *= maxf(0.0, 1.0 - delta * 1.4)
			bp["vel"] = vel
			bp["pos"] = pos

			var sz := float(bp["size"]) * lerpf(0.75, 1.32, t)
			_wake_bubble_mm.set_instance_transform(vis_b, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sz), pos))
			var env := smoothstep_f(0.0, 0.10, t) * (1.0 - smoothstep_f(0.80, 1.0, t))
			var a := float(bp["alpha"]) * env * _side_t
			_wake_bubble_mm.set_instance_color(vis_b, Color(0.84, 0.97, 1.0, a))
			vis_b += 1
		_wake_bubble_mm.visible_instance_count = vis_b


func _make_fish_mesh() -> ArrayMesh:
	# Sleek silver fish oriented along +X (nose +0.55, forked tail -0.68)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var nose := Vector3(0.55, 0.0, 0.0)
	var top_f := Vector3(0.18, 0.14, 0.0)
	var bot_f := Vector3(0.18, -0.12, 0.0)
	var mid_l := Vector3(0.12, 0.0, 0.065)
	var mid_r := Vector3(0.12, 0.0, -0.065)

	var rear_t := Vector3(-0.34, 0.055, 0.0)
	var rear_b := Vector3(-0.34, -0.055, 0.0)

	var tail_top := Vector3(-0.68, 0.17, 0.0)
	var tail_mid := Vector3(-0.52, 0.0, 0.0)
	var tail_bot := Vector3(-0.68, -0.17, 0.0)

	var dorsal_col := Color(0.24, 0.39, 0.52)
	var flank_col := Color(0.78, 0.90, 0.96)
	var belly_col := Color(0.92, 0.97, 1.0)

	# Nose to mid-body
	st.set_color(flank_col); st.add_vertex(nose)
	st.set_color(dorsal_col); st.add_vertex(top_f)
	st.set_color(flank_col); st.add_vertex(mid_l)

	st.set_color(flank_col); st.add_vertex(nose)
	st.set_color(flank_col); st.add_vertex(mid_l)
	st.set_color(belly_col); st.add_vertex(bot_f)

	st.set_color(flank_col); st.add_vertex(nose)
	st.set_color(flank_col); st.add_vertex(mid_r)
	st.set_color(dorsal_col); st.add_vertex(top_f)

	st.set_color(flank_col); st.add_vertex(nose)
	st.set_color(belly_col); st.add_vertex(bot_f)
	st.set_color(flank_col); st.add_vertex(mid_r)

	# Mid-body to tail peduncle
	st.set_color(dorsal_col); st.add_vertex(top_f)
	st.set_color(dorsal_col); st.add_vertex(rear_t)
	st.set_color(flank_col); st.add_vertex(mid_l)

	st.set_color(flank_col); st.add_vertex(mid_l)
	st.set_color(dorsal_col); st.add_vertex(rear_t)
	st.set_color(belly_col); st.add_vertex(rear_b)

	st.set_color(flank_col); st.add_vertex(mid_l)
	st.set_color(belly_col); st.add_vertex(rear_b)
	st.set_color(belly_col); st.add_vertex(bot_f)

	st.set_color(dorsal_col); st.add_vertex(top_f)
	st.set_color(flank_col); st.add_vertex(mid_r)
	st.set_color(dorsal_col); st.add_vertex(rear_t)

	st.set_color(flank_col); st.add_vertex(mid_r)
	st.set_color(belly_col); st.add_vertex(rear_b)
	st.set_color(dorsal_col); st.add_vertex(rear_t)

	st.set_color(flank_col); st.add_vertex(mid_r)
	st.set_color(belly_col); st.add_vertex(bot_f)
	st.set_color(belly_col); st.add_vertex(rear_b)

	# Forked tail fin
	st.set_color(dorsal_col); st.add_vertex(rear_t)
	st.set_color(flank_col); st.add_vertex(tail_top)
	st.set_color(flank_col); st.add_vertex(tail_mid)

	st.set_color(flank_col); st.add_vertex(rear_t)
	st.set_color(flank_col); st.add_vertex(tail_mid)
	st.set_color(belly_col); st.add_vertex(rear_b)

	st.set_color(belly_col); st.add_vertex(rear_b)
	st.set_color(flank_col); st.add_vertex(tail_mid)
	st.set_color(flank_col); st.add_vertex(tail_bot)

	# Small dorsal fin
	st.set_color(dorsal_col); st.add_vertex(Vector3(0.06, 0.13, 0.0))
	st.set_color(dorsal_col); st.add_vertex(Vector3(-0.14, 0.24, 0.0))
	st.set_color(dorsal_col); st.add_vertex(Vector3(-0.16, 0.10, 0.0))

	st.generate_normals()
	return st.commit()


func _build_fish_schools() -> void:
	_fish_mat = ShaderMaterial.new()
	_fish_mat.shader = load("res://shaders/underwater_fish.gdshader")
	_fish_mat.set_shader_parameter("side_t", 0.0)
	_fish_mat.render_priority = -2

	_fish_mm = MultiMesh.new()
	_fish_mm.transform_format = MultiMesh.TRANSFORM_3D
	_fish_mm.use_colors = false
	_fish_mm.use_custom_data = true
	_fish_mm.instance_count = FISH_COUNT
	_fish_mm.visible_instance_count = FISH_COUNT
	_fish_mm.mesh = _make_fish_mesh()
	_fish_mm.mesh.surface_set_material(0, _fish_mat)

	_fish_mmi = MultiMeshInstance3D.new()
	_fish_mmi.multimesh = _fish_mm
	_fish_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fish_mmi.custom_aabb = AABB(Vector3(-55.0, -32.0, -30.0), Vector3(110.0, 34.0, 34.0))
	_fish_mmi.visible = false
	add_child(_fish_mmi)

	var school_defs := [
		{"center": Vector3(-17.5, -7.2, -4.8),  "amp": Vector3(6.5, 2.0, 1.8), "freq": 0.28},
		{"center": Vector3(16.5,  -6.5, -5.6),  "amp": Vector3(6.0, 1.8, 1.6), "freq": 0.31},
		{"center": Vector3(-24.0, -13.5, -9.2), "amp": Vector3(7.5, 2.2, 2.0), "freq": 0.24},
		{"center": Vector3(22.5,  -12.5, -8.8), "amp": Vector3(7.0, 2.2, 1.8), "freq": 0.26},
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 40499
	for s_idx in SCHOOL_COUNT:
		var sd: Dictionary = school_defs[s_idx]
		var center: Vector3 = sd["center"]
		_schools.append({
			"home": center,
			"anchor": center,
			"amp": sd["amp"],
			"freq": float(sd["freq"]),
			"phase": rng.randf_range(0.0, TAU),
		})

		for f_idx in FISH_PER_SCHOOL:
			var offset := Vector3(
				rng.randf_range(-2.6, 2.6),
				rng.randf_range(-1.3, 1.3),
				rng.randf_range(-1.4, 1.4)
			)
			var pos := center + offset
			var init_dir := Vector3(1.0 if s_idx % 2 == 0 else -1.0, 0.0, 0.0)
			_fishes.append({
				"school": s_idx,
				"pos": pos,
				"vel": init_dir * rng.randf_range(2.2, 3.2),
				"offset": offset,
				"speed": rng.randf_range(2.4, 3.6),
				"scale": rng.randf_range(0.58, 0.92),
				"phase": rng.randf_range(0.0, TAU),
				"panic": 0.0,
				"scatter_dir": init_dir,
				"glint": 0.0,
			})


func _update_fish_schools(delta: float) -> void:
	if not _fish_mm:
		return

	# Move loose school anchors in figure-8 patrol paths
	for s_idx in _schools.size():
		var sc := _schools[s_idx]
		var home: Vector3 = sc["home"]
		var amp: Vector3 = sc["amp"]
		var freq: float = float(sc["freq"])
		var ph: float = float(sc["phase"])
		var target := Vector3(
			home.x + sin(_time * freq + ph) * amp.x,
			home.y + sin(_time * freq * 1.7 + ph * 0.7) * amp.y,
			home.z + cos(_time * freq * 0.8 + ph) * amp.z
		)
		# Keep well clear of central lighthouse underwater rock
		if absf(target.x) < 10.0:
			target.x = 10.0 if home.x >= 0.0 else -10.0
		sc["anchor"] = target

	var beam_xy := Vector2(_beam_dir.x, _beam_dir.y)
	var beam_len_xy := beam_xy.length()
	if beam_len_xy > 0.001:
		beam_xy /= beam_len_xy
	var lamp_xy := Vector2(_beam_origin.x, _beam_origin.y)
	var tan_half := tan(_beam_half_angle)
	var dt := minf(delta, 0.05)

	for i in _fishes.size():
		var fish := _fishes[i]
		var sc := _schools[int(fish["school"])]
		var anchor: Vector3 = sc["anchor"]
		var pos: Vector3 = fish["pos"]
		var vel: Vector3 = fish["vel"]
		var phase: float = float(fish["phase"])
		var panic: float = float(fish["panic"])
		var glint: float = float(fish["glint"])

		# Check if lighthouse beam sweeps near this fish in side view
		var in_beam_zone := false
		if _beam_active and _side_t > 0.25 and beam_len_xy > 0.01:
			var f_xy := Vector2(pos.x, pos.y)
			var to_f := f_xy - lamp_xy
			var along := to_f.dot(beam_xy)
			if along > 1.5 and along < _beam_reach + 3.5:
				var cone_r := maxf(2.0, along * tan_half + 3.0)
				var closest := lamp_xy + beam_xy * along
				var perp := f_xy - closest
				var dist_xy := perp.length()
				if dist_xy < cone_r:
					in_beam_zone = true
					var away_xy := perp / dist_xy if dist_xy > 0.05 else Vector2(-beam_xy.y, beam_xy.x) * (1.0 if phase > PI else -1.0)
					var scatter_v := Vector3(
						away_xy.x + signf(pos.x) * 0.22,
						clampf(away_xy.y - 0.18, -0.9, 0.65),
						sin(phase * 3.1) * 0.45 - 0.22
					).normalized()
					fish["scatter_dir"] = scatter_v
					panic = 1.0 if _beam_burning else maxf(panic, 0.85)
					glint = 1.0

		if panic > 0.0 and not in_beam_zone:
			panic = maxf(0.0, panic - dt * 0.48)
		glint = maxf(0.0, glint - dt * 2.2)

		var personal_off: Vector3 = fish["offset"]
		var wander := Vector3(
			sin(_time * 1.1 + phase) * 0.75,
			cos(_time * 1.4 + phase * 1.3) * 0.45,
			sin(_time * 0.9 - phase) * 0.45
		)
		var goal := anchor + personal_off + wander
		var to_goal := goal - pos
		var desired_dir := to_goal.normalized() if to_goal.length_squared() > 0.01 else Vector3.RIGHT

		var target_speed := float(fish["speed"])
		if panic > 0.01:
			var sdir: Vector3 = fish["scatter_dir"]
			desired_dir = desired_dir.lerp(sdir, clampf(panic * 1.2, 0.0, 1.0)).normalized()
			target_speed = lerpf(target_speed, 11.5, panic)

		# Avoid central rock pillar & surface / seabed boundaries
		var xz_r := Vector2(pos.x, pos.z).length()
		if xz_r < 9.5:
			desired_dir.x += (1.2 if pos.x >= 0.0 else -1.2)
		if pos.y > -1.8:
			desired_dir.y -= 1.1
		elif pos.y < -18.8:
			desired_dir.y += 1.0
		if pos.z > -2.8:
			desired_dir.z -= 0.8
		elif pos.z < -13.5:
			desired_dir.z += 0.8

		desired_dir = desired_dir.normalized()
		var steer_rate := 8.5 if panic > 0.4 else 3.2
		vel = vel.lerp(desired_dir * target_speed, clampf(dt * steer_rate, 0.0, 1.0))
		pos += vel * dt

		# Hard safety clamp away from surface & central pillar
		pos.y = clampf(pos.y, -19.5, -1.2)
		if absf(pos.x) < 8.8 and pos.z > -9.0:
			pos.x = 8.8 if pos.x >= 0.0 else -8.8

		fish["pos"] = pos
		fish["vel"] = vel
		fish["panic"] = panic
		fish["glint"] = glint

		# Orient +X forward along velocity
		var fwd := vel.normalized() if vel.length_squared() > 0.001 else Vector3.RIGHT
		var up_ref := Vector3.UP
		if absf(fwd.dot(up_ref)) > 0.94:
			up_ref = Vector3.BACK
		var z_axis := fwd.cross(up_ref).normalized()
		var y_axis := z_axis.cross(fwd).normalized()
		var fish_sc: float = float(fish["scale"])
		var basis := Basis(fwd * fish_sc, y_axis * fish_sc, z_axis * fish_sc)
		_fish_mm.set_instance_transform(i, Transform3D(basis, pos))
		_fish_mm.set_instance_custom_data(i, Color(phase, panic, glint, 1.0))


func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
