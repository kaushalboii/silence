extends Node3D
class_name Flotsam

enum Kind { BARREL, CRATE, RAFT, CHEST }

const SEA_FLOOR_Y := -24.0
const FLOAT_DURATION := 5.0
const BREAK_TIME := 1.0

var kind: Kind = Kind.BARREL
var is_sinking: bool = false
var is_burning_now: bool = false
var broken: bool = false
var expired: bool = false
var hit_radius: float = 0.95
var deflect_tink_cooldown: float = 0.0
var deflect_spark_accum: float = 0.0
var was_deflected: bool = false
var tutorial_surface_immune: bool = false
var float_duration: float = FLOAT_DURATION

var _float_timer: float = 0.0
var _burn_progress: float = 0.0
var _age: float = 0.0
var _phase: float = 0.0

var _body_root: Node3D
var _beacon_mesh: MeshInstance3D
var _beacon_mat: StandardMaterial3D
var _glint_halo: MeshInstance3D
var _glint_halo_mat: StandardMaterial3D
var _body_mats: Array[ShaderMaterial] = []
var _burn_blend: float = 0.0
var _accent_color: Color = Color(1.0, 0.68, 0.14)

static var _glint_shader: Shader = null
static var _halo_tex: GradientTexture2D = null


static func _get_glint_shader() -> Shader:
	if _glint_shader == null:
		_glint_shader = load("res://shaders/flotsam_glint.gdshader")
	return _glint_shader


static func _get_halo_tex() -> GradientTexture2D:
	if _halo_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.24, Color(1.0, 1.0, 1.0, 0.55))
		grad.add_point(0.62, Color(1.0, 1.0, 1.0, 0.12))
		_halo_tex = GradientTexture2D.new()
		_halo_tex.gradient = grad
		_halo_tex.fill = GradientTexture2D.FILL_RADIAL
		_halo_tex.fill_from = Vector2(0.5, 0.5)
		_halo_tex.fill_to = Vector2(0.5, 0.0)
		_halo_tex.width = 48
		_halo_tex.height = 48
	return _halo_tex


func setup(p_kind: Kind, spawn_pos: Vector3) -> void:
	kind = p_kind
	global_position = Vector3(spawn_pos.x, -0.6, spawn_pos.z)
	_phase = randf_range(0.0, TAU)
	_body_root = Node3D.new()
	add_child(_body_root)

	match kind:
		Kind.BARREL:
			_accent_color = Color(1.0, 0.68, 0.14)
			_build_barrel()
		Kind.CRATE:
			_accent_color = Color(0.28, 0.65, 1.0)
			_build_crate()
		Kind.RAFT:
			_accent_color = Color(0.28, 0.94, 0.45)
			_build_raft()
		Kind.CHEST:
			_accent_color = Color(1.0, 0.26, 0.22)
			_build_chest()

	_build_beacon_light()


func get_accent_color() -> Color:
	return _accent_color


func is_burnable_in_view(is_side_view: bool) -> bool:
	if is_sinking:
		return is_side_view
	return not is_side_view


func get_marker_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.25, 0.0)


func get_deflect_spark_pos(is_side_view: bool) -> Vector3:
	if is_sinking and not is_side_view:
		return Vector3(global_position.x, 0.05, global_position.z)
	return global_position + Vector3(0.0, 0.25, 0.0)


