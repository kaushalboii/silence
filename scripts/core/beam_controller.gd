extends Node3D
class_name BeamController

signal beam_powered_up

const BASE_REACH_ABOVE := 18.0
const BASE_REACH_SIDE := 30.0
const BASE_WIDTH_DEG := 20.0
const TOUCHPAD_WIDTH_DEG := 28.0
const BASE_BURN_DPS := 1.3
const TOUCHPAD_BURN_DPS := 1.8
const MAX_OIL := 100.0
const OIL_DRAIN_PER_SEC := 14.0
const TOUCHPAD_OIL_DRAIN_PER_SEC := 10.0
const OIL_REFILL_PER_SEC := 7.0
const SPUTTER_RECOVER_OIL := 25.0

const MOTE_COUNT := 68

var touchpad_mode: bool = false
var oil: float = MAX_OIL
var sputtering: bool = false
var is_burning: bool = false
var is_beam_off: bool = false # true during camera swing, dawn, or game over

var range_level: int = 0
var width_level: int = 0
var power_level: int = 0

var aim_dir: Vector3 = Vector3(1.0, 0.0, 0.0)
var current_reach: float = BASE_REACH_ABOVE
var current_width_deg: float = BASE_WIDTH_DEG
var current_flicker: float = 1.0
var current_flare: float = 0.0
var danger_flicker_strength: float = 0.0

var _flare_timer: float = 0.0
var _wedge_mesh_inst: MeshInstance3D
var _wedge_mat: ShaderMaterial
var _wedge_mesh: ArrayMesh
var _core_mesh_inst: MeshInstance3D
var _core_mat: ShaderMaterial
var _core_mesh: ArrayMesh

var _mote_mm: MultiMesh
var _mote_mmi: MultiMeshInstance3D
var _motes: Array[Dictionary] = []

var _world_boundary: PackedVector3Array = PackedVector3Array()
var _screen_poly: PackedVector2Array = PackedVector2Array()
var _lamp_pos: Vector3 = Vector3(0.0, 6.6, 0.0)
var _time_acc: float = 0.0


func _ready() -> void:
	var beam_shader: Shader = load("res://shaders/beam_wedge.gdshader")

	_wedge_mat = ShaderMaterial.new()
	_wedge_mat.shader = beam_shader
	_wedge_mat.set_shader_parameter("is_inner_core", 0.0)
	_wedge_mat.render_priority = 5
	_wedge_mesh = ArrayMesh.new()

	_wedge_mesh_inst = MeshInstance3D.new()
	_wedge_mesh_inst.mesh = _wedge_mesh
	_wedge_mesh_inst.material_override = _wedge_mat
	_wedge_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wedge_mesh_inst)

	_core_mat = ShaderMaterial.new()
	_core_mat.shader = beam_shader
	_core_mat.set_shader_parameter("is_inner_core", 1.0)
	_core_mat.render_priority = 6
	_core_mesh = ArrayMesh.new()

	_core_mesh_inst = MeshInstance3D.new()
	_core_mesh_inst.mesh = _core_mesh
	_core_mesh_inst.material_override = _core_mat
	_core_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core_mesh_inst)

	_build_beam_motes()


func _build_beam_motes() -> void:
	_mote_mm = MultiMesh.new()
	_mote_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mote_mm.use_colors = true
	_mote_mm.instance_count = MOTE_COUNT
	_mote_mm.visible_instance_count = MOTE_COUNT

	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	_mote_mm.mesh = q

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	grad.add_point(0.28, Color(1.0, 1.0, 1.0, 0.65))
	grad.add_point(0.65, Color(1.0, 1.0, 1.0, 0.14))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = true
	mat.disable_fog = true
	mat.render_priority = 7
	_mote_mm.mesh.surface_set_material(0, mat)

	_mote_mmi = MultiMeshInstance3D.new()
	_mote_mmi.multimesh = _mote_mm
	_mote_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mote_mmi.visible = false
	add_child(_mote_mmi)

	var rng := RandomNumberGenerator.new()
	rng.seed = 314159
	for i in MOTE_COUNT:
		_motes.append({
			"t": rng.randf_range(0.05, 0.94),
			"r": sqrt(rng.randf_range(0.02, 0.88)),
			"ang": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.04, 0.11),
			"swirl": rng.randf_range(-0.6, 0.6),
			"size": rng.randf_range(0.14, 0.34),
			"twinkle_freq": rng.randf_range(3.2, 8.0),
			"phase": rng.randf_range(0.0, TAU),
			"is_spray": rng.randf() < 0.38,
		})


