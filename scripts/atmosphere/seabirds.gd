extends Node3D
class_name Seabirds

const BIRD_COUNT := 9

var _birds: Array[Dictionary] = []
var _body_mat: StandardMaterial3D
var _wing_mat: StandardMaterial3D
var _dawn_vis: float = 0.0
var _time: float = 0.0

static var _body_mesh: ArrayMesh = null
static var _wing_l_mesh: ArrayMesh = null
static var _wing_r_mesh: ArrayMesh = null


func _ready() -> void:
	_ensure_meshes()
	_build_materials()
	_build_flock()
	visible = false


static func _ensure_meshes() -> void:
	if _body_mesh != null:
		return

	# Sleek tapered gull body + fanned tail along Z (-Z forward, +Z tail)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations := [
		{"z": -0.44, "y": 0.01, "rx": 0.02, "ry": 0.02}, # beak tip
		{"z": -0.30, "y": 0.04, "rx": 0.06, "ry": 0.06}, # head
		{"z": -0.06, "y": 0.02, "rx": 0.11, "ry": 0.09}, # chest
		{"z": 0.22,  "y": 0.00, "rx": 0.08, "ry": 0.07}, # torso
		{"z": 0.44,  "y": 0.01, "rx": 0.14, "ry": 0.02}, # tail fan
	]
	var segs := 6
	var rings: Array[Array] = []
	for s_info in stations:
		var z := float(s_info["z"])
		var yc := float(s_info["y"])
		var rx := float(s_info["rx"])
		var ry := float(s_info["ry"])
		var ring: Array[Vector3] = []
		for i in segs:
			var a := float(i) / float(segs) * TAU
			ring.append(Vector3(cos(a) * rx, yc + sin(a) * ry, z))
		rings.append(ring)

	for r in rings.size() - 1:
		var r0: Array = rings[r]
		var r1: Array = rings[r + 1]
		for i in segs:
			var inx := (i + 1) % segs
			st.add_vertex(r0[i]); st.add_vertex(r1[inx]); st.add_vertex(r0[inx])
			st.add_vertex(r0[i]); st.add_vertex(r1[i]); st.add_vertex(r1[inx])

	st.index()
	st.generate_normals()
	_body_mesh = st.commit()
	_wing_l_mesh = _build_wing_mesh(-1.0)
	_wing_r_mesh = _build_wing_mesh(1.0)


static func _build_wing_mesh(side_sign: float) -> ArrayMesh:
	# Swept gull wing: inner elbow rises gently, outer tip tapers back
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var p_root_f := Vector3(0.0, 0.0, -0.14)
	var p_root_b := Vector3(0.0, 0.0, 0.14)
	var p_mid_f := Vector3(side_sign * 0.44, 0.09, -0.22)
	var p_mid_b := Vector3(side_sign * 0.44, 0.05, 0.05)
	var p_tip := Vector3(side_sign * 0.96, -0.02, 0.16)
	var p_tip_b := Vector3(side_sign * 0.88, -0.02, 0.24)

	st.add_vertex(p_root_f); st.add_vertex(p_mid_f); st.add_vertex(p_mid_b)
	st.add_vertex(p_root_f); st.add_vertex(p_mid_b); st.add_vertex(p_root_b)
	st.add_vertex(p_mid_f); st.add_vertex(p_tip); st.add_vertex(p_tip_b)
	st.add_vertex(p_mid_f); st.add_vertex(p_tip_b); st.add_vertex(p_mid_b)

	st.index()
	st.generate_normals()
	return st.commit()


func _build_materials() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.95, 0.92, 0.88, 0.0)
	_body_mat.emission_enabled = true
	_body_mat.emission = Color(1.0, 0.82, 0.56)
	_body_mat.emission_energy_multiplier = 0.55
	_body_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_body_mat.roughness = 0.72
	_body_mat.disable_fog = true

	_wing_mat = StandardMaterial3D.new()
	_wing_mat.albedo_color = Color(0.92, 0.90, 0.88, 0.0)
	_wing_mat.emission_enabled = true
	_wing_mat.emission = Color(1.0, 0.80, 0.54)
	_wing_mat.emission_energy_multiplier = 0.48
	_wing_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wing_mat.roughness = 0.78
	_wing_mat.disable_fog = true