func update_flotsam(delta: float, _side_t: float) -> void:
	if broken or expired:
		return
	_age += delta
	_float_timer += delta
	if deflect_tink_cooldown > 0.0:
		deflect_tink_cooldown = maxf(0.0, deflect_tink_cooldown - delta)

	if _float_timer < float_duration:
		is_sinking = false
		# Bob up from -0.6 to surface on spawn
		var rise_t := clampf(_age / 0.35, 0.0, 1.0)
		var base_y := lerpf(-0.6, 0.12, rise_t)
		var in_last_sec := _float_timer >= (float_duration - 1.0)
		var bob_amp := 0.28 if in_last_sec else 0.10
		var bob_freq := 14.0 if in_last_sec else 3.2
		global_position.y = base_y + sin(_age * bob_freq + _phase) * bob_amp
		_body_root.rotation.z = sin(_age * (9.5 if in_last_sec else 2.2) + _phase) * (0.28 if in_last_sec else 0.10)
		_body_root.rotation.x = cos(_age * 2.5 + _phase) * 0.08
	else:
		is_sinking = true
		global_position.y -= 1.0 * delta
		_body_root.rotation.z = sin(_age * 2.4 + _phase) * 0.16
		if global_position.y <= SEA_FLOOR_Y:
			expired = true
			return

	# Keep visible in both views so sinking flotsam shows through the semi-transparent sea
	visible = true

	# Blinking beacon light + soft glint halo on top
	var blink_hz := 5.5 if is_sinking else 1.7
	var blink_on := sin(_age * TAU * blink_hz + _phase) > -0.15
	if _beacon_mat:
		_beacon_mat.emission_energy_multiplier = 3.2 if blink_on else 0.22
		_beacon_mat.albedo_color = _accent_color if blink_on else _accent_color * 0.32
	if _glint_halo and _glint_halo_mat:
		var shimmer := 0.55 + 0.45 * sin(_age * 3.4 + _phase)
		var halo_scale := (2.25 if blink_on else 1.45) * (0.9 + 0.14 * shimmer)
		_glint_halo.scale = Vector3.ONE * halo_scale
		var hcol := _accent_color.lerp(Color(1.0, 0.96, 0.85), 0.45)
		hcol.a = (0.58 if blink_on else 0.24) * (0.75 + 0.25 * shimmer)
		_glint_halo_mat.albedo_color = hcol

	# Burn orange flicker + glint shader updates
	var target_burn := 1.0 if is_burning_now else 0.0
	_burn_blend = lerpf(_burn_blend, target_burn, 0.35 if is_burning_now else 0.18)
	var pulse := 0.5 + 0.5 * sin(_age * 42.0)
	for mat in _body_mats:
		mat.set_shader_parameter("burn_amount", _burn_blend)
		mat.set_shader_parameter("burn_pulse", pulse)


func add_burn_time(delta: float) -> bool:
	if broken or expired:
		return false
	if tutorial_surface_immune and not is_sinking:
		return false
	_burn_progress += delta
	if _burn_progress >= BREAK_TIME:
		broken = true
		return true
	return false


func _make_glint_mat(col: Color, rough: float, metal: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _get_glint_shader()
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("roughness_val", rough)
	m.set_shader_parameter("metallic_val", metal)
	m.set_shader_parameter("glint_color", _accent_color.lerp(Color(1.0, 0.94, 0.78), 0.68))
	m.set_shader_parameter("glint_phase", _phase)
	m.set_shader_parameter("burn_amount", 0.0)
	m.set_shader_parameter("burn_pulse", 0.0)
	_body_mats.append(m)
	return m


func _make_wood_mat(col: Color) -> ShaderMaterial:
	return _make_glint_mat(col, 0.76, 0.04)


func _make_iron_mat() -> ShaderMaterial:
	return _make_glint_mat(Color(0.20, 0.22, 0.26), 0.36, 0.72)


func _build_beacon_light() -> void:
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = _accent_color
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = _accent_color
	_beacon_mat.emission_energy_multiplier = 3.0

	_beacon_mesh = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.22
	sp.height = 0.44
	_beacon_mesh.mesh = sp
	_beacon_mesh.material_override = _beacon_mat
	_beacon_mesh.position = Vector3(0.0, 0.72, 0.0)
	_body_root.add_child(_beacon_mesh)

	_glint_halo_mat = StandardMaterial3D.new()
	_glint_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glint_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glint_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glint_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_glint_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_glint_halo_mat.billboard_keep_scale = true
	_glint_halo_mat.albedo_texture = _get_halo_tex()
	_glint_halo_mat.albedo_color = Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.45)
	_glint_halo_mat.disable_fog = true
	_glint_halo_mat.render_priority = 4

	_glint_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.0, 1.0)
	_glint_halo.mesh = hq
	_glint_halo.material_override = _glint_halo_mat
	_glint_halo.position = Vector3(0.0, 0.72, 0.0)
	_glint_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_root.add_child(_glint_halo)