func reset_state() -> void:
	oil = MAX_OIL
	sputtering = false
	is_burning = false
	is_beam_off = false
	range_level = 0
	width_level = 0
	power_level = 0
	_flare_timer = 0.0
	danger_flicker_strength = 0.0
	aim_dir = Vector3(1.0, 0.0, 0.0)
	current_width_deg = get_width_deg()
	for m in [_wedge_mat, _core_mat]:
		if m:
			m.set_shader_parameter("fade_mult", 1.0)


func get_reach(is_side_view: bool) -> float:
	if is_side_view:
		return BASE_REACH_SIDE + float(range_level) * 4.0
	return BASE_REACH_ABOVE + float(range_level) * 3.0


func get_width_deg() -> float:
	var base := TOUCHPAD_WIDTH_DEG if touchpad_mode else BASE_WIDTH_DEG
	return base + float(width_level) * 2.5


func get_burn_dps() -> float:
	var base := TOUCHPAD_BURN_DPS if touchpad_mode else BASE_BURN_DPS
	return base + float(power_level) * 0.3


func get_oil_drain_per_sec() -> float:
	return TOUCHPAD_OIL_DRAIN_PER_SEC if touchpad_mode else OIL_DRAIN_PER_SEC


func add_barrel_oil() -> void:
	oil = minf(MAX_OIL, oil + 50.0)
	if sputtering and oil > 0.0:
		sputtering = false


func add_range_upgrade() -> bool:
	if range_level >= 4:
		return false
	range_level += 1
	return true


func add_width_upgrade() -> bool:
	if width_level >= 4:
		return false
	width_level += 1
	return true


func add_power_upgrade() -> bool:
	if power_level >= 4:
		return false
	power_level += 1
	return true


func update_beam(
	delta: float,
	lamp_pos: Vector3,
	cam: Camera3D,
	mouse_pos: Vector2,
	mouse_held: bool,
	is_side_view: bool,
	beam_disabled: bool,
	allow_refill: bool,
	infinite_oil: bool = false
) -> void:
	_time_acc += delta
	_lamp_pos = lamp_pos
	is_beam_off = beam_disabled

	# Aim direction
	_update_aim(cam, mouse_pos, is_side_view)

	# Oil & burning state
	var was_burning := is_burning
	if beam_disabled:
		is_burning = false
		if allow_refill:
			oil = minf(MAX_OIL, oil + OIL_REFILL_PER_SEC * delta)
			if sputtering and oil >= SPUTTER_RECOVER_OIL:
				sputtering = false
	else:
		if sputtering and not infinite_oil:
			is_burning = false
			oil = minf(MAX_OIL, oil + OIL_REFILL_PER_SEC * delta)
			if oil >= SPUTTER_RECOVER_OIL:
				sputtering = false
		else:
			if infinite_oil:
				sputtering = false
			if mouse_held and (oil > 0.0 or infinite_oil):
				var drain_rate := get_oil_drain_per_sec()
				is_burning = true
				if not was_burning:
					_flare_timer = 0.14
					beam_powered_up.emit()
				if infinite_oil:
					oil = maxf(35.0, oil - drain_rate * delta)
				else:
					oil -= drain_rate * delta
					if oil <= 0.0:
						oil = 0.0
						sputtering = true
						is_burning = false
			else:
				is_burning = false
				oil = minf(MAX_OIL, oil + OIL_REFILL_PER_SEC * delta)

	if _flare_timer > 0.0:
		_flare_timer = maxf(0.0, _flare_timer - delta)

	current_reach = get_reach(is_side_view)
	current_width_deg = get_width_deg()

	if beam_disabled:
		_wedge_mesh_inst.visible = false
		_core_mesh_inst.visible = false
		if _mote_mmi:
			_mote_mmi.visible = false
		_screen_poly.clear()
		current_flicker = 1.0
		current_flare = 0.0
		return

	_wedge_mesh_inst.visible = true
	_core_mesh_inst.visible = true
	_rebuild_wedge_mesh(cam)
	_update_screen_polygon(cam)

	# Update shader uniforms
	var flare_boost := (_flare_timer / 0.14) * 0.85 if _flare_timer > 0.0 else 0.0
	var flicker := 1.0
	if sputtering and not is_burning:
		var wave := sin(_time_acc * 38.0) * sin(_time_acc * 17.0 + 1.3)
		flicker = 0.15 if wave > 0.1 else 0.72
	elif danger_flicker_strength > 0.005:
		var df_wave := sin(_time_acc * 29.0) * 0.50 + sin(_time_acc * 47.0 + 1.1) * 0.35 + sin(_time_acc * 13.0 + 2.4) * 0.15
		var df_dip := clampf(0.5 - df_wave * 0.5, 0.0, 1.0)
		flicker *= 1.0 - clampf(danger_flicker_strength, 0.0, 1.0) * (0.04 + 0.09 * df_dip)
	current_flicker = flicker
	current_flare = flare_boost

	var aim_val := 0.0 if is_burning else 1.0
	var inten_val := 1.15 + flare_boost
	for m in [_wedge_mat, _core_mat]:
		m.set_shader_parameter("aim_mode", aim_val)
		m.set_shader_parameter("intensity", inten_val)
		m.set_shader_parameter("flicker", flicker)
		m.set_shader_parameter("fade_mult", 1.0)

	_update_beam_motes(delta, is_burning, flicker)


