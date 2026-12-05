extends AbyssalCreature
class_name EmberMoth

const MOTH_GLB := preload("res://assets/models/ember_moth.glb")
const TEX_ALBEDO := preload("res://assets/textures/ember_moth_albedo.png")
const TEX_EMISSION := preload("res://assets/textures/ember_moth_emission.png")
const TEX_ROUGHNESS := preload("res://assets/textures/ember_moth_roughness.png")


func _ready() -> void:
	_init_creature(
		MOTH_GLB,
		"Flutter",
		"Flutter",
		"Hit",
		9.5,
		TEX_ALBEDO,
		TEX_EMISSION,
		TEX_ROUGHNESS,
		4.0,
		Color(1.0, 0.66, 0.28),
		0.82,
		2.3
	)
	set_surface_style(12.0, 0.48, 0.36, 14.0, 0.42, 0.38, 0.35, 0.92, 1.0)
	_add_bio_halo(Vector3(0.0, 0.02, 0.0), 0.34, Color(1.0, 0.58, 0.18), 0.36)