func _build_barrel() -> void:
	var wood := _make_wood_mat(Color(0.50, 0.33, 0.18))
	var iron := _make_iron_mat()

	var cyl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.44
	cm.bottom_radius = 0.44
	cm.height = 1.15
	cm.radial_segments = 12
	cyl.mesh = cm
	cyl.material_override = wood
	cyl.rotation.z = PI * 0.5
	cyl.position = Vector3(0.0, 0.15, 0.0)
	_body_root.add_child(cyl)

	for hx in [-0.32, 0.32]:
		var hoop := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.465
		hm.bottom_radius = 0.465
		hm.height = 0.08
		hm.radial_segments = 12
		hoop.mesh = hm
		hoop.material_override = iron
		hoop.rotation.z = PI * 0.5
		hoop.position = Vector3(hx, 0.15, 0.0)
		_body_root.add_child(hoop)


func _build_crate() -> void:
	var wood := _make_wood_mat(Color(0.54, 0.39, 0.22))
	var trim := _make_wood_mat(Color(0.36, 0.25, 0.14))

	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.95, 0.90, 0.95)
	box.mesh = bm
	box.material_override = wood
	box.position = Vector3(0.0, 0.16, 0.0)
	_body_root.add_child(box)

	var brace := MeshInstance3D.new()
	var brm := BoxMesh.new()
	brm.size = Vector3(1.02, 0.14, 1.02)
	brace.mesh = brm
	brace.material_override = trim
	brace.position = Vector3(0.0, 0.48, 0.0)
	_body_root.add_child(brace)


func _build_raft() -> void:
	var wood := _make_wood_mat(Color(0.46, 0.34, 0.20))
	var lash := _make_wood_mat(Color(0.28, 0.21, 0.14))

	for i in 4:
		var plank := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(1.45 + 0.15 * sin(float(i) * 2.0), 0.14, 0.26)
		plank.mesh = pm
		plank.material_override = wood
		plank.position = Vector3(0.0, 0.08, (float(i) - 1.5) * 0.30)
		_body_root.add_child(plank)

	for cx in [-0.45, 0.45]:
		var cross := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.14, 0.18, 1.24)
		cross.mesh = cm
		cross.material_override = lash
		cross.position = Vector3(cx, 0.12, 0.0)
		_body_root.add_child(cross)


func _build_chest() -> void:
	var wood := _make_wood_mat(Color(0.38, 0.23, 0.14))
	var iron := _make_iron_mat()

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.12, 0.56, 0.76)
	base.mesh = bm
	base.material_override = wood
	base.position = Vector3(0.0, 0.14, 0.0)
	_body_root.add_child(base)

	var lid := MeshInstance3D.new()
	var lm := CylinderMesh.new()
	lm.top_radius = 0.38
	lm.bottom_radius = 0.38
	lm.height = 1.12
	lm.radial_segments = 10
	lid.mesh = lm
	lid.material_override = wood
	lid.rotation.z = PI * 0.5
	lid.position = Vector3(0.0, 0.42, 0.0)
	_body_root.add_child(lid)

	for sx in [-0.36, 0.36]:
		var strap := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.10, 0.66, 0.82)
		strap.mesh = sm
		strap.material_override = iron
		strap.position = Vector3(sx, 0.24, 0.0)
		_body_root.add_child(strap)