func update_beam_victory(delta: float, lamp_pos: Vector3, cam: Camera3D, dir: Vector3, fade_01: float) -> void:
	_time_acc += delta
	_lamp_pos = lamp_pos
	is_burning = false
	sputtering = false
	var f := clampf(fade_01, 0.0, 1.0)
	if dir.length_squared() > 0.0004:
		aim_dir = dir.normalized()
	current_reach = get_reach(false)
	current_width_deg = get_width_deg()

	if f <= 0.002:
		is_beam_off = true
		_wedge_mesh_inst.visible = false
		_core_mesh_inst.visible = false
		if _mote_mmi:
			_mote_mmi.visible = false
		_screen_poly.clear()
		current_flicker = 0.0
		current_flare = 0.0
		return

	is_beam_off = false
	_wedge_mesh_inst.visible = true
	_core_mesh_inst.visible = true
	_rebuild_wedge_mesh(cam)
	_screen_poly.clear()
	current_flicker = f
	current_flare = 0.0

	for m in [_wedge_mat, _core_mat]:
		m.set_shader_parameter("aim_mode", 0.0)
		m.set_shader_parameter("intensity", lerpf(0.95, 1.35, f))
		m.set_shader_parameter("flicker", 1.0)
		m.set_shader_parameter("fade_mult", pow(f, 0.75))

	_update_beam_motes(delta, false, f)


func update_beam_prewarm(lamp_pos: Vector3, cam: Camera3D, is_side_view: bool) -> void:
	_lamp_pos = lamp_pos
	is_beam_off = false
	is_burning = true
	sputtering = false
	current_flicker = 1.0
	current_flare = 0.1
	aim_dir = Vector3(1.0, -0.18, 0.25).normalized() if is_side_view else Vector3(1.0, 0.0, 0.25).normalized()
	current_reach = get_reach(is_side_view)
	current_width_deg = get_width_deg()
	_wedge_mesh_inst.visible = true
	_core_mesh_inst.visible = true
	_rebuild_wedge_mesh(cam)
	_screen_poly.clear()
	for m in [_wedge_mat, _core_mat]:
		m.set_shader_parameter("aim_mode", 0.0)
		m.set_shader_parameter("intensity", 1.2)
		m.set_shader_parameter("flicker", 1.0)
		m.set_shader_parameter("fade_mult", 1.0)
	_update_beam_motes(0.016, true, 1.0)


func get_lamp_flare_strength() -> float:
	if is_beam_off:
		return 0.0
	if is_burning:
		return 0.55 + (_flare_timer / 0.14) * 0.45
	return 0.0


func get_waterline_hit_x() -> float:
	# Returns X where centerline crosses y=0 in side view, or NAN if it does not cross within reach
	if aim_dir.y >= -0.005:
		return NAN
	var t := -_lamp_pos.y / aim_dir.y
	if t <= 0.0 or t > current_reach:
		return NAN
	return _lamp_pos.x + aim_dir.x * t


