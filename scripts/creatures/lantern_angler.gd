extends AbyssalCreature
class_name LanternAngler

const ANGLER_GLB := preload("res://assets/models/lantern_angler.glb")
const TEX_ALBEDO := preload("res://assets/textures/lantern_angler_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/lantern_angler_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/lantern_angler_roughness.png")

var _lure_halo: MeshInstance3D
var _lure_halo_mat: StandardMaterial3D

static var _soft_disc_tex: GradientTexture2D = null


static func _get_soft_disc() -> GradientTexture2D:
	if _soft_disc_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		grad.add_point(0.28, Color(1.0, 1.0, 1.0, 0.65))
		grad.add_point(0.68, Color(1.0, 1.0, 1.0, 0.16))
		_soft_disc_tex = GradientTexture2D.new()
		_soft_disc_tex.gradient = grad
		_soft_disc_tex.fill = GradientTexture2D.FILL_RADIAL
		_soft_disc_tex.fill_from = Vector2(0.5, 0.5)
		_soft_disc_tex.fill_to = Vector2(0.5, 0.0)
		_soft_disc_tex.width = 48
		_soft_disc_tex.height = 48
	return _soft_disc_tex


func _ready() -> void:
	_init_creature(
		ANGLER_GLB,
		"Swim",
		"Attack",
		"Hit",
		4.2,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		4.6,
		Color(0.28, 0.90, 1.0),
		0.92,
		2.15
	)
	set_surface_style(4.2, 0.58, 0.44, 10.5, 0.52, 0.94, 0.90, 0.88, 1.0)
	_lure_halo_mat = StandardMaterial3D.new()
	_lure_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lure_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_lure_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lure_halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lure_halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_lure_halo_mat.billboard_keep_scale = true
	_lure_halo_mat.albedo_texture = _get_soft_disc()
	_lure_halo_mat.albedo_color = Color(0.28, 0.90, 1.0, 0.72)
	_lure_halo_mat.disable_fog = true
	_lure_halo_mat.render_priority = 4

	_lure_halo = MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(1.0, 1.0)
	_lure_halo.mesh = hq
	_lure_halo.material_override = _lure_halo_mat
	_lure_halo.position = Vector3(0.0, 0.26, 0.70)
	_lure_halo.scale = Vector3.ONE * 0.72
	_lure_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lure_halo)
	_apply_lure_halo_state(false, 0.0)


var _lure_burn_active: bool = false
var _lure_burn_progress: float = 0.0


func _apply_lure_halo_state(active: bool, progress: float) -> void:
	_lure_burn_active = active
	_lure_burn_progress = progress
	if _lure_halo == null or _lure_halo_mat == null:
		return
	_lure_halo.visible = _horizon_alpha > 0.01
	if not active:
		_lure_halo_mat.albedo_color = Color(0.28, 0.90, 1.0, 0.65 * _horizon_alpha)
	else:
		var col := Color(0.28, 0.90, 1.0).lerp(Color(1.0, 0.45, 0.12), progress)
		col.a = lerpf(0.65, 0.0, progress) * _horizon_alpha
		_lure_halo_mat.albedo_color = col


func _on_horizon_alpha_changed() -> void:
	_apply_lure_halo_state(_lure_burn_active, _lure_burn_progress)


func _on_burn_updated(active: bool, progress: float) -> void:
	_apply_lure_halo_state(active, progress)