func _build_flock() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 61029
	for i in BIRD_COUNT:
		var root := Node3D.new()
		var scale_val := rng.randf_range(1.10, 1.55)
		root.scale = Vector3.ONE * scale_val
		add_child(root)

		var body_mi := MeshInstance3D.new()
		body_mi.mesh = _body_mesh
		body_mi.material_override = _body_mat
		body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(body_mi)

		var lw_pivot := Node3D.new()
		lw_pivot.position = Vector3(-0.07, 0.03, -0.03)
		root.add_child(lw_pivot)
		var lw_mi := MeshInstance3D.new()
		lw_mi.mesh = _wing_l_mesh
		lw_mi.material_override = _wing_mat
		lw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lw_pivot.add_child(lw_mi)

		var rw_pivot := Node3D.new()
		rw_pivot.position = Vector3(0.07, 0.03, -0.03)
		root.add_child(rw_pivot)
		var rw_mi := MeshInstance3D.new()
		rw_mi.mesh = _wing_r_mesh
		rw_mi.material_override = _wing_mat
		rw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rw_pivot.add_child(rw_mi)

		_birds.append({
			"node": root,
			"lw": lw_pivot,
			"rw": rw_pivot,
			"cx": rng.randf_range(-14.0, 16.0),
			"cz": rng.randf_range(-16.0, 4.0) if i < 5 else rng.randf_range(-24.0, -8.0),
			"rx": rng.randf_range(8.5, 16.5),
			"rz": rng.randf_range(5.0, 10.0),
			"y_base": rng.randf_range(6.8, 13.8),
			"y_bob": rng.randf_range(0.45, 1.15),
			"ang": rng.randf_range(0.0, TAU),
			"ang_speed": rng.randf_range(0.26, 0.44) * (1.0 if i % 2 == 0 else -1.0),
			"flap_phase": rng.randf_range(0.0, TAU),
			"flap_freq": rng.randf_range(6.4, 8.6),
			"glide_offset": rng.randf_range(0.0, TAU),
			"delay": rng.randf_range(0.16, 0.44),
		})


func update_birds(delta: float, dawn_t: float) -> void:
	_time += delta
	var target_vis := clampf((dawn_t - 0.16) / 0.45, 0.0, 1.0)
	_dawn_vis = move_toward(_dawn_vis, target_vis, delta * 1.4)

	if _dawn_vis <= 0.005:
		visible = false
		return
	visible = true

	var warm_tint := Color(0.95, 0.68, 0.62).lerp(Color(1.0, 0.88, 0.64), clampf((dawn_t - 0.35) / 0.65, 0.0, 1.0))
	if _body_mat:
		_body_mat.albedo_color = Color(0.96, 0.94, 0.90, _dawn_vis)
		_body_mat.emission = warm_tint
		_body_mat.emission_energy_multiplier = lerpf(0.35, 0.68, dawn_t)
	if _wing_mat:
		_wing_mat.albedo_color = Color(0.90, 0.88, 0.86, _dawn_vis)
		_wing_mat.emission = warm_tint
		_wing_mat.emission_energy_multiplier = lerpf(0.30, 0.58, dawn_t)

	for b in _birds:
		var node: Node3D = b["node"]
		var delay: float = float(b["delay"])
		var b_vis := clampf((dawn_t - delay) / 0.30, 0.0, 1.0) * _dawn_vis
		if b_vis <= 0.01:
			node.visible = false
			continue
		node.visible = true

		b["ang"] = float(b["ang"]) + float(b["ang_speed"]) * delta
		var ang := float(b["ang"])
		var cx := float(b["cx"])
		var cz := float(b["cz"])
		var rx := float(b["rx"])
		var rz := float(b["rz"])

		# Fly in gracefully from outer sky when arriving
		var arrive_spread := (1.0 - b_vis) * 18.0
		var px := cx + cos(ang) * (rx + arrive_spread)
		var pz := cz + sin(ang) * rz - arrive_spread * 0.7
		var py := float(b["y_base"]) + sin(ang * 2.0 + _time * 0.5) * float(b["y_bob"]) + (1.0 - b_vis) * 3.5
		var pos := Vector3(px, py, pz)

		# Tangent velocity vector for heading & bank
		var dir_sign := signf(float(b["ang_speed"]))
		var vel := Vector3(-sin(ang) * rx, 0.0, cos(ang) * rz) * dir_sign
		if vel.length_squared() > 0.001:
			vel = vel.normalized()
			node.position = pos
			node.look_at(pos + vel, Vector3.UP)
			# Gentle aerodynamic bank into the turn
			node.rotate_object_local(Vector3.FORWARD, dir_sign * 0.28)
		else:
			node.position = pos

		# Alternate rhythmic calm flaps with outstretched soaring glides
		var glide_cyc := 0.5 + 0.5 * sin(_time * 0.85 + float(b["glide_offset"]))
		var flap_blend := smoothstep_f(0.28, 0.62, glide_cyc)
		var flap_ang := sin(_time * float(b["flap_freq"]) + float(b["flap_phase"])) * 0.52 * flap_blend + 0.10 * (1.0 - flap_blend)

		var lw: Node3D = b["lw"]
		var rw: Node3D = b["rw"]
		lw.rotation.z = -flap_ang
		rw.rotation.z = flap_ang


func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