func is_screen_circle_in_beam(world_pos: Vector3, world_radius: float, cam: Camera3D) -> bool:
	if _screen_poly.size() < 3:
		return false
	if cam.is_position_behind(world_pos):
		return false
	var p := cam.unproject_position(world_pos)
	if Geometry2D.is_point_in_polygon(p, _screen_poly):
		return true

	# Check screen-space circle overlap with wedge edges
	var edge_world := world_pos + cam.global_basis.x * world_radius
	var r_px := maxf(4.0, p.distance_to(cam.unproject_position(edge_world)))
	var r_sq := r_px * r_px
	var count := _screen_poly.size()
	for i in count:
		var a := _screen_poly[i]
		var b := _screen_poly[(i + 1) % count]
		var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
		if p.distance_squared_to(closest) <= r_sq:
			return true
	return false


func _update_aim(cam: Camera3D, mouse_pos: Vector2, is_side_view: bool) -> void:
	var ray_orig := cam.project_ray_origin(mouse_pos)
	var ray_dir := cam.project_ray_normal(mouse_pos)

	if is_side_view:
		var plane_z := Plane(Vector3.BACK, 0.0)
		var hit: Variant = plane_z.intersects_ray(ray_orig, ray_dir)
		if hit != null:
			var v := Vector3((hit as Vector3).x - _lamp_pos.x, (hit as Vector3).y - _lamp_pos.y, 0.0)
			if v.length_squared() > 0.0004:
				aim_dir = v.normalized()
	else:
		var plane_y := Plane(Vector3.UP, _lamp_pos.y)
		var hit: Variant = plane_y.intersects_ray(ray_orig, ray_dir)
		if hit != null:
			var v := Vector3((hit as Vector3).x - _lamp_pos.x, 0.0, (hit as Vector3).z - _lamp_pos.z)
			if v.length_squared() > 0.0004:
				aim_dir = v.normalized()
		else:
			var lamp_2d := cam.unproject_position(_lamp_pos)
			var d2 := mouse_pos - lamp_2d
			if d2.length_squared() > 1.0:
				aim_dir = Vector3(d2.x, 0.0, d2.y).normalized()


func _rebuild_wedge_mesh(cam: Camera3D) -> void:
	var fwd := aim_dir.normalized()
	var mid := _lamp_pos + fwd * (current_reach * 0.5)
	var to_cam := cam.global_position - mid
	if to_cam.length_squared() < 0.001:
		to_cam = Vector3.BACK
	else:
		to_cam = to_cam.normalized()

	var side := fwd.cross(to_cam)
	if side.length_squared() < 0.0001:
		side = fwd.cross(Vector3.UP)
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
	side = side.normalized()
	var up_perp := fwd.cross(side).normalized()

	var half_rad := deg_to_rad(current_width_deg * 0.5)
	var tan_half := tan(half_rad)

	# 1) Outer soft volumetric cone
	_build_cone_mesh(_wedge_mesh, fwd, side, up_perp, 0.18, current_reach, 0.44, current_reach * tan_half * 1.06, 20, 9)
	# 2) Inner bright core cone
	_build_cone_mesh(_core_mesh, fwd, side, up_perp, 0.18, current_reach * 0.94, 0.25, current_reach * 0.94 * tan_half * 0.52, 16, 7)

	# 3) Keep exact screen-space hit-test boundary polygon unchanged
	var far_arc_segs := 8
	var start_d := 0.28
	var start_half_w := 0.22
	var near_left := _lamp_pos + fwd * start_d - side * start_half_w
	var near_right := _lamp_pos + fwd * start_d + side * start_half_w

	_world_boundary.clear()
	_world_boundary.append(near_left)
	for i in far_arc_segs + 1:
		var u := float(i) / float(far_arc_segs)
		var ang := lerpf(-half_rad, half_rad, u)
		var dir := fwd * cos(ang) + side * sin(ang)
		_world_boundary.append(_lamp_pos + dir * current_reach)
	_world_boundary.append(near_right)


func _build_cone_mesh(
	target_mesh: ArrayMesh,
	fwd: Vector3,
	axis_u: Vector3,
	axis_v: Vector3,
	start_d: float,
	end_d: float,
	start_r: float,
	end_r: float,
	radial_segs: int,
	len_segs: int
) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var cols := radial_segs + 1
	var dr := end_r - start_r
	var dl := maxf(0.01, end_d - start_d)
	var slope := dr / dl

	for s in len_segs + 1:
		var t := float(s) / float(len_segs)
		var d := lerpf(start_d, end_d, t)
		var r := lerpf(start_r, end_r, t)
		var center := _lamp_pos + fwd * d
		for i in cols:
			var u := float(i) / float(radial_segs)
			var phi := u * TAU
			var radial := axis_u * cos(phi) + axis_v * sin(phi)
			var pos := center + radial * r
			var nrm := (radial - fwd * slope).normalized()
			verts.append(pos)
			normals.append(nrm)
			uvs.append(Vector2(t, u))

	# Determine winding against outward normal on the first quad
	var p_a := verts[0]
	var p_b := verts[1]
	var p_c := verts[cols + 1]
	var test_out := (p_b - p_a).cross(p_c - p_a)
	var flip_winding := test_out.dot(normals[0]) > 0.0

	for s in len_segs:
		for i in radial_segs:
			var a := s * cols + i
			var b := s * cols + i + 1
			var c := (s + 1) * cols + i + 1
			var d := (s + 1) * cols + i
			if flip_winding:
				indices.append(a)
				indices.append(c)
				indices.append(b)
				indices.append(a)
				indices.append(d)
				indices.append(c)
			else:
				indices.append(a)
				indices.append(b)
				indices.append(c)
				indices.append(a)
				indices.append(c)
				indices.append(d)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	target_mesh.clear_surfaces()
	target_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _update_beam_motes(delta: float, burning: bool, flicker: float) -> void:
	if not _mote_mmi or not _mote_mm:
		return
	_mote_mmi.visible = true

	var fwd := aim_dir.normalized()
	var basis_ref := Vector3.UP if absf(fwd.y) < 0.92 else Vector3.BACK
	var axis_u := fwd.cross(basis_ref).normalized()
	var axis_v := fwd.cross(axis_u).normalized()
	var tan_half := tan(deg_to_rad(current_width_deg * 0.5))

	var base_alpha := (0.85 if burning else 0.24) * flicker

	for i in _motes.size():
		var m := _motes[i]
		var t: float = float(m["t"]) + float(m["speed"]) * delta * (1.35 if burning else 0.65)
		if t > 0.96:
			t = 0.04 + fmod(t - 0.96, 0.12)
		m["t"] = t

		var ang: float = float(m["ang"]) + float(m["swirl"]) * delta
		m["ang"] = ang

		var d := lerpf(0.7, current_reach * 0.94, t)
		var cone_r := lerpf(0.32, current_reach * tan_half * 0.88, t) * float(m["r"])
		var radial := axis_u * cos(ang) + axis_v * sin(ang)
		var flutter := Vector3(
			sin(_time_acc * 1.9 + float(m["phase"])) * 0.12,
			cos(_time_acc * 1.6 + float(m["phase"]) * 1.3) * 0.10,
			sin(_time_acc * 1.4 - float(m["phase"])) * 0.12
		)
		var pos := _lamp_pos + fwd * d + radial * cone_r + flutter

		var twinkle_raw := 0.5 + 0.5 * sin(_time_acc * float(m["twinkle_freq"]) + float(m["phase"]))
		var glint := pow(twinkle_raw, 3.0)
		var edge_fade := 1.0 - smoothstep_f(0.65, 0.96, float(m["r"]))
		var len_fade := smoothstep_f(0.04, 0.14, t) * (1.0 - smoothstep_f(0.55, 0.95, t))

		var sz := float(m["size"]) * (0.7 + 0.75 * glint) * (1.1 if burning else 0.75)
		var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sz), pos)
		_mote_mm.set_instance_transform(i, xf)

		var col: Color
		if bool(m["is_spray"]):
			col = Color(0.88, 0.96, 1.0).lerp(Color(1.0, 0.94, 0.74), 0.45 if burning else 0.15)
		else:
			col = Color(1.0, 0.88, 0.58)
		col.a = clampf(base_alpha * len_fade * edge_fade * (0.28 + 0.72 * glint), 0.0, 1.0)
		_mote_mm.set_instance_color(i, col)


func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _update_screen_polygon(cam: Camera3D) -> void:
	_screen_poly.clear()
	for wp in _world_boundary:
		if cam.is_position_behind(wp):
			continue
		_screen_poly.append(cam.unproject_position(wp))
