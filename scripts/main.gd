extends Node3D

const SWING_DURATION := 0.6
const PREWARM_STAGE_TIME := 0.16
const NIGHT_DURATION := 90.0
const TOUCHPAD_NIGHT_1_DURATION := 75.0
const DAWN_DURATION := 5.0
const DAWN_CAM_GLIDE_DURATION := 2.0
const DAWN_CARD_HOLD := 3.4
const NIGHT_FALL_TRANSITION := 2.4
const VICTORY_SINK_DURATION := 4.2
const VICTORY_GLOW_FADE_END := 3.4
const VICTORY_BEAM_FADE_START := 1.6
const VICTORY_BEAM_FADE_END := 6.2
const VICTORY_DAWN_START := 1.1
const VICTORY_DAWN_DURATION := 6.4
const VICTORY_LOGO_DELAY := 8.0
const MOON_START_POS := Vector3(-16.0, 18.0, -78.0)
const MOON_END_POS := Vector3(-18.5, -0.4, -78.0)
const MAX_CREATURES := 60
const MAX_FLOTSAM := 2

const TOUCHPAD_CREATURE_SPEED_SCALE := 0.8
const MOUSE_NIGHT_1_SPAWN_INTERVAL := 2.6
const TOUCHPAD_NIGHT_1_SPAWN_INTERVAL := 3.2
const TOUCHPAD_TENTACLE_WINDUP_SCALE := 1.25

const KRAKEN_MAX_HP := 1000.0
const KRAKEN_TENTACLE_COUNT := 4
const WEAK_POINT_DAMAGE := 40.0
const TENTACLE_SEVER_DAMAGE := 65.0
const KRAKEN_FINAL_PHASE_HP := 260.0
const HEAD_BURN_DPS_MULT := 36.0
const HEAD_ATTACK_INTERVAL := 12.0

const KRAKEN_HEAD_POS := Vector3(0.0, -0.8, -17.5)
const KRAKEN_HEAD_SUBMERGED_Y := -12.0
const KRAKEN_HEAD_SCALE := 1.45
const KRAKEN_HEAD_EMERGE_START := 0.75
const KRAKEN_HEAD_EMERGE_DUR := 3.0
const KRAKEN_ARRIVAL_DURATION := 5.20
const TENTACLE_POSITIONS: Array[Vector3] = [
	Vector3(-15.2, 0.0, -5.8),
	Vector3(15.2, 0.0, -5.8),
	Vector3(-9.6, 0.0, 4.6),
	Vector3(9.6, 0.0, 4.6),
]
const TENTACLE_RISE_TIMES: Array[float] = [2.15, 2.55, 2.95, 3.35]
const TENTACLE_IDLE_SPEEDS: Array[float] = [1.14, 0.98, 0.88, 0.82]

const CAM_LEAN_ABOVE := 1.6
const CAM_LEAN_SIDE := 1.2
const CAM_LEAN_SMOOTH_RATE := 5.5

var _world_env: WorldEnvironment
var _env: Environment
var _moon_light: DirectionalLight3D
var _moon_mesh: MeshInstance3D
var _moon_mat: StandardMaterial3D
var _cam: Camera3D

var _sea_mesh: MeshInstance3D
var _sea_mat: ShaderMaterial
var _underwater_bg: MeshInstance3D
var _underwater_bg_mat: ShaderMaterial
var _underwater_atmo: UnderwaterAtmosphere
var _storm_atmo: StormAtmosphere
var _seabirds: Seabirds
var _dawn_t: float = 0.0
var _dawn_cam_t: float = 0.0
var _dawn_cam_glide_active: bool = false
var _dawn_cam_start_elev: float = deg_to_rad(55.0)
var _dawn_cam_start_dist: float = 44.0
var _dawn_cam_start_target: Vector3 = Vector3(0.0, 1.0, -1.0)
var _dawn_cam_start_side_t: float = 0.0

var _lighthouse: Lighthouse
var _beam: BeamController
var _particles: ParticlePool
var _sound: SoundBank
var _hud: GameHUD

var _creatures: Array[Creature] = []
var _flotsams: Array[Flotsam] = []

# View state
var _is_side_view: bool = false
var _side_t: float = 0.0 # 0 = above, 1 = side
var _swing_from: float = 0.0
var _swing_to: float = 0.0
var _swing_elapsed: float = 0.0
var _is_swinging: bool = false
var _cam_lean: Vector3 = Vector3.ZERO

# Menu & startup pre-warm state
var _in_menu: bool = true
var _prewarm_active: bool = false
var _prewarm_done: bool = false
var _prewarm_stage: int = 0
var _prewarm_stage_timer: float = 0.0
var _prewarm_stage_frames: int = 0

enum TutorialStep {
	NONE,
	STEP_1_DRIFTER,
	STEP_2_TWO_DRIFTERS,
	STEP_3_EEL_ABOVE,
	STEP_4_EEL_SIDE,
	STEP_5_MOTH,
	STEP_6_DRIFTER_SIDE,
	STEP_7_BARREL,
	STEP_8_DAWN,
}

# Game run state
var _current_night: int = 1
var _night_time: float = 0.0
var _night_fall_t: float = 0.0
var _panes_left: int = 5
var _things_burned: int = 0
var _night_creatures_burned: int = 0
var _night_upgrades_found: int = 0
var _game_over: bool = false
var _dawn_started: bool = false
var _victory_started: bool = false
var _dawn_elapsed: float = 0.0
var _dawn_card_active: bool = false
var _dawn_card_elapsed: float = 0.0
var _dawn_gull_stage: int = 0
var _dawn_screen_shown: bool = false
var _has_completed_run: bool = false
var _touchpad_mode: bool = false
var _victory_beam_dir: Vector3 = Vector3(0.0, -0.04, -1.0)
var _victory_beam_fade: float = 1.0
var _victory_head_start_pos: Vector3 = Vector3.ZERO
var _victory_head_start_yaw: float = 0.0
var _victory_ink_accum: float = 0.0
var _victory_chord_played: bool = false
var _victory_cam_orbit_angle: float = 0.0

# Tutorial state (Night 0)
var _tutorial_step: int = TutorialStep.NONE
var _tutorial_step_time: float = 0.0
var _tutorial_eel: Creature = null
var _tutorial_barrel: Flotsam = null

# Kraken boss state (Night 3)
var _tentacles: Array[KrakenTentacleBoss] = []
var _kraken_head: KrakenHead = null
var _kraken_head_hit_cd: float = 0.0
var _kraken_hp: float = KRAKEN_MAX_HP
var _severed_count: int = 0
var _kraken_arrival_active: bool = false
var _kraken_arrival_time: float = 0.0
var _kraken_head_emerged: bool = false
var _kraken_banner_shown: bool = false
var _tentacle_risen: Array[bool] = [false, false, false, false]
var _kraken_calm_t: float = 0.0
var _kraken_cam_t: float = 0.0
var _kraken_final_phase: bool = false
var _kraken_head_exposed: bool = false
var _head_expose_t: float = 0.0
var _head_flank_sign: float = 1.0
var _head_attack_timer: float = HEAD_ATTACK_INTERVAL
var _head_burn_smoulder_accum: float = 0.0
var _head_burn_steam_accum: float = 0.0
var _head_steam_sfx_cd: float = 0.0
var _head_was_burning: bool = false
var _head_was_deflected: bool = false
var _head_deflect_tink_cd: float = 0.0
var _head_deflect_spark_accum: float = 0.0

const SURGE_WAVE_INTERVAL := 60.0

var _spawn_timer: float = 0.5
var _first_spawn_done: bool = false
var _wave_mossback_spawned: int = 0
var _flotsam_timer: float = 11.0
var _surge_timer: float = SURGE_WAVE_INTERVAL
var _surge_spawns_remaining: int = 0
var _surge_spawn_cooldown: float = 0.0
var _surge_angle_offset: float = 0.0
var _group_spawns_remaining: int = 0
var _group_spawn_cooldown: float = 0.0
var _group_kind: int = -1
var _group_base_angle: float = 0.0
var _group_base_dist: float = 34.0
var _group_member_idx: int = 0
var _group_total_count: int = 0
var _danger_close_smooth: float = 0.0
var _proximity_dread_smooth: float = 0.0
var _mouse_held: bool = false
var _shake_timer: float = 0.0
var _shake_dur: float = 0.28
var _shake_amp: float = 0.0
var _spark_accum: float = 0.0


func _ready() -> void:
	_setup_environment()
	_setup_sea_and_backdrop()
	_setup_entities()
	_bake_static_shore_texture()
	_apply_camera(0.0)
	_enter_menu(true)
	# Defer ambient audio start slightly for web frame stability
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree() and _sound:
		_sound.unlock_audio()


func _input(event: InputEvent) -> void:
	if _sound and (event is InputEventMouseButton or event is InputEventKey):
		_sound.unlock_audio()

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_held = event.pressed

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			if not _in_menu and not _game_over and not _dawn_started and not _victory_started:
				_toggle_view()


func _is_burn_active() -> bool:
	return _mouse_held


func _get_night_duration() -> float:
	if _touchpad_mode and _current_night == 1:
		return TOUCHPAD_NIGHT_1_DURATION
	return NIGHT_DURATION


func _process(delta: float) -> void:
	if _in_menu:
		if _prewarm_active:
			_update_prewarm(delta)
		else:
			_cam_lean = Vector3.ZERO
			_apply_camera(0.0)
			_lighthouse.set_side_transition(0.0)
			_lighthouse.set_lamp_flare(0.0, false)
			_sea_mat.set_shader_parameter("side_cut", 0.0)
			_underwater_bg.visible = false
			_underwater_bg_mat.set_shader_parameter("side_t", 0.0)
			if _underwater_atmo:
				_underwater_atmo.set_gameplay_active(false)
				_underwater_atmo.set_side_transition(0.0)
			_sound.set_sea_level(0.0)
			_sound.set_burning_hiss(0.0)
			_sound.set_approach_levels(0.0, 0.0, 0.0)
			_update_proximity_dread(0.0, delta, true)
			_beam.update_beam(delta, _lighthouse.get_lamp_world_pos(), _cam, Vector2.ZERO, false, false, true, false)
			_sync_sea_uniforms()
			_sync_storm_atmosphere(delta)
		return

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)

	# Handle view swing
	if _is_swinging:
		_swing_elapsed += delta
		var raw := clampf(_swing_elapsed / SWING_DURATION, 0.0, 1.0)
		var eased := raw * raw * (3.0 - 2.0 * raw)
		_side_t = lerpf(_swing_from, _swing_to, eased)
		if raw >= 1.0:
			_side_t = _swing_to
			_is_swinging = false

	# Smooth camera lean towards beam direction (~0.5s lag)
	var desired_lean := Vector3.ZERO
	if not _game_over and not _dawn_started and not _victory_started and not _is_swinging:
		if _is_side_view:
			var v2 := Vector2(_beam.aim_dir.x, _beam.aim_dir.y)
			if v2.length_squared() > 0.001:
				v2 = v2.normalized() * CAM_LEAN_SIDE
				desired_lean = Vector3(v2.x, v2.y, 0.0)
		else:
			var v2 := Vector2(_beam.aim_dir.x, _beam.aim_dir.z)
			if v2.length_squared() > 0.001:
				v2 = v2.normalized() * CAM_LEAN_ABOVE
				desired_lean = Vector3(v2.x, 0.0, v2.y)
	var lean_alpha := 1.0 - exp(-delta * CAM_LEAN_SMOOTH_RATE)
	_cam_lean = _cam_lean.lerp(desired_lean, lean_alpha)

	if not _victory_started:
		_apply_camera(_side_t)
	_lighthouse.set_side_transition(_side_t)
	_sea_mat.set_shader_parameter("side_cut", _side_t)
	_underwater_bg.visible = _side_t > 0.01
	_underwater_bg_mat.set_shader_parameter("side_t", _side_t)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(_side_t)
	_sound.set_sea_level(_side_t)

	if _game_over:
		if _underwater_atmo:
			_underwater_atmo.set_gameplay_active(false)
			_underwater_atmo.set_beam_state(_lighthouse.get_lamp_world_pos(), _beam.aim_dir, _beam.current_reach, deg_to_rad(_beam.current_width_deg * 0.5), false, false)
		_beam.update_beam(delta, _lighthouse.get_lamp_world_pos(), _cam, get_viewport().get_mouse_position(), false, _is_side_view, true, false)
		_lighthouse.set_lamp_flare(0.0, true)
		_sound.set_burning_hiss(0.0)
		_sound.set_approach_levels(0.0, 0.0, 0.0)
		_update_proximity_dread(0.0, delta, false)
		_hud.clear_edge_warnings()
		_hud.set_danger_close(0.0)
		_sync_sea_uniforms()
		_sync_storm_atmosphere(delta)
		return

	if _victory_started:
		if _underwater_atmo:
			_underwater_atmo.set_gameplay_active(false)
			_underwater_atmo.set_beam_state(_lighthouse.get_lamp_world_pos(), _beam.aim_dir, _beam.current_reach, deg_to_rad(_beam.current_width_deg * 0.5), false, false)
		_update_proximity_dread(0.0, delta, false)
		_update_victory_dawn(delta)
		return

	if _dawn_started:
		if _underwater_atmo:
			_underwater_atmo.set_gameplay_active(false)
			_underwater_atmo.set_beam_state(_lighthouse.get_lamp_world_pos(), _beam.aim_dir, _beam.current_reach, deg_to_rad(_beam.current_width_deg * 0.5), false, false)
		_update_proximity_dread(0.0, delta, false)
		_update_dawn(delta)
		return

	if _night_fall_t > 0.0:
		_night_fall_t = maxf(0.0, _night_fall_t - delta / NIGHT_FALL_TRANSITION)
		_dawn_cam_t = _night_fall_t
		_apply_dawn_visuals(_night_fall_t)
		if _seabirds:
			_seabirds.update_birds(delta, _night_fall_t)
	elif _dawn_cam_t > 0.0:
		_dawn_cam_t = 0.0
		if _seabirds:
			_seabirds.update_birds(delta, 0.0)

	# Night progression & spawning
	if _current_night == 0:
		_tutorial_step_time += delta
	else:
		if _current_night < 3:
			var night_dur := _get_night_duration()
			_night_time = minf(night_dur, _night_time + delta)
			_hud.update_dawn_progress(_night_time / night_dur)
			if _night_time >= night_dur:
				_begin_dawn()
				return
		else:
			_night_time += delta

		if _current_night != 3 or not _kraken_arrival_active:
			_spawn_timer -= delta
			if _spawn_timer <= 0.0:
				var spawned_n := 1
				if _creatures.size() < MAX_CREATURES:
					spawned_n = _spawn_next_creature()
				var next_delay := 0.0
				for _i in spawned_n:
					next_delay += _next_creature_spawn_delay()
				_spawn_timer = next_delay

			if _group_spawns_remaining > 0:
				_group_spawn_cooldown -= delta
				if _group_spawn_cooldown <= 0.0:
					if _creatures.size() < MAX_CREATURES:
						_spawn_group_member()
					_group_spawns_remaining -= 1
					if _group_kind == int(Creature.Type.SKITTER):
						_group_spawn_cooldown = randf_range(0.08, 0.18)
					else:
						_group_spawn_cooldown = randf_range(0.32, 0.58)

		if _current_night != 3:
			_surge_timer -= delta
			if _surge_timer <= 0.0:
				_surge_timer += SURGE_WAVE_INTERVAL
				_trigger_surge_wave()

			if _surge_spawns_remaining > 0:
				_surge_spawn_cooldown -= delta
				if _surge_spawn_cooldown <= 0.0:
					if _creatures.size() < MAX_CREATURES:
						_spawn_surge_creature()
					_surge_spawns_remaining -= 1
					_surge_spawn_cooldown = 0.42

		_flotsam_timer -= delta
		if _flotsam_timer <= 0.0:
			if _flotsams.size() < MAX_FLOTSAM:
				_spawn_flotsam()
			_flotsam_timer = 14.0 * randf_range(0.7, 1.3)

	# Beam update (beam off during swing or while dawn camera is still returning)
	var mouse_pos := get_viewport().get_mouse_position()
	var beam_blocked := _is_swinging or _dawn_cam_t > 0.35
	_beam.update_beam(
		delta,
		_lighthouse.get_lamp_world_pos(),
		_cam,
		mouse_pos,
		_is_burn_active(),
		_is_side_view,
		beam_blocked,
		true,
		_current_night == 0
	)
	if _underwater_atmo:
		_underwater_atmo.set_gameplay_active(true)
		_underwater_atmo.set_beam_state(
			_lighthouse.get_lamp_world_pos(),
			_beam.aim_dir,
			_beam.current_reach,
			deg_to_rad(_beam.current_width_deg * 0.5),
			not beam_blocked and not _beam.is_beam_off,
			_beam.is_burning
		)
	_lighthouse.set_lamp_flare(_beam.get_lamp_flare_strength(), false, _danger_close_smooth)
	_hud.update_oil(_beam.oil, BeamController.MAX_OIL, _beam.sputtering)

	# Side-view waterline sparks
	if _is_side_view and not _is_swinging and _beam.is_burning:
		var hit_x := _beam.get_waterline_hit_x()
		if not is_nan(hit_x) and absf(hit_x) > 1.8:
			_spark_accum += delta * 55.0
			var spawn_n := int(_spark_accum)
			if spawn_n > 0:
				_spark_accum -= float(spawn_n)
				_particles.spawn_waterline_sparks(Vector3(hit_x, 0.05, 0.0), signf(_beam.aim_dir.x), spawn_n)

	# Update creatures & check screen-space beam burn
	var burn_dps := _beam.get_burn_dps()
	var active_burn_weight := 0.0
	var lamp_pos := _lighthouse.get_lamp_world_pos()
	var side_reach := _beam.get_reach(true)
	var tutorial_markers: Array[Dictionary] = []
	var edge_warnings: Array[Dictionary] = []
	var max_danger_close := 0.0
	var drifter_audio_sq := 0.0
	var moth_audio_sq := 0.0
	var lurker_audio_sq := 0.0
	var vp_size := get_viewport().get_visible_rect().size
	var cam_inv := _cam.global_transform.affine_inverse()

	var ci := _creatures.size() - 1
	while ci >= 0:
		var c := _creatures[ci]
		var pre_hidden_beyond_horizon := _is_side_view and c.get_side_horizon_alpha() <= 0.05
		var can_hit := (not beam_blocked) and (not pre_hidden_beyond_horizon) and _beam.is_burning and c.is_burnable_in_view(_is_side_view) and not c.dying and not c.is_submerged()
		var in_beam := false
		if can_hit:
			for pt in c.get_screen_test_points():
				if _beam.is_screen_circle_in_beam(pt, c.hit_radius, _cam):
					in_beam = true
					break

		var c_size := c.get_size_scale()
		c.is_burning_now = in_beam
		if in_beam:
			active_burn_weight += lerpf(0.45, 1.05, clampf((c_size - 0.5) / 1.3, 0.0, 1.0))
			if not c.was_burning_hit:
				var initial_steam_n := clampi(int(round(3.0 * c_size)), 2, 6)
				_particles.spawn_steam(c.get_smoulder_pos(), initial_steam_n, c_size, -_beam.aim_dir + Vector3.UP * 1.4, false)
				if c.steam_sfx_cooldown <= 0.0:
					c.steam_sfx_cooldown = 0.42
					_sound.play_steam_hiss(c_size)
			c.on_beam_hit(_beam.aim_dir, lamp_pos)
			if c.apply_burn_damage(burn_dps * delta):
				_things_burned += 1
				_night_creatures_burned += 1
				var kpos := c.get_kill_pos()
				_particles.spawn_kill_burst(kpos, c_size, c.get_ember_tint())
				_particles.spawn_kill_flash(kpos, c_size, Color(1.0, 0.88, 0.54))
				_trigger_screen_shake(0.08 * c_size + 0.02, clampf(0.10 + c_size * 0.045, 0.10, 0.22))
				_sound.play_crumble(c_size)

		if in_beam or c.dying:
			var sm_rate := (26.0 if in_beam else 32.0) * lerpf(0.75, 1.35, clampf((c_size - 0.5) / 1.3, 0.0, 1.0))
			c.smoulder_accum += delta * sm_rate
			var sm_n := int(c.smoulder_accum)
			if sm_n > 0:
				c.smoulder_accum -= float(sm_n)
				_particles.spawn_smoulder(c.get_smoulder_pos(), sm_n, 1 if randf() < 0.72 else 0, c.get_ember_tint())

			if in_beam:
				c.steam_accum += delta * (14.0 * c_size)
				var st_n := int(c.steam_accum)
				if st_n > 0:
					c.steam_accum -= float(st_n)
					_particles.spawn_steam(c.get_smoulder_pos(), st_n, c_size, -_beam.aim_dir * 0.4 + Vector3.UP * 1.2, false)
			else:
				c.steam_accum = 0.0
		else:
			c.smoulder_accum = 0.0
			c.steam_accum = 0.0

		var top_x_edge := _get_top_down_x_edge(c.global_position.y, c.global_position.z)
		c.update_creature(delta, _side_t, lamp_pos, _lighthouse.get_rock_radius_at, _cam.global_position, top_x_edge)

		if c.consume_attack_impact():
			_on_pane_cracked(false)
			if _game_over:
				return

		if c.reached_target:
			if not c.has_attack_impacted():
				_on_pane_cracked(false)
				if _game_over:
					return
			c.queue_free()
			_creatures.remove_at(ci)
		elif c.dead:
			c.queue_free()
			_creatures.remove_at(ci)
		else:
			var post_hidden_beyond_horizon := _is_side_view and c.get_side_horizon_alpha() <= 0.05
			var deflected := false
			if (not _is_swinging) and (not post_hidden_beyond_horizon) and _beam.is_burning and (not c.dying) and (not c.is_submerged()) and (not c.is_burnable_in_view(_is_side_view)):
				for pt in c.get_deflect_test_points(_is_side_view):
					if _beam.is_screen_circle_in_beam(pt, c.hit_radius, _cam):
						deflected = true
						break

			if deflected:
				var spark_pos := c.get_deflect_spark_pos(_is_side_view)
				var rebound := lamp_pos - spark_pos
				var spark_n := 0
				if not c.was_deflected:
					c.was_deflected = true
					spark_n = 3
				else:
					c.deflect_spark_accum += delta * 32.0
					spark_n = int(c.deflect_spark_accum)
					c.deflect_spark_accum -= float(spark_n)
				if spark_n > 0:
					_particles.spawn_deflect_sparks(spark_pos, rebound, spark_n)
				if c.deflect_tink_cooldown <= 0.0:
					c.deflect_tink_cooldown = 0.6
					_sound.play_tink()
			else:
				c.was_deflected = false
				c.deflect_spark_accum = 0.0

			if not c.dying:
				max_danger_close = maxf(max_danger_close, c.get_danger_close_01(lamp_pos, _lighthouse.get_rock_radius_at))
				var ap_str := c.get_approach_audio_strength()
				if c.is_surface_type():
					drifter_audio_sq += ap_str * ap_str
				elif c.is_flying_type():
					moth_audio_sq += ap_str * ap_str
				elif c.is_underwater_type():
					lurker_audio_sq += ap_str * ap_str

				# Soft amber edge vignette for off-screen and other-view threats
				if not c._dawn_sinking:
					var wpos := c.get_warning_world_pos()
					var local_p := cam_inv * wpos
					var is_behind := local_p.z >= -0.01
					var sp := _cam.unproject_position(wpos) if not is_behind else Vector2.ZERO
					var is_offscreen := is_behind or sp.x < 0.0 or sp.x > vp_size.x or sp.y < 0.0 or sp.y > vp_size.y
					var horiz_x_norm := 0.0
					if not is_behind:
						horiz_x_norm = clampf((sp.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0, -0.88, 0.88)
					elif absf(local_p.x) >= 0.5:
						horiz_x_norm = signf(local_p.x) * 0.88

					var dir_2d := Vector2(local_p.x, -local_p.y)
					if dir_2d.length_squared() < 0.0001:
						dir_2d = Vector2(0.0, 1.0)

					var emit_warning := false
					var edge_mode := "auto"
					if c.is_flying_type():
						if (not _is_side_view) or is_offscreen or post_hidden_beyond_horizon:
							emit_warning = true
							edge_mode = "top"
					elif c.is_underwater_type():
						if (not _is_side_view) or is_offscreen or post_hidden_beyond_horizon:
							emit_warning = true
							edge_mode = "bottom"
					elif c.is_surface_type():
						if is_offscreen or post_hidden_beyond_horizon:
							emit_warning = true
							edge_mode = "auto"
						elif _is_side_view and not c.is_submerged():
							var xz := Vector2(c.global_position.x, c.global_position.z).length()
							if deflected or xz <= 18.0:
								emit_warning = true
								edge_mode = "top"

					if emit_warning:
						edge_warnings.append({
							"id": c.get_instance_id(),
							"edge_mode": edge_mode,
							"dir": dir_2d,
							"screen_x_norm": horiz_x_norm,
							"closeness": c._closeness_01,
							"phase": c._phase,
						})

			# Tutorial Space-keycap prompt position for wrong-view creatures (Night 0 only)
			if _current_night == 0 and not _is_swinging and not c.dying and not post_hidden_beyond_horizon:
				var need_tut_pos := deflected
				if not need_tut_pos:
					if not _is_side_view:
						if c.is_flying_type():
							need_tut_pos = true
						elif c.kind == Creature.Type.EEL and c.global_position.distance_to(lamp_pos) <= side_reach:
							need_tut_pos = true
					else:
						if c.is_surface_type() and not c.is_submerged():
							var xz := Vector2(c.global_position.x, c.global_position.z).length()
							if xz <= 18.0:
								need_tut_pos = true
				if need_tut_pos:
					var mpos := c.get_marker_world_pos(_is_side_view)
					if not _cam.is_position_behind(mpos):
						tutorial_markers.append({
							"pos": _cam.unproject_position(mpos),
						})
		ci -= 1

	_danger_close_smooth = lerpf(_danger_close_smooth, max_danger_close, clampf(delta * 6.0, 0.0, 1.0))
	_update_proximity_dread(max_danger_close, delta, false)
	_beam.danger_flicker_strength = _danger_close_smooth
	_lighthouse.set_lamp_flare(_beam.get_lamp_flare_strength(), false, _danger_close_smooth)
	_hud.set_danger_close(_danger_close_smooth)
	_sound.set_approach_levels(
		clampf(sqrt(drifter_audio_sq), 0.0, 1.0),
		clampf(sqrt(moth_audio_sq), 0.0, 1.0),
		clampf(sqrt(lurker_audio_sq), 0.0, 1.0)
	)
	if _underwater_atmo:
		var lurker_disturbances: Array[Dictionary] = []
		var repulsors: Array[Vector4] = []
		for c in _creatures:
			if c.dead or c.dying or c._emerge_body_alpha <= 0.05 or c.get_effective_side_vis() <= 0.05:
				continue
			if c.kind == Creature.Type.LURKER:
				var lpos := c.get_eel_center_world_pos()
				lurker_disturbances.append({"pos": lpos, "vel": c.get_current_velocity()})
				repulsors.append(Vector4(lpos.x, lpos.y, lpos.z, 8.8))
			elif c.is_surface_type() and (c.is_submerged() or c.kind == Creature.Type.GLOOM_RAY):
				repulsors.append(Vector4(c.global_position.x, c.global_position.y - 1.5, c.global_position.z, 4.5))
		for t in _tentacles:
			if is_instance_valid(t) and t.is_attacking_visible():
				var tp := t.global_position
				repulsors.append(Vector4(tp.x, -4.0, tp.z, 6.2))
		if _kraken_head and _kraken_head.visible and _kraken_head_exposed:
			var hp := _kraken_head.global_position
			repulsors.append(Vector4(hp.x, -3.0, hp.z, 7.5))
		_underwater_atmo.update_creature_disturbances(delta, lurker_disturbances, repulsors)

	# Update flotsam & check screen-space beam burn
	var fi := _flotsams.size() - 1
	while fi >= 0:
		var f := _flotsams[fi]
		var can_hit_f := (not _is_swinging) and _beam.is_burning and f.is_burnable_in_view(_is_side_view)
		var f_in_beam := false
		if can_hit_f:
			f_in_beam = _beam.is_screen_circle_in_beam(f.global_position, f.hit_radius, _cam)

		f.is_burning_now = f_in_beam
		if f_in_beam:
			active_burn_weight += 0.65
			if f.add_burn_time(delta):
				_on_flotsam_broken(f)

		f.update_flotsam(delta, _side_t)
		if f.broken or f.expired:
			f.queue_free()
			_flotsams.remove_at(fi)
		else:
			var f_deflected := false
			if (not _is_swinging) and _beam.is_burning and (not f.is_burnable_in_view(_is_side_view)):
				f_deflected = _beam.is_screen_circle_in_beam(f.global_position, f.hit_radius, _cam)

			if f_deflected:
				var spark_pos := f.get_deflect_spark_pos(_is_side_view)
				var rebound := lamp_pos - spark_pos
				var spark_n := 0
				if not f.was_deflected:
					f.was_deflected = true
					spark_n = 3
				else:
					f.deflect_spark_accum += delta * 32.0
					spark_n = int(f.deflect_spark_accum)
					f.deflect_spark_accum -= float(spark_n)
				if spark_n > 0:
					_particles.spawn_deflect_sparks(spark_pos, rebound, spark_n)
				if f.deflect_tink_cooldown <= 0.0:
					f.deflect_tink_cooldown = 0.6
					_sound.play_tink()

				if _current_night == 0:
					var suppress_tutorial_marker := (_tutorial_step == TutorialStep.STEP_7_BARREL and f.is_sinking and not _is_side_view)
					if not suppress_tutorial_marker:
						var mpos := f.get_marker_world_pos()
						if not _cam.is_position_behind(mpos):
							tutorial_markers.append({
								"pos": _cam.unproject_position(mpos),
							})
			else:
				f.was_deflected = false
				f.deflect_spark_accum = 0.0
		fi -= 1

	# Update Kraken boss fight (Night 3)
	if _current_night == 3:
		active_burn_weight += _update_kraken(delta, burn_dps, edge_warnings)
		if _game_over or _victory_started:
			_sound.set_burning_hiss(0.0)
			_sound.set_approach_levels(0.0, 0.0, 0.0)
			return

	_hud.update_edge_warnings(edge_warnings)
	if _current_night == 0:
		_update_tutorial(tutorial_markers, lamp_pos, side_reach)
	_sound.set_burning_hiss(minf(1.0, active_burn_weight * 0.65))
	_sync_sea_uniforms()
	_sync_storm_atmosphere(delta)


func _toggle_view() -> void:
	_is_side_view = not _is_side_view
	_swing_from = _side_t
	_swing_to = 1.0 if _is_side_view else 0.0
	_swing_elapsed = 0.0
	_is_swinging = true
	_sound.play_whoosh()


func _compute_gameplay_cam_params(t: float) -> Dictionary:
	var elev_k0 := lerpf(deg_to_rad(55.0), deg_to_rad(51.0), _kraken_cam_t)
	var elev_g := lerpf(elev_k0, deg_to_rad(0.0), t)
	var dist_k0 := lerpf(44.0, 54.0, _kraken_cam_t)
	var dist_k1 := lerpf(50.0, 55.0, _kraken_cam_t)
	var dist_g := lerpf(dist_k0, dist_k1, t)
	var tz_k0 := lerpf(-1.0, -2.8, _kraken_cam_t)
	var base_target_g := Vector3(0.0, lerpf(1.0, 0.0, t), lerpf(tz_k0, 0.0, t))
	return {"elev": elev_g, "dist": dist_g, "target": base_target_g}


func _apply_camera(t: float) -> void:
	# Interpolate spherical elevation from 55° (above) to 0° (side waterline), or scenic dawn vista
	# Pull back slightly during Kraken fight so head, all four tentacles, and island stay in frame
	var elev_g: float
	var dist_g: float
	var base_target_g: Vector3
	var start_side_t := t
	if _dawn_cam_glide_active:
		elev_g = _dawn_cam_start_elev
		dist_g = _dawn_cam_start_dist
		base_target_g = _dawn_cam_start_target
		start_side_t = _dawn_cam_start_side_t
	else:
		var gp := _compute_gameplay_cam_params(t)
		elev_g = float(gp["elev"])
		dist_g = float(gp["dist"])
		base_target_g = gp["target"] as Vector3

	var elev := lerpf(elev_g, deg_to_rad(13.0), _dawn_cam_t)
	var dist := lerpf(dist_g, 44.0, _dawn_cam_t)
	var base_target := base_target_g.lerp(Vector3(0.0, 3.6, -4.0), _dawn_cam_t)
	var target := base_target + _cam_lean

	var pos := target + Vector3(0.0, sin(elev) * dist, cos(elev) * dist)
	if _shake_timer > 0.0:
		var s := _shake_amp * (_shake_timer / maxf(0.01, _shake_dur))
		pos += Vector3(randf_range(-s, s), randf_range(-s, s), 0.0)

	# In side view (t = 1), camera never rises above sea level (y <= 0)
	var max_y_g := lerpf(1.0, 0.0, start_side_t) + sin(elev_g) * dist_g + (1.0 - start_side_t) * 4.0
	var max_y := lerpf(max_y_g, 32.0, _dawn_cam_t)
	pos.y = minf(pos.y, max_y)

	_cam.position = pos
	_cam.look_at(target, Vector3.UP)


func _clear_world_entities() -> void:
	for c in _creatures:
		c.queue_free()
	_creatures.clear()
	for f in _flotsams:
		f.queue_free()
	_flotsams.clear()
	for t in _tentacles:
		if is_instance_valid(t):
			t.queue_free()
	_tentacles.clear()
	if _kraken_head:
		_kraken_head.queue_free()
		_kraken_head = null
	_particles.clear_all()


func _enter_menu(run_prewarm: bool = false) -> void:
	_clear_world_entities()
	_in_menu = true
	_game_over = false
	_dawn_started = false
	_dawn_card_active = false
	_dawn_card_elapsed = 0.0
	_dawn_cam_glide_active = false
	_dawn_cam_t = 0.0
	_victory_started = false
	_victory_beam_fade = 1.0
	_victory_chord_played = false
	_victory_cam_orbit_angle = 0.0
	_night_fall_t = 0.0
	_night_creatures_burned = 0
	_night_upgrades_found = 0
	_mouse_held = false
	_shake_timer = 0.0
	_tutorial_step = TutorialStep.NONE
	_tutorial_eel = null
	_tutorial_barrel = null
	_kraken_arrival_active = false
	_kraken_arrival_time = 0.0
	_kraken_calm_t = 0.0
	_kraken_cam_t = 0.0
	_kraken_final_phase = false
	_kraken_head_exposed = false
	_head_expose_t = 0.0
	_apply_kraken_calm(0.0)

	_is_side_view = false
	_side_t = 0.0
	_is_swinging = false
	_cam_lean = Vector3.ZERO
	_apply_camera(0.0)
	_lighthouse.set_side_transition(0.0)
	_lighthouse.reset_panes()
	_lighthouse.set_lamp_flare(0.0, false)
	_sea_mat.set_shader_parameter("side_cut", 0.0)
	_sea_mat.set_shader_parameter("victory_orbit", 0.0)
	_underwater_bg.visible = false
	_underwater_bg_mat.set_shader_parameter("side_t", 0.0)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(0.0)
	_sound.set_sea_level(0.0)
	_sound.set_burning_hiss(0.0)
	_sound.set_approach_levels(0.0, 0.0, 0.0)
	_sound.stop_dawn_chord()
	_sound.set_dawn_calm(0.0)
	if _seabirds:
		_seabirds.update_birds(0.0, 0.0)
	_danger_close_smooth = 0.0
	_surge_timer = SURGE_WAVE_INTERVAL
	_surge_spawns_remaining = 0
	_surge_spawn_cooldown = 0.0
	_group_spawns_remaining = 0
	_group_spawn_cooldown = 0.0

	_beam.touchpad_mode = _touchpad_mode
	_beam.reset_state()
	_beam.update_beam(0.0, _lighthouse.get_lamp_world_pos(), _cam, Vector2.ZERO, false, false, true, false)
	if _storm_atmo:
		_storm_atmo.reset_storm()
	_sync_sea_uniforms()
	_apply_dawn_visuals(0.0)
	_sync_storm_atmosphere(0.0)
	_hud.show_main_menu(_has_completed_run)

	if run_prewarm and not _prewarm_done:
		_start_prewarm()


func _start_prewarm() -> void:
	_prewarm_active = true
	_prewarm_stage = 0
	_prewarm_stage_timer = 0.0
	_prewarm_stage_frames = 0

	# Spawn one of each creature (including new models & burn shader), flotsam, tentacle, and head
	var eel_c := _spawn_creature(Creature.Type.DRIFTER, Vector3(-12.0, 0.0, 3.0), Vector3.ZERO)
	eel_c.is_burning_now = true
	eel_c.apply_burn_damage(999.0)
	_spawn_creature(Creature.Type.EEL, Vector3(-11.0, -5.5, 0.0), Vector3(-4.2, -5.0, 0.0))
	_spawn_creature(Creature.Type.MOTH, Vector3(10.0, 7.5, 0.0), _lighthouse.get_lamp_world_pos())
	_spawn_creature(Creature.Type.EMBER_MOTH, Vector3(8.0, 6.5, 1.0), _lighthouse.get_lamp_world_pos())
	_spawn_creature(Creature.Type.MOSSBACK, Vector3(13.0, 0.0, 4.0), Vector3.ZERO)
	_spawn_creature(Creature.Type.SKITTER, Vector3(-13.0, 0.0, -2.0), Vector3.ZERO)
	_spawn_creature(Creature.Type.GLOOM_RAY, Vector3(11.0, -0.18, -3.5), Vector3.ZERO)
	for c in _creatures:
		c.skip_emergence()

	var f := Flotsam.new()
	add_child(f)
	f.setup(Flotsam.Kind.BARREL, Vector3(11.0, 0.0, 2.0))
	f.update_flotsam(0.4, 1.0)
	_flotsams.append(f)

	var pre_t := KrakenTentacleBoss.new()
	add_child(pre_t)
	pre_t.setup_at(Vector3(11.5, 0.0, 0.0), 20.0, 20.0, 1.0, false)
	pre_t.set_prewarm_pose(1.0)
	_tentacles.append(pre_t)

	_kraken_head = KrakenHead.new()
	add_child(_kraken_head)
	_kraken_head.position = Vector3(0.0, -1.6, -15.5)
	_kraken_head.scale = Vector3.ONE * KRAKEN_HEAD_SCALE

	_particles.spawn_waterline_sparks(Vector3(7.0, 0.05, 0.0), 1.0, 6)
	_particles.spawn_ash_burst(Vector3(-8.0, 1.5, 0.0), 6)
	_particles.spawn_smoulder(Vector3(-8.0, 1.5, 0.0), 2, 2)
	_particles.spawn_steam(Vector3(-8.0, 1.5, 0.0), 2, 1.0)
	_particles.spawn_kill_flash(Vector3(-8.0, 1.5, 0.0), 1.0)

	_apply_prewarm_frame(0.0, 1.0)


func _update_prewarm(delta: float) -> void:
	if _prewarm_stage_frames >= 1 and _prewarm_stage_timer >= PREWARM_STAGE_TIME:
		_prewarm_stage += 1
		_prewarm_stage_timer = 0.0
		_prewarm_stage_frames = 0
		if _prewarm_stage >= 3:
			_finish_prewarm()
			return

	var stage_side_t := 1.0
	if _prewarm_stage == 1:
		stage_side_t = 0.5
	elif _prewarm_stage >= 2:
		stage_side_t = 0.0

	_apply_prewarm_frame(minf(delta, 0.05), stage_side_t)
	_prewarm_stage_frames += 1
	_prewarm_stage_timer += delta


func _apply_prewarm_frame(step_delta: float, stage_side_t: float) -> void:
	_side_t = stage_side_t
	_is_side_view = stage_side_t > 0.5
	_cam_lean = Vector3.ZERO
	_apply_camera(_side_t)
	_lighthouse.set_side_transition(_side_t)
	_lighthouse.set_lamp_flare(0.75, false)
	_sea_mat.set_shader_parameter("side_cut", _side_t)
	_underwater_bg.visible = _side_t > 0.01
	_underwater_bg_mat.set_shader_parameter("side_t", _side_t)
	if _underwater_atmo:
		_underwater_atmo.set_gameplay_active(false)
		_underwater_atmo.set_side_transition(_side_t)
	_sound.set_sea_level(0.0)
	_sound.set_burning_hiss(0.0)

	_beam.update_beam_prewarm(_lighthouse.get_lamp_world_pos(), _cam, _is_side_view)

	var lamp_pos := _lighthouse.get_lamp_world_pos()
	for c in _creatures:
		c.update_creature(step_delta, _side_t, lamp_pos, _lighthouse.get_rock_radius_at)
	for f in _flotsams:
		f.update_flotsam(step_delta, _side_t)
	for t in _tentacles:
		if is_instance_valid(t):
			t.update_tentacle(step_delta, _side_t)
	_sync_sea_uniforms()
	_sync_storm_atmosphere(step_delta)


func _finish_prewarm() -> void:
	_prewarm_active = false
	_prewarm_done = true
	_clear_world_entities()

	_is_side_view = false
	_side_t = 0.0
	_is_swinging = false
	_cam_lean = Vector3.ZERO
	_apply_camera(0.0)
	_lighthouse.set_side_transition(0.0)
	_lighthouse.set_lamp_flare(0.0, false)
	_sea_mat.set_shader_parameter("side_cut", 0.0)
	_underwater_bg.visible = false
	_underwater_bg_mat.set_shader_parameter("side_t", 0.0)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(0.0)
	_sound.set_sea_level(0.0)
	_sound.set_burning_hiss(0.0)
	_beam.reset_state()
	_beam.update_beam(0.0, _lighthouse.get_lamp_world_pos(), _cam, Vector2.ZERO, false, false, true, false)
	_sync_sea_uniforms()
	_sync_storm_atmosphere(0.0)


func _start_new_run(start_night: int = 1) -> void:
	if _prewarm_active:
		_finish_prewarm()
	_clear_world_entities()

	_in_menu = false
	_hud.hide_main_menu()
	_hud.set_gameplay_hud_visible(true)

	_is_side_view = false
	_side_t = 0.0
	_is_swinging = false
	_cam_lean = Vector3.ZERO
	_apply_camera(0.0)
	_lighthouse.set_side_transition(0.0)
	_sea_mat.set_shader_parameter("side_cut", 0.0)
	_sea_mat.set_shader_parameter("victory_orbit", 0.0)
	_underwater_bg.visible = false
	_underwater_bg_mat.set_shader_parameter("side_t", 0.0)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(0.0)
	_sound.set_sea_level(0.0)
	_sound.set_approach_levels(0.0, 0.0, 0.0)

	_current_night = 0 if start_night == 0 else 1
	_night_time = 0.0
	_night_fall_t = 0.0
	_dawn_cam_glide_active = false
	_dawn_cam_t = 0.0
	_panes_left = 5
	_things_burned = 0
	_night_creatures_burned = 0
	_night_upgrades_found = 0
	_game_over = false
	_dawn_started = false
	_dawn_card_active = false
	_dawn_card_elapsed = 0.0
	_victory_started = false
	_victory_beam_fade = 1.0
	_victory_chord_played = false
	_victory_cam_orbit_angle = 0.0
	_dawn_elapsed = 0.0
	_dawn_screen_shown = false
	_tutorial_step = TutorialStep.NONE
	_tutorial_step_time = 0.0
	_tutorial_eel = null
	_tutorial_barrel = null

	_kraken_hp = KRAKEN_MAX_HP
	_severed_count = 0
	_kraken_head_hit_cd = 0.0
	_kraken_arrival_active = false
	_kraken_arrival_time = 0.0
	_kraken_calm_t = 0.0
	_kraken_cam_t = 0.0
	_kraken_final_phase = false
	_kraken_head_exposed = false
	_head_expose_t = 0.0
	_head_flank_sign = 1.0
	_head_attack_timer = HEAD_ATTACK_INTERVAL
	_head_burn_smoulder_accum = 0.0
	_head_burn_steam_accum = 0.0
	_head_steam_sfx_cd = 0.0
	_head_was_burning = false
	_head_was_deflected = false
	_head_deflect_tink_cd = 0.0
	_head_deflect_spark_accum = 0.0
	_apply_kraken_calm(0.0)

	_spawn_timer = 0.55
	_first_spawn_done = false
	_wave_mossback_spawned = 0
	_flotsam_timer = 14.0 * randf_range(0.7, 1.3)
	_surge_timer = SURGE_WAVE_INTERVAL
	_surge_spawns_remaining = 0
	_surge_spawn_cooldown = 0.0
	_group_spawns_remaining = 0
	_group_spawn_cooldown = 0.0
	_danger_close_smooth = 0.0
	_mouse_held = false
	_shake_timer = 0.0

	_lighthouse.reset_panes()
	_beam.touchpad_mode = _touchpad_mode
	_beam.reset_state()
	_hud.reset_hud()
	_sound.stop_dawn_chord()
	_sound.set_dawn_calm(0.0)
	if _seabirds:
		_seabirds.update_birds(0.0, 0.0)
	if _storm_atmo:
		_storm_atmo.reset_storm()
	if _underwater_atmo:
		_underwater_atmo.reset_atmosphere()
		_underwater_atmo.set_gameplay_active(true)
	_apply_dawn_visuals(0.0)

	if start_night == 0:
		_begin_tutorial()
	elif start_night == 3:
		_begin_night_3()
		_night_fall_t = 0.0
		_dawn_cam_t = 0.0
		_apply_dawn_visuals(0.0)
		_hud.show_night_banner("NIGHT 3 - SOMETHING VAST STIRS BELOW", false)


func _begin_tutorial() -> void:
	_current_night = 0
	_hud.show_night_banner("", false)
	_hud.set_tutorial_skip_visible(true)
	_enter_tutorial_step(TutorialStep.STEP_1_DRIFTER)


func _skip_tutorial_to_night_1() -> void:
	if _current_night != 0 or _in_menu:
		return
	_clear_world_entities()
	_tutorial_step = TutorialStep.NONE
	_tutorial_eel = null
	_tutorial_barrel = null
	_dawn_started = false
	_dawn_card_active = false
	_dawn_card_elapsed = 0.0
	_dawn_cam_glide_active = false
	_dawn_cam_t = 0.0
	_dawn_elapsed = 0.0
	_night_fall_t = 0.0
	_mouse_held = false

	_is_side_view = false
	_side_t = 0.0
	_is_swinging = false
	_cam_lean = Vector3.ZERO
	_apply_camera(0.0)
	_lighthouse.set_side_transition(0.0)
	_sea_mat.set_shader_parameter("side_cut", 0.0)
	_underwater_bg.visible = false
	_underwater_bg_mat.set_shader_parameter("side_t", 0.0)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(0.0)
	_sound.set_sea_level(0.0)
	_sound.set_burning_hiss(0.0)
	_sound.set_approach_levels(0.0, 0.0, 0.0)
	_sound.stop_dawn_chord()
	_sound.set_dawn_calm(0.0)
	if _seabirds:
		_seabirds.update_birds(0.0, 0.0)
	_danger_close_smooth = 0.0
	_surge_timer = SURGE_WAVE_INTERVAL
	_surge_spawns_remaining = 0
	_surge_spawn_cooldown = 0.0
	_group_spawns_remaining = 0
	_group_spawn_cooldown = 0.0

	_current_night = 1
	_night_time = 0.0
	_panes_left = 5
	_things_burned = 0
	_night_creatures_burned = 0
	_night_upgrades_found = 0
	_spawn_timer = 0.55
	_first_spawn_done = false
	_wave_mossback_spawned = 0
	_flotsam_timer = 14.0 * randf_range(0.7, 1.3)

	_lighthouse.reset_panes()
	_beam.reset_state()
	_hud.reset_hud()
	if _storm_atmo:
		_storm_atmo.reset_storm()
	_apply_dawn_visuals(0.0)


func _enter_tutorial_step(step: int) -> void:
	_tutorial_step = step
	_tutorial_step_time = 0.0
	_hud.clear_tutorial_hint()

	match step:
		TutorialStep.STEP_1_DRIFTER:
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.MOUSE_LMB, "to burn enemies with light.")
			var c := _spawn_creature_returning(Creature.Type.DRIFTER, Vector3(18.8, 0.0, 6.8), Vector3.ZERO)
			c.speed = 0.75
			c.tutorial_harmless = true

		TutorialStep.STEP_2_TWO_DRIFTERS:
			var c1 := _spawn_creature_returning(Creature.Type.DRIFTER, Vector3(-22.0, 0.0, 3.0), Vector3.ZERO)
			c1.speed = 1.1
			c1.tutorial_harmless = true
			var c2 := _spawn_creature_returning(Creature.Type.DRIFTER, Vector3(22.0, 0.0, -3.0), Vector3.ZERO)
			c2.speed = 1.1
			c2.tutorial_harmless = true

		TutorialStep.STEP_3_EEL_ABOVE:
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.SPACE_KEYCAP, "to switch views.")
			if _is_side_view:
				_toggle_view()
			var eel := _spawn_creature_returning(Creature.Type.EEL, Vector3(-12.0, -22.8, 0.0), Vector3(-4.2, -4.5, 0.0))
			eel.speed = 1.45
			eel.tutorial_harmless = true
			_tutorial_eel = eel

		TutorialStep.STEP_4_EEL_SIDE:
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.NONE, "Aim down to burn enemies underwater.", true)
			if _tutorial_eel and is_instance_valid(_tutorial_eel):
				_tutorial_eel.tutorial_harmless = true

		TutorialStep.STEP_5_MOTH:
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.NONE, "Aim up to burn flying enemies.", true)
			var moth := _spawn_creature_returning(Creature.Type.MOTH, Vector3(15.5, 17.5, 0.0), _lighthouse.get_lamp_world_pos())
			moth.speed = 1.65
			moth.tutorial_harmless = true

		TutorialStep.STEP_6_DRIFTER_SIDE:
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.SPACE_KEYCAP, "to go back up for enemies on the surface.", true)
			var d := _spawn_creature_returning(Creature.Type.DRIFTER, Vector3(-16.0, 0.0, 1.5), Vector3.ZERO)
			d.speed = 0.85
			d.tutorial_harmless = true

		TutorialStep.STEP_7_BARREL:
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.NONE, "Break flotsam for upgrades.")
			var f := Flotsam.new()
			add_child(f)
			f.setup(Flotsam.Kind.BARREL, Vector3(9.8, 0.0, 2.0))
			f.tutorial_surface_immune = true
			f.float_duration = Flotsam.FLOAT_DURATION * 0.75
			_flotsams.append(f)
			_tutorial_barrel = f

		TutorialStep.STEP_8_DAWN:
			_hud.clear_tutorial_hint()
			_hud.set_tutorial_skip_visible(false)
			_hud.set_tutorial_caption(GameHUD.CaptionIcon.NONE, "Survive until dawn.")
			if _is_side_view:
				_toggle_view()
			_begin_dawn()


func _update_tutorial(markers: Array[Dictionary], lamp_pos: Vector3, side_reach: float) -> void:
	match _tutorial_step:
		TutorialStep.STEP_1_DRIFTER:
			if _creatures.is_empty():
				_enter_tutorial_step(TutorialStep.STEP_2_TWO_DRIFTERS)
				return
			if not _is_side_view and not _is_swinging:
				var tip_world := lamp_pos + _beam.aim_dir * (_beam.current_reach * 0.86)
				if not _cam.is_position_behind(tip_world):
					var tip_2d := _cam.unproject_position(tip_world) + Vector2(18.0, -18.0)
					_hud.update_tutorial_hint(GameHUD.HintKind.MOUSE_LMB, tip_2d, _is_burn_active())
				else:
					_hud.clear_tutorial_hint()
			elif _is_side_view and not _is_swinging and markers.size() > 0:
				_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, (markers[0]["pos"] as Vector2) + Vector2(44.0, 0.0))
			else:
				_hud.clear_tutorial_hint()

		TutorialStep.STEP_2_TWO_DRIFTERS:
			if _creatures.is_empty():
				_enter_tutorial_step(TutorialStep.STEP_3_EEL_ABOVE)
				return
			if _is_side_view and not _is_swinging and markers.size() > 0:
				_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, (markers[0]["pos"] as Vector2) + Vector2(44.0, 0.0))
			else:
				_hud.clear_tutorial_hint()

		TutorialStep.STEP_3_EEL_ABOVE:
			if _is_side_view:
				_enter_tutorial_step(TutorialStep.STEP_4_EEL_SIDE)
				return
			if not _is_swinging and _tutorial_eel and is_instance_valid(_tutorial_eel):
				if _tutorial_eel.global_position.distance_to(lamp_pos) <= side_reach:
					var mpos := _tutorial_eel.get_marker_world_pos(false)
					if not _cam.is_position_behind(mpos):
						var sp := _cam.unproject_position(mpos) + Vector2(44.0, 0.0)
						_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, sp)
						return
			_hud.clear_tutorial_hint()

		TutorialStep.STEP_4_EEL_SIDE:
			if _creatures.is_empty():
				_enter_tutorial_step(TutorialStep.STEP_5_MOTH)
				return
			if not _is_side_view and not _is_swinging and markers.size() > 0:
				_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, (markers[0]["pos"] as Vector2) + Vector2(44.0, 0.0))
			else:
				_hud.clear_tutorial_hint()

		TutorialStep.STEP_5_MOTH:
			if _creatures.is_empty():
				_enter_tutorial_step(TutorialStep.STEP_6_DRIFTER_SIDE)
				return
			if not _is_side_view and not _is_swinging and markers.size() > 0:
				_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, (markers[0]["pos"] as Vector2) + Vector2(44.0, 0.0))
			else:
				_hud.clear_tutorial_hint()

		TutorialStep.STEP_6_DRIFTER_SIDE:
			if not _is_side_view and _creatures.is_empty():
				_enter_tutorial_step(TutorialStep.STEP_7_BARREL)
				return
			if _is_side_view and not _is_swinging and markers.size() > 0:
				_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, (markers[0]["pos"] as Vector2) + Vector2(44.0, 0.0))
			else:
				_hud.clear_tutorial_hint()

		TutorialStep.STEP_7_BARREL:
			if _flotsams.is_empty():
				_enter_tutorial_step(TutorialStep.STEP_8_DAWN)
				return
			if _tutorial_barrel and is_instance_valid(_tutorial_barrel):
				if _tutorial_barrel.is_sinking:
					_hud.set_tutorial_caption(GameHUD.CaptionIcon.SPACE_KEYCAP, "to chase it down.")
				if _tutorial_barrel.is_sinking and not _is_side_view and not _is_swinging:
					var mpos := _tutorial_barrel.get_marker_world_pos()
					if not _cam.is_position_behind(mpos):
						_hud.update_tutorial_hint(GameHUD.HintKind.DOWN_ARROW_AND_SPACE, _cam.unproject_position(mpos))
						return
				elif not _tutorial_barrel.is_sinking and _is_side_view and not _is_swinging and markers.size() > 0:
					_hud.update_tutorial_hint(GameHUD.HintKind.SPACE_KEYCAP, (markers[0]["pos"] as Vector2) + Vector2(44.0, 0.0))
					return
			_hud.clear_tutorial_hint()


func _spawn_creature_returning(kind: Creature.Type, pos: Vector3, target: Vector3) -> Creature:
	var c := Creature.new()
	add_child(c)
	c.setup(kind, pos, target)
	c.speed_scale = TOUCHPAD_CREATURE_SPEED_SCALE if _touchpad_mode else 1.0
	_creatures.append(c)
	return c


func _next_creature_spawn_delay() -> float:
	if _current_night == 1:
		var base := TOUCHPAD_NIGHT_1_SPAWN_INTERVAL if _touchpad_mode else MOUSE_NIGHT_1_SPAWN_INTERVAL
		return base * randf_range(0.7, 1.3)
	elif _current_night == 2:
		return 2.15 * randf_range(0.7, 1.3)
	# Night 3 (Kraken fight): occasional single enemies so the Kraken remains the focus
	if _kraken_final_phase:
		return 14.0 * randf_range(0.85, 1.15)
	var k_interval := lerpf(12.0, 9.0, float(mini(_severed_count, KRAKEN_TENTACLE_COUNT)) / float(KRAKEN_TENTACLE_COUNT))
	return k_interval * randf_range(0.85, 1.15)


func _count_active_kind(target_kind: Creature.Type) -> int:
	var n := 0
	for c in _creatures:
		if not c.dead and not c.dying and c.kind == target_kind:
			n += 1
	return n


func _roll_creature_kind(allow_swarm_types: bool = true) -> Creature.Type:
	if _current_night == 1 and _night_time < 8.0:
		return Creature.Type.DRIFTER

	# Guarantee at least 1 Mossback early in Night 2+ wave
	if _current_night >= 2 and _night_time >= 8.0 and _wave_mossback_spawned == 0 and _count_active_kind(Creature.Type.MOSSBACK) < 2:
		return Creature.Type.MOSSBACK

	var roll := randf()
	if roll < 0.54:
		var s_roll := randf()
		if _current_night >= 2:
			# Night 2 & 3: mix Shadow Eel, Mossback (1-2 per wave), Skitter groups, and Gloom Ray on surface
			if _wave_mossback_spawned < 2 and _count_active_kind(Creature.Type.MOSSBACK) < 2 and s_roll < 0.20:
				return Creature.Type.MOSSBACK
			elif allow_swarm_types and s_roll < 0.46:
				return Creature.Type.SKITTER
			elif s_roll < 0.68:
				return Creature.Type.GLOOM_RAY
			return Creature.Type.DRIFTER
		else:
			# Night 1: Shadow Eels, Gloom Rays, and occasional Skitter packs
			if allow_swarm_types and s_roll < 0.24:
				return Creature.Type.SKITTER
			elif s_roll < 0.44:
				return Creature.Type.GLOOM_RAY
			return Creature.Type.DRIFTER
	elif roll < 0.77:
		return Creature.Type.EEL
	else:
		if allow_swarm_types and randf() < 0.34:
			return Creature.Type.EMBER_MOTH
		return Creature.Type.MOTH


const LATERAL_SPAWN_HALF_ANGLE := deg_to_rad(20.0)


func _pick_lateral_angle(side_sign: float = 0.0, max_offset: float = LATERAL_SPAWN_HALF_ANGLE) -> float:
	var s := side_sign
	if is_zero_approx(s):
		s = -1.0 if randf() < 0.5 else 1.0
	var base := 0.0 if s > 0.0 else PI
	var clamped_off := minf(max_offset, LATERAL_SPAWN_HALF_ANGLE)
	return base + randf_range(-clamped_off, clamped_off)


func _clamp_lateral_angle(ang: float, max_offset: float = LATERAL_SPAWN_HALF_ANGLE) -> float:
	var base := 0.0 if cos(ang) >= 0.0 else PI
	var delta_ang := wrapf(ang - base, -PI, PI)
	var clamped_off := minf(max_offset, LATERAL_SPAWN_HALF_ANGLE)
	return base + clampf(delta_ang, -clamped_off, clamped_off)


func _get_top_down_x_edge(world_y: float, world_z: float) -> float:
	var gp := _compute_gameplay_cam_params(0.0)
	var elev := float(gp["elev"])
	var dist := float(gp["dist"])
	var target := gp["target"] as Vector3
	var cam_y := target.y + sin(elev) * dist
	var cam_z := target.z + cos(elev) * dist
	var d_fwd := (cam_y - world_y) * sin(elev) + (cam_z - world_z) * cos(elev)
	var vp_size := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1280.0, 720.0)
	var aspect := (vp_size.x / vp_size.y) if vp_size.y > 1.0 else (1280.0 / 720.0)
	var fov_rad := deg_to_rad(_cam.fov if _cam else 54.0)
	var tan_half_x := tan(fov_rad * 0.5) * aspect
	return maxf(4.0, d_fwd * tan_half_x)


func _get_top_down_r_edge(ang: float, world_y: float) -> float:
	var gp := _compute_gameplay_cam_params(0.0)
	var elev := float(gp["elev"])
	var dist := float(gp["dist"])
	var target := gp["target"] as Vector3
	var cam_y := target.y + sin(elev) * dist
	var cam_z := target.z + cos(elev) * dist
	var vp_size := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1280.0, 720.0)
	var aspect := (vp_size.x / vp_size.y) if vp_size.y > 1.0 else (1280.0 / 720.0)
	var fov_rad := deg_to_rad(_cam.fov if _cam else 54.0)
	var tan_half_x := tan(fov_rad * 0.5) * aspect
	var num := ((cam_y - world_y) * sin(elev) + cam_z * cos(elev)) * tan_half_x
	var den := absf(cos(ang)) + sin(ang) * cos(elev) * tan_half_x
	return maxf(10.0, num / maxf(0.15, den))


func _spawn_next_creature() -> int:
	if _current_night == 1 and not _first_spawn_done:
		_first_spawn_done = true
		var ang := _pick_lateral_angle()
		_spawn_varied_creature(Creature.Type.DRIFTER, ang, randf_range(-0.4, 0.4), -0.4)
		return 1

	var can_group := (_current_night != 3) and (_current_night > 1 or _night_time >= 8.0) and _group_spawns_remaining <= 0
	var kind := _roll_creature_kind(can_group)

	# Skitter spawns in groups of 3 to 5 in a loose cluster
	if kind == Creature.Type.SKITTER and can_group:
		var sk_n := randi_range(3, 5)
		if _creatures.size() + sk_n <= MAX_CREATURES:
			_group_total_count = sk_n
			_group_member_idx = 0
			_group_base_angle = _pick_lateral_angle(0.0, deg_to_rad(13.0))
			_group_base_dist = randf_range(0.0, 1.2)
			_group_kind = int(Creature.Type.SKITTER)
			_spawn_group_member()
			_group_spawns_remaining = sk_n - 1
			_group_spawn_cooldown = randf_range(0.08, 0.18)
			return sk_n
		kind = Creature.Type.DRIFTER

	# Ember Moth spawns as a light flying swarm wave (4-5)
	if kind == Creature.Type.EMBER_MOTH and can_group:
		var em_n := randi_range(4, 5)
		if _creatures.size() + em_n <= MAX_CREATURES:
			_group_total_count = em_n
			_group_member_idx = 0
			_group_base_angle = _pick_lateral_angle(0.0, deg_to_rad(10.0))
			_group_kind = int(Creature.Type.EMBER_MOTH)
			_spawn_group_member()
			_group_spawns_remaining = em_n - 1
			_group_spawn_cooldown = randf_range(0.18, 0.30)
			return em_n
		kind = Creature.Type.MOTH

	# Occasionally spawn a loose group of 2-3 mixed creatures from left/right sides
	if can_group and kind != Creature.Type.MOSSBACK and randf() < 0.24:
		var group_n := 2 if randf() < 0.65 else 3
		if _creatures.size() + group_n <= MAX_CREATURES:
			_group_total_count = group_n
			_group_member_idx = 0
			_group_base_angle = _pick_lateral_angle()
			_group_base_dist = randf_range(0.0, 1.5)
			_group_kind = int(kind) if randf() < 0.65 else -1
			_spawn_group_member()
			_group_spawns_remaining = group_n - 1
			_group_spawn_cooldown = randf_range(0.32, 0.58)
			return group_n

	if kind == Creature.Type.MOSSBACK:
		_wave_mossback_spawned += 1
	_spawn_varied_creature(kind, _pick_lateral_angle(), randf_range(-0.6, 0.6))
	return 1


func _spawn_group_member() -> void:
	var kind: Creature.Type = _group_kind as Creature.Type if _group_kind >= 0 else _roll_creature_kind(false)
	var idx := _group_member_idx
	_group_member_idx += 1

	var denom := maxf(1.0, float(_group_total_count - 1))
	var frac := float(idx) / denom
	var ang := _group_base_angle
	var flank := lerpf(-1.05, 1.05, frac)
	var extra_d := float(idx) * 1.4
	var override_d := -1.0
	if kind == Creature.Type.SKITTER:
		var ang_offset := (frac - 0.5) * 0.20 + randf_range(-0.04, 0.04)
		ang = _clamp_lateral_angle(_group_base_angle + ang_offset)
		flank = lerpf(-0.42, 0.42, frac) + randf_range(-0.14, 0.14)
		extra_d = _group_base_dist + randf_range(0.0, 1.0) + float(idx) * 0.55
	elif kind == Creature.Type.EMBER_MOTH:
		var ang_offset := (frac - 0.5) * 0.34 + randf_range(-0.06, 0.06)
		ang = _clamp_lateral_angle(_group_base_angle + ang_offset)
		extra_d = float(idx) * 1.1
	else:
		var base_side := 1.0 if cos(_group_base_angle) >= 0.0 else -1.0
		var side_sign := base_side if (idx % 2 == 0) else -base_side
		ang = _pick_lateral_angle(side_sign)
	_spawn_varied_creature(kind, ang, flank, extra_d, override_d)


func _spawn_varied_creature(kind: Creature.Type, ang: float, flank_bias: float = 0.0, extra_dist: float = 0.0, override_dist: float = -1.0) -> void:
	ang = _clamp_lateral_angle(ang)
	match kind:
		Creature.Type.DRIFTER, Creature.Type.MOSSBACK, Creature.Type.SKITTER, Creature.Type.GLOOM_RAY:
			var sy := -0.18 if kind == Creature.Type.GLOOM_RAY else 0.0
			var r_edge := _get_top_down_r_edge(ang, sy)
			var base_margin := randf_range(2.6, 4.4) if kind == Creature.Type.MOSSBACK else (randf_range(2.0, 3.4) if kind == Creature.Type.SKITTER else randf_range(2.4, 4.2))
			var dist := override_dist if override_dist > 0.0 else (r_edge + maxf(1.8, base_margin + extra_dist))
			var c := _spawn_creature(kind, Vector3(cos(ang) * dist, sy, sin(ang) * dist), Vector3.ZERO)
			c.set_flank_bias(flank_bias)
		Creature.Type.EEL:
			var side_sign := -1.0 if cos(ang) < 0.0 else 1.0
			var sy := randf_range(-9.5, -5.0)
			var sz := clampf(sin(ang) * 8.0 - 2.2, -5.2, 0.4)
			var x_top := _get_top_down_x_edge(sy, sz)
			var gp_side := _compute_gameplay_cam_params(1.0)
			var side_cam_z := (gp_side["target"] as Vector3).z + float(gp_side["dist"])
			var vp_size := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1280.0, 720.0)
			var aspect := (vp_size.x / vp_size.y) if vp_size.y > 1.0 else (1280.0 / 720.0)
			var tan_half_x := tan(deg_to_rad(_cam.fov if _cam else 54.0) * 0.5) * aspect
			var x_side := maxf(4.0, (side_cam_z - sz) * tan_half_x)
			var sx := side_sign * (maxf(x_top, x_side) + maxf(1.8, randf_range(2.2, 3.8) + extra_dist * 0.5))
			var ty := randf_range(-6.5, -1.8)
			var rock_r := _lighthouse.get_rock_radius_at(ty)
			var tx := side_sign * maxf(3.8, rock_r * randf_range(0.78, 0.96))
			var tz := clampf(sin(ang) * 2.2 - 0.8, -2.4, 0.15)
			var c := _spawn_creature(kind, Vector3(sx, sy, sz), Vector3(tx, ty, tz))
			c.set_flank_bias(flank_bias)
		Creature.Type.MOTH, Creature.Type.EMBER_MOTH:
			var side_sign := -1.0 if cos(ang) < 0.0 else 1.0
			var sy := randf_range(15.5, 21.5)
			var sz := clampf(sin(ang) * 11.0 - 1.6, -5.0, 2.2)
			var x_top := _get_top_down_x_edge(sy, sz)
			var sx := side_sign * (x_top + maxf(1.8, randf_range(2.2, 3.8) + extra_dist * 0.5))
			var c := _spawn_creature(kind, Vector3(sx, sy, sz), _lighthouse.get_lamp_world_pos())
			c.set_flank_bias(flank_bias)


func _spawn_creature(kind: Creature.Type, pos: Vector3, target: Vector3) -> Creature:
	var c := Creature.new()
	add_child(c)
	c.setup(kind, pos, target)
	c.speed_scale = TOUCHPAD_CREATURE_SPEED_SCALE if _touchpad_mode else 1.0
	_creatures.append(c)
	return c


func _trigger_surge_wave() -> void:
	if _current_night < 1 or _current_night == 3 or _game_over or _dawn_started or _victory_started:
		return
	_wave_mossback_spawned = 0
	_sound.play_foghorn()
	if _storm_atmo:
		_storm_atmo.trigger_surge_mist()
	_surge_angle_offset = 0.0 if randf() < 0.5 else PI
	var total_wave := 4 if _current_night == 1 else 5
	if _creatures.size() < MAX_CREATURES:
		if _current_night >= 2 and _count_active_kind(Creature.Type.MOSSBACK) < 2:
			_wave_mossback_spawned += 1
			var first_side := 1.0 if cos(_surge_angle_offset) >= 0.0 else -1.0
			_spawn_varied_creature(Creature.Type.MOSSBACK, _pick_lateral_angle(first_side), 0.0)
		else:
			_spawn_surge_creature()
	_surge_spawns_remaining = maxi(0, total_wave - 1)
	_surge_spawn_cooldown = 0.42


func _spawn_surge_creature() -> void:
	var idx := _surge_spawns_remaining
	var roll := randf()
	var kind := Creature.Type.DRIFTER
	if roll < 0.50:
		if _current_night >= 2 and _wave_mossback_spawned < 2 and _count_active_kind(Creature.Type.MOSSBACK) < 2 and randf() < 0.30:
			kind = Creature.Type.MOSSBACK
			_wave_mossback_spawned += 1
		elif randf() < 0.30:
			kind = Creature.Type.GLOOM_RAY
		else:
			kind = Creature.Type.DRIFTER
	elif roll < 0.76:
		kind = Creature.Type.LURKER
	else:
		kind = Creature.Type.EMBER_MOTH if randf() < 0.40 else Creature.Type.MOTH

	var base_side := 1.0 if cos(_surge_angle_offset) >= 0.0 else -1.0
	var side_sign := base_side if (idx % 2 == 0) else -base_side
	var ang := _pick_lateral_angle(side_sign)
	var flank := lerpf(-0.9, 0.9, float(idx % 3) / 2.0)
	_spawn_varied_creature(kind, ang, flank)


func _spawn_flotsam() -> void:
	var kind := Flotsam.Kind.BARREL
	if _current_night != 3:
		# Barrel 2x as common as Crate, Raft, Chest (weights: 2, 1, 1, 1)
		var r := randf() * 5.0
		if r < 2.0:
			kind = Flotsam.Kind.BARREL
		elif r < 3.0:
			kind = Flotsam.Kind.CRATE
		elif r < 4.0:
			kind = Flotsam.Kind.RAFT
		else:
			kind = Flotsam.Kind.CHEST

	var side_sign := -1.0 if randf() < 0.5 else 1.0
	var fx := side_sign * randf_range(9.0, 16.0)
	var fz := randf_range(-2.0, 2.0)
	var f := Flotsam.new()
	add_child(f)
	f.setup(kind, Vector3(fx, 0.0, fz))
	_flotsams.append(f)


func _on_flotsam_broken(f: Flotsam) -> void:
	_sound.play_flotsam_break()
	_particles.spawn_flotsam_break(f.global_position, f.get_accent_color())
	_things_burned += 1

	var msg := ""
	match f.kind:
		Flotsam.Kind.BARREL:
			_beam.add_barrel_oil()
			msg = "+OIL!"
		Flotsam.Kind.CRATE:
			if _beam.add_range_upgrade():
				_night_upgrades_found += 1
				msg = "+RANGE!"
			else:
				msg = "RANGE MAXED"
		Flotsam.Kind.RAFT:
			if _beam.add_width_upgrade():
				_night_upgrades_found += 1
				msg = "+WIDTH!"
			else:
				msg = "WIDTH MAXED"
		Flotsam.Kind.CHEST:
			if _beam.add_power_upgrade():
				_night_upgrades_found += 1
				msg = "+POWER!"
			else:
				msg = "POWER MAXED"

	_hud.update_upgrades(_beam.range_level, _beam.width_level, _beam.power_level)
	_hud.update_oil(_beam.oil, BeamController.MAX_OIL, _beam.sputtering)

	if not _cam.is_position_behind(f.global_position):
		var sp := _cam.unproject_position(f.global_position + Vector3(0.0, 0.9, 0.0))
		_hud.spawn_popup(sp, msg, f.get_accent_color().lerp(Color.WHITE, 0.25))


func _trigger_screen_shake(amp: float, dur: float) -> void:
	var current_remaining := 0.0
	if _shake_timer > 0.0:
		current_remaining = _shake_amp * (_shake_timer / maxf(0.01, _shake_dur))
	if amp >= current_remaining:
		_shake_amp = amp
		_shake_dur = dur
		_shake_timer = dur


func _on_pane_cracked(big_shake: bool = false) -> void:
	if _current_night == 0 or _game_over or _dawn_started or _victory_started:
		return
	_panes_left = maxi(0, _panes_left - 1)
	_lighthouse.set_pane_state(_panes_left, false)
	_hud.update_panes(_panes_left)
	_hud.trigger_crack_flash()
	_sound.play_crack()
	if big_shake:
		_sound.play_thump()
		_shake_dur = 0.55
		_shake_timer = 0.55
		_shake_amp = 1.25
	else:
		_shake_dur = 0.28
		_shake_timer = 0.28
		_shake_amp = 0.55

	if _panes_left <= 0:
		_game_over = true
		_has_completed_run = true
		_surge_spawns_remaining = 0
		_group_spawns_remaining = 0
		_danger_close_smooth = 0.0
		_beam.danger_flicker_strength = 0.0
		_lighthouse.extinguish_tower()
		_sound.set_burning_hiss(0.0)
		_sound.set_approach_levels(0.0, 0.0, 0.0)
		_hud.show_lose_screen(_current_night - 1, _things_burned)


func _begin_dawn() -> void:
	_dawn_started = true
	_dawn_elapsed = 0.0
	_dawn_card_active = false
	_dawn_card_elapsed = 0.0
	_dawn_gull_stage = 0
	_dawn_screen_shown = false
	var gp := _compute_gameplay_cam_params(_side_t)
	_dawn_cam_start_elev = float(gp["elev"])
	_dawn_cam_start_dist = float(gp["dist"])
	_dawn_cam_start_target = (gp["target"] as Vector3) + _cam_lean
	_dawn_cam_start_side_t = _side_t
	_dawn_cam_glide_active = true
	_dawn_cam_t = 0.0
	_cam_lean = Vector3.ZERO
	_is_swinging = false
	_is_side_view = false
	_surge_spawns_remaining = 0
	_group_spawns_remaining = 0
	_danger_close_smooth = 0.0
	_beam.danger_flicker_strength = 0.0
	_sound.set_burning_hiss(0.0)
	_sound.set_approach_levels(0.0, 0.0, 0.0)
	_hud.clear_edge_warnings()
	_hud.set_danger_close(0.0)
	_hud.clear_tutorial_hint()
	if _creatures.size() > 0:
		_sound.play_dawn_shriek(1.0, 0.0)
		if _creatures.size() >= 2:
			_sound.play_dawn_shriek(1.18, -3.5)
	_sound.play_dawn_chord()
	for c in _creatures:
		c.start_dawn_sink()
	for f in _flotsams:
		f.is_sinking = true


func _update_dawn(delta: float) -> void:
	if not _dawn_card_active:
		_dawn_elapsed += delta
	var raw_cam := clampf(_dawn_elapsed / DAWN_CAM_GLIDE_DURATION, 0.0, 1.0)
	_dawn_cam_t = raw_cam * raw_cam * (3.0 - 2.0 * raw_cam)
	var side_heal := clampf(_dawn_elapsed / (DAWN_CAM_GLIDE_DURATION * 0.78), 0.0, 1.0)
	var side_eased := side_heal * side_heal * (3.0 - 2.0 * side_heal)
	_side_t = lerpf(_dawn_cam_start_side_t, 0.0, side_eased)
	_apply_camera(_side_t)
	_lighthouse.set_side_transition(_side_t)
	_sea_mat.set_shader_parameter("side_cut", _side_t)
	_underwater_bg.visible = _side_t > 0.01
	_underwater_bg_mat.set_shader_parameter("side_t", _side_t)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(_side_t)
	_sound.set_sea_level(_side_t)

	_beam.update_beam(delta, _lighthouse.get_lamp_world_pos(), _cam, get_viewport().get_mouse_position(), false, _is_side_view, true, false)
	_lighthouse.set_lamp_flare(0.0, false)

	var ci := _creatures.size() - 1
	while ci >= 0:
		var c := _creatures[ci]
		var top_x_edge := _get_top_down_x_edge(c.global_position.y, c.global_position.z)
		c.update_creature(delta, _side_t, _lighthouse.get_lamp_world_pos(), _lighthouse.get_rock_radius_at, _cam.global_position, top_x_edge)
		if c.dead:
			c.queue_free()
			_creatures.remove_at(ci)
		ci -= 1

	var fi := _flotsams.size() - 1
	while fi >= 0:
		var f := _flotsams[fi]
		f.global_position.y -= 2.6 * delta
		if f.global_position.y < -25.0:
			f.queue_free()
			_flotsams.remove_at(fi)
		fi -= 1

	if not _dawn_card_active:
		var dawn_t := clampf(_dawn_elapsed / DAWN_DURATION, 0.0, 1.0)
		_apply_dawn_visuals(dawn_t)
		if _seabirds:
			_seabirds.update_birds(delta, dawn_t)

		if _dawn_gull_stage == 0 and _dawn_elapsed >= 2.1:
			_dawn_gull_stage = 1
			_sound.play_gull_call()
		elif _dawn_gull_stage == 1 and _dawn_elapsed >= 3.8:
			_dawn_gull_stage = 2
			_sound.play_gull_call()

		_sync_sea_uniforms()
		_sync_storm_atmosphere(delta)
		if _current_night == 0 and _dawn_elapsed >= DAWN_DURATION - 0.35:
			_hud.clear_tutorial_caption(false)

		if dawn_t >= 1.0:
			if _current_night == 0:
				_begin_night_1_from_tutorial()
			else:
				_dawn_card_active = true
				_dawn_card_elapsed = 0.0
				_hud.show_dawn_card(_current_night, _night_creatures_burned, _night_upgrades_found)
	else:
		_dawn_card_elapsed += delta
		_apply_dawn_visuals(1.0)
		if _seabirds:
			_seabirds.update_birds(delta, 1.0)
		_sync_sea_uniforms()
		_sync_storm_atmosphere(delta)
		if _dawn_card_elapsed >= DAWN_CARD_HOLD:
			_advance_from_dawn_card()


func _advance_from_dawn_card() -> void:
	if not _dawn_card_active:
		return
	_dawn_card_active = false
	_hud.hide_dawn_card(false)
	if _current_night == 1:
		_begin_night_2()
	else:
		_begin_night_3()


func _begin_night_1_from_tutorial() -> void:
	_tutorial_step = TutorialStep.NONE
	_tutorial_eel = null
	_tutorial_barrel = null
	_current_night = 1
	_dawn_started = false
	_dawn_card_active = false
	_dawn_cam_glide_active = false
	_night_time = 0.0
	_night_fall_t = 1.0
	_panes_left = 5
	_things_burned = 0
	_night_creatures_burned = 0
	_night_upgrades_found = 0
	_spawn_timer = 0.55
	_first_spawn_done = false
	_wave_mossback_spawned = 0
	_flotsam_timer = 14.0 * randf_range(0.7, 1.3)
	_surge_timer = SURGE_WAVE_INTERVAL
	_surge_spawns_remaining = 0
	_surge_spawn_cooldown = 0.0
	_group_spawns_remaining = 0
	_group_spawn_cooldown = 0.0
	_danger_close_smooth = 0.0
	_lighthouse.reset_panes()
	_beam.reset_state()
	_hud.reset_hud()
	_hud.set_tutorial_skip_visible(false)
	_hud.show_night_banner("NIGHT 1", true)
	_hud.update_dawn_progress(0.0)


func _begin_night_2() -> void:
	_current_night = 2
	_dawn_started = false
	_dawn_card_active = false
	_dawn_cam_glide_active = false
	_night_time = 0.0
	_night_fall_t = 1.0
	_night_creatures_burned = 0
	_night_upgrades_found = 0
	_spawn_timer = 1.8
	_wave_mossback_spawned = 0
	_flotsam_timer = 11.0 * randf_range(0.7, 1.3)
	_surge_timer = SURGE_WAVE_INTERVAL
	_surge_spawns_remaining = 0
	_surge_spawn_cooldown = 0.0
	_group_spawns_remaining = 0
	_group_spawn_cooldown = 0.0
	_danger_close_smooth = 0.0
	_hud.show_night_banner("Night 2 falls...", true)
	_hud.update_dawn_progress(0.0)


func _apply_kraken_calm(calm_t: float) -> void:
	if _sea_mat:
		_sea_mat.set_shader_parameter("kraken_calm", calm_t)
	if _storm_atmo:
		_storm_atmo.set_kraken_calm(calm_t)
	if _lighthouse:
		_lighthouse.set_kraken_calm(calm_t)
	if _sound:
		_sound.set_kraken_calm(calm_t)


func _begin_night_3() -> void:
	_current_night = 3
	_dawn_started = false
	_dawn_card_active = false
	_dawn_cam_glide_active = false
	_night_time = 0.0
	_night_fall_t = 1.0
	_night_creatures_burned = 0
	_night_upgrades_found = 0
	_kraken_hp = KRAKEN_MAX_HP
	_severed_count = 0
	_kraken_head_hit_cd = 0.0
	_spawn_timer = 6.0
	_wave_mossback_spawned = 0
	_flotsam_timer = 9.0 * randf_range(0.7, 1.3)
	_surge_timer = SURGE_WAVE_INTERVAL
	_surge_spawns_remaining = 0
	_surge_spawn_cooldown = 0.0
	_group_spawns_remaining = 0
	_group_spawn_cooldown = 0.0
	_danger_close_smooth = 0.0

	_kraken_arrival_active = true
	_kraken_arrival_time = 0.0
	_kraken_head_emerged = false
	_kraken_banner_shown = false
	_tentacle_risen = [false, false, false, false]
	_kraken_calm_t = 0.0
	_kraken_cam_t = 0.0
	_kraken_final_phase = false
	_kraken_head_exposed = false
	_head_expose_t = 0.0
	_head_flank_sign = 1.0 if randf() < 0.5 else -1.0
	_head_attack_timer = HEAD_ATTACK_INTERVAL
	_head_burn_smoulder_accum = 0.0
	_head_burn_steam_accum = 0.0
	_head_steam_sfx_cd = 0.0
	_head_was_burning = false
	_head_was_deflected = false
	_head_deflect_tink_cd = 0.0
	_head_deflect_spark_accum = 0.0
	_apply_kraken_calm(0.0)

	if _kraken_head:
		_kraken_head.queue_free()
	_kraken_head = KrakenHead.new()
	add_child(_kraken_head)
	_kraken_head.position = Vector3(KRAKEN_HEAD_POS.x, KRAKEN_HEAD_SUBMERGED_Y, KRAKEN_HEAD_POS.z)
	_kraken_head.rotation.y = 0.0
	_kraken_head.scale = Vector3.ONE * KRAKEN_HEAD_SCALE
	_kraken_head.visible = false
	_kraken_head.set_exposed(false)

	for t in _tentacles:
		if is_instance_valid(t):
			t.queue_free()
	_tentacles.clear()

	# Stagger initial windups randomly across the 4 permanent tentacles so they attack in turn without double-slamming
	var wind_mult := TOUCHPAD_TENTACLE_WINDUP_SCALE if _touchpad_mode else 1.0
	var base_wind := 24.0 * wind_mult
	var initial_winds: Array[float] = [13.0 * wind_mult, 19.0 * wind_mult, 25.0 * wind_mult, 31.0 * wind_mult]
	initial_winds.shuffle()

	for i in TENTACLE_POSITIONS.size():
		var t := KrakenTentacleBoss.new()
		add_child(t)
		t.setup_at(TENTACLE_POSITIONS[i], base_wind, initial_winds[i], TENTACLE_IDLE_SPEEDS[i], true)
		t.strike_impacted.connect(_on_tentacle_strike_impact)
		t.thrash_spray.connect(_on_tentacle_thrash_spray)
		t.ink_swirl.connect(_on_tentacle_ink_swirl)
		_tentacles.append(t)

	if _sound:
		_sound.play_kraken_rumble()

	_hud.show_night_banner("Night 3 falls...", false)
	_hud.set_kraken_hud_visible(false)
	_hud.reset_kraken_hud(KRAKEN_MAX_HP)


func _update_kraken(delta: float, burn_dps: float, edge_warnings: Array[Dictionary]) -> float:
	if _kraken_head_hit_cd > 0.0:
		_kraken_head_hit_cd = maxf(0.0, _kraken_head_hit_cd - delta)
	if _head_deflect_tink_cd > 0.0:
		_head_deflect_tink_cd = maxf(0.0, _head_deflect_tink_cd - delta)

	_kraken_calm_t = move_toward(_kraken_calm_t, 1.0, delta / 1.35)
	_apply_kraken_calm(_kraken_calm_t)
	_kraken_cam_t = move_toward(_kraken_cam_t, 1.0, delta / 3.2)

	if _kraken_arrival_active:
		_kraken_arrival_time += delta
		if not _kraken_head_emerged and _kraken_arrival_time >= KRAKEN_HEAD_EMERGE_START:
			_kraken_head_emerged = true
			if _kraken_head:
				_kraken_head.visible = true
				_kraken_head.play_emerge()
			if not _kraken_banner_shown:
				_kraken_banner_shown = true
				_hud.show_night_banner("THE KRAKEN", false)
				_hud.set_kraken_hud_visible(true)

		if _kraken_head_emerged and _kraken_head:
			var u := clampf((_kraken_arrival_time - KRAKEN_HEAD_EMERGE_START) / 2.6, 0.0, 1.0)
			var eased := 1.0 - pow(1.0 - u, 2.4)
			_kraken_head.position.y = lerpf(KRAKEN_HEAD_SUBMERGED_Y, KRAKEN_HEAD_POS.y, eased)

		for i in _tentacles.size():
			if not _tentacle_risen[i] and _kraken_arrival_time >= TENTACLE_RISE_TIMES[i]:
				_tentacle_risen[i] = true
				var t := _tentacles[i]
				if is_instance_valid(t):
					t.begin_rise()
			if _tentacle_risen[i] and is_instance_valid(_tentacles[i]):
				_tentacles[i].update_tentacle(delta, _side_t)

		if _kraken_arrival_time >= KRAKEN_ARRIVAL_DURATION:
			_kraken_arrival_active = false
			if _kraken_head:
				_kraken_head.position.y = KRAKEN_HEAD_POS.y

		_hud.update_tentacle_countdown(0.0, false)
		return 0.0

	var burn_weight := 0.0
	var lamp_pos := _lighthouse.get_lamp_world_pos()
	var vp_size := get_viewport().get_visible_rect().size
	var cam_inv := _cam.global_transform.affine_inverse()

	# Update all active (and currently thrashing/sinking) tentacles
	var any_just_struck := false
	var ti := _tentacles.size() - 1
	while ti >= 0:
		var t := _tentacles[ti]
		if not is_instance_valid(t) or t.finished:
			if is_instance_valid(t):
				t.queue_free()
			_tentacles.remove_at(ti)
			ti -= 1
			continue

		var wp_count := t.get_weak_point_count()
		var wp_radius := t.get_weak_point_hit_radius()
		for i in wp_count:
			var can_hit_wp := (not _is_swinging) and _beam.is_burning and t.is_weak_point_burnable(i, _is_side_view)
			var wp_pos := t.get_weak_point_world_pos(i)
			var in_beam := false
			if can_hit_wp:
				in_beam = _beam.is_screen_circle_in_beam(wp_pos, wp_radius, _cam)
			var was_wp_burning := t.is_weak_point_burning(i)
			t.set_weak_point_burning(i, in_beam)
			if in_beam:
				burn_weight += 1.15
				if not was_wp_burning:
					_particles.spawn_steam(wp_pos, 6, 2.05, -_beam.aim_dir + Vector3.UP * 1.3, false)
					if t.can_play_steam_sfx(i):
						_sound.play_steam_hiss(2.05)
				if randf() < delta * 24.0:
					_particles.spawn_smoulder(wp_pos, 1, 1 if randf() < 0.5 else 0, Color(1.0, 0.38, 0.72))
				var wp_steam_n := t.step_weak_point_steam(i, 26.0, delta)
				if wp_steam_n > 0:
					_particles.spawn_steam(wp_pos, wp_steam_n, 2.05, -_beam.aim_dir * 0.4 + Vector3.UP * 1.2, false)
				var res := t.apply_weak_point_damage(i, burn_dps * delta)
				if bool(res["destroyed"]):
					_on_weak_point_burned(t, res["pos"] as Vector3, bool(res["severed"]))

		var prev_state := t.state
		t.update_tentacle(delta, _side_t)
		if prev_state != KrakenTentacleBoss.State.STRIKING and t.state == KrakenTentacleBoss.State.STRIKING:
			any_just_struck = true

		if t.finished:
			t.queue_free()
			_tentacles.remove_at(ti)
			ti -= 1
			continue

		if t.state == KrakenTentacleBoss.State.WINDING:
			var tentacle_closeness := clampf(1.0 - t.get_countdown_fraction(), 0.25, 1.0)
			for i in wp_count:
				var wp_deflected := false
				var wp_pos := t.get_weak_point_world_pos(i)
				if (not _is_swinging) and _beam.is_burning and t.is_weak_point_wrong_view(i, _is_side_view):
					wp_deflected = _beam.is_screen_circle_in_beam(wp_pos, wp_radius, _cam)

				var d_res := t.step_weak_point_deflection(i, wp_deflected, delta)
				if wp_deflected:
					var spark_n := int(d_res["sparks"])
					if spark_n > 0:
						var spark_pos := t.get_weak_point_deflect_spark_pos(i, _is_side_view)
						_particles.spawn_deflect_sparks(spark_pos, lamp_pos - spark_pos, spark_n)
					if bool(d_res["tink"]):
						_sound.play_tink()

					var x_norm := 0.0
					if not _cam.is_position_behind(wp_pos):
						var sp := _cam.unproject_position(wp_pos)
						x_norm = clampf((sp.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0, -0.88, 0.88)
					var wp_edge_mode := "top"
					if not _is_side_view and wp_pos.y < -1.0:
						wp_edge_mode = "bottom"
					edge_warnings.append({
						"id": t.get_instance_id() * 16 + i,
						"edge_mode": wp_edge_mode,
						"dir": Vector2(x_norm, -1.0 if wp_edge_mode == "top" else 1.0),
						"screen_x_norm": x_norm,
						"closeness": tentacle_closeness,
						"phase": float(i) * 1.7,
					})
		ti -= 1

	# Prevent multiple tentacles from slamming on the exact same beat
	if any_just_struck:
		for other_t in _tentacles:
			if is_instance_valid(other_t) and other_t.state == KrakenTentacleBoss.State.WINDING and other_t.wind_remaining < 4.5:
				other_t.wind_remaining = 4.5

	if burn_weight > 0.0 and _kraken_head and not _kraken_final_phase and _kraken_head_hit_cd <= 0.0:
		_kraken_head_hit_cd = 1.15
		_kraken_head.play_hit()

	# Tentacle countdown HUD tracks the most imminent attacking tentacle while tentacles remain
	if not _kraken_final_phase:
		if _kraken_head:
			_kraken_head.position.y = KRAKEN_HEAD_POS.y
			_kraken_head.rotation.y = 0.0
			# Armored head deflects beam until all tentacles are severed
			var head_deflected := false
			if (not _is_swinging) and _beam.is_burning and _kraken_head.visible:
				for hpt in _kraken_head.get_burn_test_points():
					if _beam.is_screen_circle_in_beam(hpt, 1.4, _cam):
						head_deflected = true
						break
			if head_deflected:
				var spark_pos := _kraken_head.global_position + Vector3(0.0, 2.8, 1.6)
				var spark_n := 0
				if not _head_was_deflected:
					_head_was_deflected = true
					spark_n = 3
				else:
					_head_deflect_spark_accum += delta * 28.0
					spark_n = int(_head_deflect_spark_accum)
					_head_deflect_spark_accum -= float(spark_n)
				if spark_n > 0:
					_particles.spawn_deflect_sparks(spark_pos, lamp_pos - spark_pos, spark_n)
				if _head_deflect_tink_cd <= 0.0:
					_head_deflect_tink_cd = 0.65
					_sound.play_tink()
			else:
				_head_was_deflected = false
				_head_deflect_spark_accum = 0.0

		var min_frac := 1.0
		var has_winding := false
		var any_red := false
		for t in _tentacles:
			if not is_instance_valid(t) or t.is_severed():
				continue
			if t.state == KrakenTentacleBoss.State.WINDING:
				has_winding = true
				min_frac = minf(min_frac, t.get_countdown_fraction())
				if t.is_warning_red():
					any_red = true
		_hud.update_tentacle_countdown(min_frac if has_winding else 0.0, any_red)
	else:
		burn_weight += _update_kraken_final_phase(delta, burn_dps, edge_warnings, lamp_pos, vp_size, cam_inv)

	return burn_weight


func _update_kraken_final_phase(
	delta: float,
	burn_dps: float,
	edge_warnings: Array[Dictionary],
	lamp_pos: Vector3,
	vp_size: Vector2,
	cam_inv: Transform3D
) -> float:
	if not _kraken_head:
		return 0.0

	if _head_steam_sfx_cd > 0.0:
		_head_steam_sfx_cd = maxf(0.0, _head_steam_sfx_cd - delta)

	_head_expose_t = move_toward(_head_expose_t, 1.0, delta / 1.55)
	var ease_t := 1.0 - pow(1.0 - _head_expose_t, 2.2)
	var bob_y := sin(_night_time * 1.45) * 0.28 * _head_expose_t
	var target_pos := Vector3(_head_flank_sign * 10.5, 0.35 + bob_y, -9.8)
	if not _kraken_head_exposed:
		_kraken_head.position = KRAKEN_HEAD_POS.lerp(target_pos, ease_t)
		var look_yaw := atan2(-_kraken_head.position.x, -_kraken_head.position.z)
		_kraken_head.rotation.y = lerp_angle(0.0, look_yaw, ease_t)
		if _head_expose_t >= 0.78:
			_kraken_head_exposed = true
			_kraken_head.set_exposed(true)
			_head_attack_timer = HEAD_ATTACK_INTERVAL
			_hud.show_night_banner("THE KRAKEN IS EXPOSED", false)
		_hud.update_tentacle_countdown(0.0, false)
		return 0.0

	_kraken_head.position = _kraken_head.position.lerp(target_pos, minf(1.0, delta * 2.2))
	var desired_yaw := atan2(-_kraken_head.position.x, -_kraken_head.position.z)
	_kraken_head.rotation.y = lerp_angle(_kraken_head.rotation.y, desired_yaw, minf(1.0, delta * 3.5))

	var burn_weight := 0.0
	var head_in_beam := false
	if (not _is_swinging) and _beam.is_burning and _kraken_head.visible:
		for hpt in _kraken_head.get_burn_test_points():
			if _beam.is_screen_circle_in_beam(hpt, 1.65, _cam):
				head_in_beam = true
				break

	var warn_red := _head_attack_timer <= 3.0
	_kraken_head.set_burn_feedback(head_in_beam, warn_red)
	_hud.update_tentacle_countdown(clampf(_head_attack_timer / HEAD_ATTACK_INTERVAL, 0.0, 1.0), warn_red)

	if head_in_beam:
		burn_weight = 1.35
		var head_fwd := Vector3(sin(_kraken_head.rotation.y), 0.0, cos(_kraken_head.rotation.y))
		var to_cam_dir := (_cam.global_position - _kraken_head.global_position).normalized()
		var head_burn_pos := _kraken_head.global_position + head_fwd * 3.8 + Vector3(0.0, 3.6, 0.0)
		if not _head_was_burning:
			_particles.spawn_steam(head_burn_pos, 8, 2.40, -_beam.aim_dir + Vector3.UP * 1.4, false)
			if _head_steam_sfx_cd <= 0.0:
				_head_steam_sfx_cd = 0.42
				_sound.play_steam_hiss(2.40)
		_head_was_burning = true

		_kraken_hp = maxf(0.0, _kraken_hp - burn_dps * HEAD_BURN_DPS_MULT * delta)
		_hud.update_kraken_hp(_kraken_hp, KRAKEN_MAX_HP)
		if _kraken_head_hit_cd <= 0.0:
			_kraken_head_hit_cd = 0.75
			_kraken_head.play_hit()
		_head_burn_smoulder_accum += delta * 30.0
		var sm_n := int(_head_burn_smoulder_accum)
		if sm_n > 0:
			_head_burn_smoulder_accum -= float(sm_n)
			_particles.spawn_smoulder(head_burn_pos, sm_n, 1 if randf() < 0.6 else 0, Color(1.0, 0.34, 0.72))

		_head_burn_steam_accum += delta * 32.0
		var st_n := int(_head_burn_steam_accum)
		if st_n > 0:
			_head_burn_steam_accum -= float(st_n)
			_particles.spawn_steam(head_burn_pos, st_n, 2.40, -_beam.aim_dir * 0.4 + Vector3.UP * 1.2, false)

		if _kraken_hp <= 0.0:
			var hpos := _kraken_head.global_position
			var face_pos := hpos + head_fwd * 4.6 + Vector3(0.0, 4.0, 0.0)
			var crown_pos := hpos + to_cam_dir * 8.2 + Vector3(0.0, 5.2, 0.0)
			_kraken_head.trigger_hit_flash(1.85)
			_particles.spawn_kraken_ink_swirl(Vector3(hpos.x, 0.16, hpos.z), Vector3(hpos.x, -3.4, hpos.z), 1.5)
			_particles.spawn_kill_burst(face_pos, 3.4, Color(1.0, 0.38, 0.76))
			_particles.spawn_kill_burst(crown_pos, 2.8, Color(1.0, 0.45, 0.80))
			_particles.spawn_kill_flash(face_pos, 3.0, Color(1.0, 0.52, 0.82))
			_particles.spawn_kill_flash(crown_pos, 3.4, Color(1.0, 0.58, 0.84))
			_trigger_screen_shake(0.78, 0.45)
			_sound.play_crumble(3.4)
			_begin_victory()
			return burn_weight
	else:
		_head_was_burning = false
		_head_burn_smoulder_accum = 0.0
		_head_burn_steam_accum = 0.0

	_head_attack_timer -= delta
	if _head_attack_timer <= 0.0:
		_head_attack_timer = HEAD_ATTACK_INTERVAL
		_kraken_head.play_roar()
		_sound.play_roar()
		_on_pane_cracked(true)
		if _game_over:
			return burn_weight
		_head_flank_sign *= -1.0
		var cur_p := _kraken_head.global_position
		_particles.spawn_kraken_ink_swirl(Vector3(cur_p.x, 0.14, cur_p.z), Vector3(cur_p.x, -2.8, cur_p.z), 0.9)

	# Edge warning if the exposed head is off-screen
	var wpos := _kraken_head.global_position + Vector3(0.0, 2.4, 0.0)
	var local_p := cam_inv * wpos
	var is_behind := local_p.z >= -0.01
	var sp := _cam.unproject_position(wpos) if not is_behind else Vector2.ZERO
	var is_offscreen := is_behind or sp.x < 0.0 or sp.x > vp_size.x or sp.y < 0.0 or sp.y > vp_size.y
	if is_offscreen:
		var x_norm := clampf((sp.x / maxf(1.0, vp_size.x)) * 2.0 - 1.0, -0.88, 0.88) if not is_behind else signf(local_p.x) * 0.88
		edge_warnings.append({
			"id": _kraken_head.get_instance_id(),
			"edge_mode": "auto",
			"dir": Vector2(local_p.x, -local_p.y),
			"screen_x_norm": x_norm,
			"closeness": clampf(1.0 - _head_attack_timer / HEAD_ATTACK_INTERVAL, 0.35, 1.0),
			"phase": 0.0,
		})

	return burn_weight


func _on_weak_point_burned(tentacle: KrakenTentacleBoss, world_pos: Vector3, severed: bool) -> void:
	_particles.spawn_kill_burst(world_pos, 2.05, Color(1.0, 0.35, 0.72))
	_particles.spawn_kill_flash(world_pos, 2.05, Color(1.0, 0.52, 0.80))
	_sound.play_crumble(2.05)

	var wp_dmg := minf(WEAK_POINT_DAMAGE, maxf(0.0, _kraken_hp - KRAKEN_FINAL_PHASE_HP))
	_kraken_hp -= wp_dmg

	if severed:
		_severed_count += 1
		_things_burned += 1

		var min_hp_after_sever := KRAKEN_FINAL_PHASE_HP + float(maxi(0, KRAKEN_TENTACLE_COUNT - _severed_count)) * 40.0
		if _severed_count >= KRAKEN_TENTACLE_COUNT:
			_kraken_hp = KRAKEN_FINAL_PHASE_HP
		else:
			_kraken_hp = maxf(min_hp_after_sever, _kraken_hp - TENTACLE_SEVER_DAMAGE)

		var mid_pos := tentacle.get_mid_world_pos()
		_particles.spawn_kill_burst(mid_pos, 2.60, Color(1.0, 0.36, 0.72))
		_particles.spawn_kill_flash(mid_pos, 2.60, Color(1.0, 0.58, 0.84))
		for apos in tentacle.get_ash_positions():
			_particles.spawn_kill_burst(apos, 1.75, Color(1.0, 0.36, 0.72))
		_trigger_screen_shake(0.44, 0.30)
		_sound.play_roar()
		if _kraken_head:
			_kraken_head.play_roar()

		if not _cam.is_position_behind(mid_pos):
			var sp2 := _cam.unproject_position(mid_pos + Vector3(0.0, 2.4, 0.0))
			_hud.spawn_popup(sp2, "TENTACLE SEVERED", Color(1.0, 0.88, 0.36))

		_hud.update_kraken_hp(_kraken_hp, KRAKEN_MAX_HP)
		if _severed_count >= KRAKEN_TENTACLE_COUNT and not _kraken_final_phase:
			_kraken_final_phase = true
			_kraken_head_exposed = false
			_head_expose_t = 0.0
			_head_flank_sign = -tentacle.side_sign
			_sound.play_kraken_rumble()
		return

	_trigger_screen_shake(0.26, 0.22)
	_hud.update_kraken_hp(_kraken_hp, KRAKEN_MAX_HP)


func _on_tentacle_thrash_spray(world_pos: Vector3) -> void:
	_particles.spawn_kraken_thrash_spray(world_pos, 7)


func _on_tentacle_ink_swirl(surface_pos: Vector3, deep_pos: Vector3) -> void:
	_particles.spawn_kraken_ink_swirl(surface_pos, deep_pos, 1.0)


func _on_tentacle_strike_impact() -> void:
	_on_pane_cracked(true)


func _begin_victory() -> void:
	_victory_started = true
	_has_completed_run = true
	_kraken_head_exposed = false
	_dawn_elapsed = 0.0
	_dawn_gull_stage = 0
	_dawn_screen_shown = false
	_victory_chord_played = false
	_victory_ink_accum = 0.0
	_victory_cam_orbit_angle = 0.0
	_victory_beam_fade = 1.0

	if _beam and _beam.aim_dir.length_squared() > 0.001:
		_victory_beam_dir = _beam.aim_dir.normalized()
	elif _kraken_head and is_instance_valid(_kraken_head):
		_victory_beam_dir = (_kraken_head.global_position - _lighthouse.get_lamp_world_pos()).normalized()
	else:
		_victory_beam_dir = Vector3(0.0, -0.04, -1.0).normalized()

	if _kraken_head and is_instance_valid(_kraken_head):
		_victory_head_start_pos = _kraken_head.position
		_victory_head_start_yaw = _kraken_head.rotation.y
	else:
		_victory_head_start_pos = KRAKEN_HEAD_POS
		_victory_head_start_yaw = 0.0

	var gp := _compute_gameplay_cam_params(_side_t)
	_dawn_cam_start_elev = float(gp["elev"])
	_dawn_cam_start_dist = float(gp["dist"])
	_dawn_cam_start_target = (gp["target"] as Vector3) + _cam_lean
	_dawn_cam_start_side_t = _side_t
	_dawn_cam_glide_active = true
	_dawn_cam_t = 0.0
	_cam_lean = Vector3.ZERO
	_is_swinging = false
	_is_side_view = false
	_surge_spawns_remaining = 0
	_group_spawns_remaining = 0
	_danger_close_smooth = 0.0
	_beam.danger_flicker_strength = 0.0
	_sound.set_burning_hiss(0.0)
	_sound.set_approach_levels(0.0, 0.0, 0.0)
	_hud.clear_edge_warnings()
	_hud.set_danger_close(0.0)
	_hud.set_kraken_hud_visible(false)
	_hud.show_night_banner("", false)

	if _sea_mat:
		_sea_mat.set_shader_parameter("victory_orbit", 1.0)
	if _storm_atmo:
		_storm_atmo.set_victory_orbit(true)

	if _kraken_head and is_instance_valid(_kraken_head):
		_kraken_head.set_bio_glow_scale(1.0)
		_kraken_head.play_sink()
	_sound.play_kraken_death_roar()

	for t in _tentacles:
		if is_instance_valid(t):
			t.retreat_on_defeat()
	if _creatures.size() > 0:
		_sound.play_dawn_shriek(1.0, 0.0)
		if _creatures.size() >= 2:
			_sound.play_dawn_shriek(1.18, -3.5)
	for c in _creatures:
		c.start_dawn_sink()
	for f in _flotsams:
		f.is_sinking = true


func _apply_victory_camera() -> void:
	var settle_t := _smoothstep_f(0.0, 3.6, _dawn_elapsed)
	var rise_t := _smoothstep_f(1.8, 10.5, _dawn_elapsed)
	var elev_mid := lerpf(_dawn_cam_start_elev, deg_to_rad(13.0), settle_t)
	var elev := elev_mid + deg_to_rad(11.0) * rise_t

	var dist_mid := lerpf(_dawn_cam_start_dist, 35.0, settle_t)
	var dist := lerpf(dist_mid, 42.0, rise_t)

	var target_t := _smoothstep_f(0.0, 3.6, _dawn_elapsed)
	var target_mid := _dawn_cam_start_target.lerp(Vector3(0.0, 4.6, 0.0), target_t)
	var target := target_mid.lerp(Vector3(0.0, 8.2, 0.0), rise_t)

	var horiz := cos(elev) * dist
	var orbit_offset := Vector3(sin(_victory_cam_orbit_angle) * horiz, sin(elev) * dist, cos(_victory_cam_orbit_angle) * horiz)
	var pos := target + orbit_offset
	if _shake_timer > 0.0:
		var s := _shake_amp * (_shake_timer / maxf(0.01, _shake_dur))
		pos += Vector3(randf_range(-s, s), randf_range(-s, s), 0.0)

	_cam.position = pos
	_cam.look_at(target, Vector3.UP)


func _update_victory_dawn(delta: float) -> void:
	_dawn_elapsed += delta
	_dawn_cam_t = _smoothstep_f(0.0, 2.2, _dawn_elapsed)
	_side_t = lerpf(_dawn_cam_start_side_t, 0.0, _smoothstep_f(0.0, 2.2, _dawn_elapsed))
	_hud.fade_out_gameplay_hud(delta)

	var orbit_speed := 0.16 * _smoothstep_f(0.35, 2.8, _dawn_elapsed)
	_victory_cam_orbit_angle -= delta * orbit_speed
	_apply_victory_camera()

	_lighthouse.set_side_transition(_side_t)
	_sea_mat.set_shader_parameter("side_cut", _side_t)
	_underwater_bg.visible = _side_t > 0.01
	_underwater_bg_mat.set_shader_parameter("side_t", _side_t)
	if _underwater_atmo:
		_underwater_atmo.set_side_transition(_side_t)
	_sound.set_sea_level(_side_t)

	var dawn_t := _smoothstep_f(VICTORY_DAWN_START, VICTORY_DAWN_START + VICTORY_DAWN_DURATION, _dawn_elapsed)
	_apply_dawn_visuals(dawn_t)
	if _seabirds:
		_seabirds.update_birds(delta, dawn_t)

	if not _victory_chord_played and _dawn_elapsed >= 2.1:
		_victory_chord_played = true
		_sound.play_dawn_chord()

	if _dawn_gull_stage == 0 and _dawn_elapsed >= 4.4:
		_dawn_gull_stage = 1
		_sound.play_gull_call()
	elif _dawn_gull_stage == 1 and _dawn_elapsed >= 6.2:
		_dawn_gull_stage = 2
		_sound.play_gull_call()

	_victory_beam_fade = 1.0 - _smoothstep_f(VICTORY_BEAM_FADE_START, VICTORY_BEAM_FADE_END, _dawn_elapsed)
	var drift_dir := _victory_beam_dir.rotated(Vector3.UP, -delta * 0.12).normalized()
	_victory_beam_dir = Vector3(drift_dir.x, lerpf(drift_dir.y, -0.09, minf(1.0, delta * 0.8)), drift_dir.z).normalized()
	_beam.update_beam_victory(delta, _lighthouse.get_lamp_world_pos(), _cam, _victory_beam_dir, _victory_beam_fade)
	_lighthouse.set_lamp_flare(0.42 * _victory_beam_fade, false)

	var sink_t := _smoothstep_f(0.0, VICTORY_SINK_DURATION, _dawn_elapsed)
	var glow_t := 1.0 - _smoothstep_f(0.35, VICTORY_GLOW_FADE_END, _dawn_elapsed)
	if _kraken_head and is_instance_valid(_kraken_head):
		_kraken_head.position.y = lerpf(_victory_head_start_pos.y, -15.5, sink_t)
		_kraken_head.rotation.x = lerpf(0.0, 0.26, sink_t)
		_kraken_head.rotation.y = _victory_head_start_yaw + sin(_dawn_elapsed * 1.4) * 0.05 * (1.0 - sink_t)
		_kraken_head.set_bio_glow_scale(glow_t)
		if _kraken_head.position.y > -7.5:
			_victory_ink_accum += delta * 2.6 * (1.0 - sink_t * 0.7)
			var ink_n := int(_victory_ink_accum)
			if ink_n > 0:
				_victory_ink_accum -= float(ink_n)
				var hp := _kraken_head.global_position
				var jx := randf_range(-2.2, 2.2)
				var jz := randf_range(-2.2, 2.2)
				_particles.spawn_kraken_ink_swirl(Vector3(hp.x + jx, 0.14, hp.z + jz), Vector3(hp.x + jx, -3.2, hp.z + jz), 0.95)
		if sink_t >= 1.0:
			_kraken_head.visible = false

	var ti := _tentacles.size() - 1
	while ti >= 0:
		var t := _tentacles[ti]
		if not is_instance_valid(t):
			_tentacles.remove_at(ti)
		else:
			t.update_tentacle(delta, _side_t)
			if t.finished:
				t.queue_free()
				_tentacles.remove_at(ti)
		ti -= 1

	var ci := _creatures.size() - 1
	while ci >= 0:
		var c := _creatures[ci]
		var top_x_edge := _get_top_down_x_edge(c.global_position.y, c.global_position.z)
		c.update_creature(delta, _side_t, _lighthouse.get_lamp_world_pos(), _lighthouse.get_rock_radius_at, _cam.global_position, top_x_edge)
		if c.dead:
			c.queue_free()
			_creatures.remove_at(ci)
		ci -= 1

	var fi := _flotsams.size() - 1
	while fi >= 0:
		var f := _flotsams[fi]
		f.global_position.y -= 2.6 * delta
		if f.global_position.y < -25.0:
			f.queue_free()
			_flotsams.remove_at(fi)
		fi -= 1

	_sync_sea_uniforms()
	_sync_storm_atmosphere(delta)
	if _dawn_elapsed >= VICTORY_LOGO_DELAY and not _dawn_screen_shown:
		_dawn_screen_shown = true
		_hud.show_victory_screen(_things_burned, _panes_left)


func _smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var u := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _get_moon_set_t() -> float:
	return clampf(_dawn_t / 0.5, 0.0, 1.0)


func _get_moon_pos() -> Vector3:
	var s := _get_moon_set_t()
	var sink := s * s * (3.0 - 2.0 * s)
	return MOON_START_POS.lerp(MOON_END_POS, sink)


func _get_moon_strength() -> float:
	return 1.0 - _smoothstep_f(0.06, 0.48, _dawn_t)


func _get_sun_pos() -> Vector3:
	var climb := _smoothstep_f(0.0, 1.0, pow(_dawn_t, 1.28))
	var sun_y := lerpf(-5.2, 12.5, climb)
	return Vector3(24.0, sun_y, -82.0)


func _get_sun_vis() -> float:
	return _smoothstep_f(0.38, 0.90, _dawn_t)


func _apply_dawn_visuals(t: float) -> void:
	_dawn_t = clampf(t, 0.0, 1.0)
	_apply_environment_lighting()
	var moon_pos := _get_moon_pos()
	var moon_set_t := _get_moon_set_t()
	var moon_alpha := 1.0 - _smoothstep_f(0.42, 0.98, moon_set_t)
	if _moon_mesh:
		_moon_mesh.position = moon_pos
		_moon_mesh.visible = moon_alpha > 0.005
		if _moon_mat:
			var m_col := Color(0.76, 0.84, 0.92).lerp(Color(0.86, 0.68, 0.72), moon_set_t * 0.55)
			_moon_mat.albedo_color = Color(m_col.r, m_col.g, m_col.b, moon_alpha)
	if _storm_atmo:
		_storm_atmo.set_moon_pos(moon_pos)

	var sun_pos := _get_sun_pos()
	var sun_str := _get_sun_vis()
	var moon_dir_v := Vector3(moon_pos.x, maxf(moon_pos.y, 0.35), moon_pos.z).normalized()
	var sun_dir_v := Vector3(sun_pos.x, maxf(sun_pos.y, 0.45), sun_pos.z).normalized()
	_sea_mat.set_shader_parameter("dawn_t", _dawn_t)
	_sea_mat.set_shader_parameter("moon_dir", moon_dir_v)
	_sea_mat.set_shader_parameter("sun_dir", sun_dir_v)
	_sea_mat.set_shader_parameter("sun_strength", sun_str)
	RenderingServer.global_shader_parameter_set("pf_moon_dir", moon_dir_v)
	RenderingServer.global_shader_parameter_set("pf_moon_strength", _get_moon_strength())
	_underwater_bg_mat.set_shader_parameter("dawn_t", _dawn_t)
	if _underwater_atmo:
		_underwater_atmo.set_dawn_t(_dawn_t)
	if _lighthouse:
		_lighthouse.set_dawn_t(_dawn_t)
	if _sound:
		_sound.set_dawn_calm(_dawn_t)


func _apply_environment_lighting() -> void:
	if not _env or not _moon_light:
		return
	var t := _dawn_t
	var t_rose := _smoothstep_f(0.04, 0.48, t)
	var t_gold := _smoothstep_f(0.42, 1.0, t)

	var mb := _storm_atmo.get_moon_breakthrough() if _storm_atmo else 0.45
	var lf := _storm_atmo.get_lightning_flash() if _storm_atmo else 0.0

	var bg := Color(0.022, 0.036, 0.062).lerp(Color(0.26, 0.16, 0.22), t_rose).lerp(Color(0.44, 0.34, 0.26), t_gold)
	if _victory_started:
		bg = bg.lerp(Color(0.84, 0.62, 0.38), t_gold * 0.85)
	bg = bg.lerp(Color(0.24, 0.34, 0.50), lf * 0.85)
	_env.background_color = bg

	var fog_col := Color(0.075, 0.12, 0.175).lerp(Color(0.56, 0.31, 0.32), t_rose).lerp(Color(0.84, 0.62, 0.38), t_gold)
	fog_col = fog_col.lerp(Color(0.36, 0.48, 0.66), lf * 0.90)
	_env.fog_light_color = fog_col

	var amb_col := Color(0.14, 0.21, 0.28).lerp(Color(0.52, 0.34, 0.36), t_rose).lerp(Color(0.76, 0.60, 0.42), t_gold)
	amb_col = amb_col.lerp(Color(0.58, 0.72, 0.92), lf * 0.75)
	_env.ambient_light_color = amb_col
	_env.ambient_light_energy = lerpf(0.28, 0.64, _smoothstep_f(0.05, 0.95, t)) + (mb - 0.45) * 0.06 * (1.0 - t) + lf * 0.68

	var moon_str := _get_moon_strength()
	var sun_str := _get_sun_vis()
	var sun_pos := _get_sun_pos()

	var handoff_t := _smoothstep_f(0.18, 0.62, t)
	var warm_t := _smoothstep_f(0.50, 0.96, t)
	_moon_light.light_color = Color(0.58, 0.72, 0.88).lerp(Color(0.92, 0.54, 0.46), handoff_t).lerp(Color(1.0, 0.84, 0.52), warm_t)

	var night_moon_e := lerpf(0.62, 1.12, mb)
	var twilight_floor := 0.24 * (1.0 - maxf(moon_str, sun_str))
	_moon_light.light_energy = night_moon_e * moon_str + 1.25 * sun_str + twilight_floor

	var moon_light_pos := Vector3(6.0, 22.0, -24.0).lerp(Vector3(4.0, 7.0, -36.0), _smoothstep_f(0.0, 0.45, t))
	var sun_light_pos := Vector3(sun_pos.x, maxf(sun_pos.y, 4.0), sun_pos.z)
	var light_pos := moon_light_pos.lerp(sun_light_pos, _smoothstep_f(0.25, 0.65, t))
	_moon_light.look_at_from_position(light_pos, Vector3.ZERO, Vector3.UP)


func _setup_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.022, 0.036, 0.062)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.14, 0.21, 0.28)
	_env.ambient_light_energy = 0.28

	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 30.0
	_env.fog_depth_end = 98.0
	_env.fog_light_color = Color(0.075, 0.12, 0.175)

	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 0.9
	_env.glow_enabled = true
	_env.glow_intensity = 0.28
	_env.glow_bloom = 0.15
	_env.glow_hdr_threshold = 0.92

	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	add_child(_world_env)

	# Moonlight from beyond the island (northern sky shining south-downward)
	_moon_light = DirectionalLight3D.new()
	_moon_light.light_color = Color(0.58, 0.72, 0.88)
	_moon_light.light_energy = 0.85
	_moon_light.shadow_enabled = true
	add_child(_moon_light)
	_moon_light.look_at_from_position(Vector3(6.0, 22.0, -24.0), Vector3(0.0, 0.0, 0.0), Vector3.UP)

	# Pale distant moon visible in the sky beyond the island
	_moon_mesh = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 2.6
	sp.height = 5.2
	_moon_mesh.mesh = sp
	_moon_mat = StandardMaterial3D.new()
	_moon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_moon_mat.albedo_color = Color(0.76, 0.84, 0.92, 1.0)
	_moon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_moon_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_moon_mat.render_priority = -2
	_moon_mat.disable_fog = true
	_moon_mesh.material_override = _moon_mat
	_moon_mesh.position = MOON_START_POS
	add_child(_moon_mesh)

	_cam = Camera3D.new()
	_cam.fov = 54.0
	_cam.near = 0.5
	_cam.far = 220.0
	_cam.current = true
	add_child(_cam)


func _setup_sea_and_backdrop() -> void:
	_sea_mat = ShaderMaterial.new()
	_sea_mat.shader = load("res://shaders/sea_surface.gdshader")
	_sea_mat.render_priority = 0
	_setup_water_noise_textures()

	_sea_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220.0, 220.0)
	plane.subdivide_width = 76
	plane.subdivide_depth = 76
	_sea_mesh.mesh = plane
	_sea_mesh.material_override = _sea_mat
	_sea_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sea_mesh)

	_underwater_bg_mat = ShaderMaterial.new()
	_underwater_bg_mat.shader = load("res://shaders/underwater_backdrop.gdshader")
	_underwater_bg_mat.render_priority = -10
	_underwater_bg = MeshInstance3D.new()
	var bg_plane := PlaneMesh.new()
	bg_plane.size = Vector2(360.0, 100.0)
	_underwater_bg.mesh = bg_plane
	_underwater_bg.material_override = _underwater_bg_mat
	_underwater_bg.rotation.x = PI * 0.5
	_underwater_bg.position = Vector3(0.0, -49.9, -48.0)
	_underwater_bg.visible = false
	add_child(_underwater_bg)

	_underwater_atmo = UnderwaterAtmosphere.new()
	add_child(_underwater_atmo)

	_storm_atmo = StormAtmosphere.new()
	add_child(_storm_atmo)
	if _moon_mesh:
		_storm_atmo.set_moon_pos(_moon_mesh.position)

	_seabirds = Seabirds.new()
	add_child(_seabirds)


func _make_noise_texture_2d(size: int, seed_val: int, frequency: float, octaves: int, as_normal: bool, bump_strength: float = 3.5, noise_type: FastNoiseLite.NoiseType = FastNoiseLite.TYPE_SIMPLEX) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = seed_val
	noise.noise_type = noise_type
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_lacunarity = 2.05
	noise.fractal_gain = 0.5

	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.seamless_blend_skirt = 0.2
	tex.as_normal_map = as_normal
	if as_normal:
		tex.bump_strength = bump_strength
	tex.noise = noise
	return tex


func _setup_water_noise_textures() -> void:
	var wave_tex_1 := _make_noise_texture_2d(128, 101, 0.026, 2, false, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var wave_tex_2 := _make_noise_texture_2d(128, 211, 0.038, 2, false, 1.0, FastNoiseLite.TYPE_SIMPLEX_SMOOTH)
	var normal_tex_1 := _make_noise_texture_2d(256, 313, 0.055, 3, true, 4.5, FastNoiseLite.TYPE_SIMPLEX)
	var normal_tex_2 := _make_noise_texture_2d(256, 419, 0.088, 3, true, 3.8, FastNoiseLite.TYPE_SIMPLEX)
	var foam_tex := _make_noise_texture_2d(256, 523, 0.062, 3, false, 1.0, FastNoiseLite.TYPE_SIMPLEX)

	_sea_mat.set_shader_parameter("wave_noise_1", wave_tex_1)
	_sea_mat.set_shader_parameter("wave_noise_2", wave_tex_2)
	_sea_mat.set_shader_parameter("normal_map_1", normal_tex_1)
	_sea_mat.set_shader_parameter("normal_map_2", normal_tex_2)
	_sea_mat.set_shader_parameter("foam_noise_tex", foam_tex)
	if _moon_mesh:
		_sea_mat.set_shader_parameter("moon_dir", _moon_mesh.position.normalized())


func _bake_static_shore_texture() -> void:
	if not _lighthouse or not _sea_mat:
		return
	var obs := _lighthouse.get_waterline_obstacles()
	var boulders: Array = obs["boulders"]
	var pilings: Array = obs["pilings"]

	var tex_size := 128
	var half_ext := 13.0
	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)

	for py in tex_size:
		var wz := (float(py) + 0.5) / float(tex_size) * (half_ext * 2.0) - half_ext
		for px in tex_size:
			var wx := (float(px) + 0.5) / float(tex_size) * (half_ext * 2.0) - half_ext
			var r := sqrt(wx * wx + wz * wz)
			var d_shore := 6.0
			var d_piling := 2.0
			if r < 11.2:
				var ang := atan2(wz, wx)
				var wob := 1.0 + 0.09 * sin(ang * 3.0 + 4.5) + 0.05 * cos(ang * 5.0 - 3.15)
				var island_r := 4.30 * wob
				d_shore = maxf(0.0, r - island_r)
				for b in boulders:
					var bpos: Vector2 = b["pos"]
					var brad: float = float(b["radius"])
					var bd := Vector2(wx, wz).distance_to(bpos) - brad
					if bd < d_shore:
						d_shore = maxf(0.0, bd)
				for ppos in pilings:
					var pd := Vector2(wx, wz).distance_to(ppos as Vector2) - 0.10
					if pd < d_piling:
						d_piling = maxf(0.0, pd)
			var r_ch := clampf(d_shore / 6.0, 0.0, 1.0)
			var g_ch := clampf(d_piling / 2.0, 0.0, 1.0)
			img.set_pixel(px, py, Color(r_ch, g_ch, 0.0, 1.0))

	var shore_tex := ImageTexture.create_from_image(img)
	_sea_mat.set_shader_parameter("static_shore_tex", shore_tex)
	_sea_mat.set_shader_parameter("shore_map_half_extent", half_ext)


func _sync_sea_uniforms() -> void:
	if not _sea_mat:
		return
	var lamp_pos := _lighthouse.get_lamp_world_pos() if _lighthouse else Vector3(0.0, 6.6, 0.0)
	_sea_mat.set_shader_parameter("beam_origin", lamp_pos)
	RenderingServer.global_shader_parameter_set("pf_beam_origin", lamp_pos)
	if _beam and not _beam.is_beam_off and not _in_menu:
		_sea_mat.set_shader_parameter("beam_dir", _beam.aim_dir)
		_sea_mat.set_shader_parameter("beam_reach", _beam.current_reach)
		_sea_mat.set_shader_parameter("beam_half_angle", deg_to_rad(_beam.current_width_deg * 0.5))
		var b_str := (1.0 + _beam.current_flare * 0.45) if _beam.is_burning else (0.24 * _beam.current_flicker)
		if _victory_started:
			b_str = 0.65 * _victory_beam_fade
		_sea_mat.set_shader_parameter("beam_strength", b_str)
		_sea_mat.set_shader_parameter("beam_is_burning", 1.0 if _beam.is_burning else 0.0)
		RenderingServer.global_shader_parameter_set("pf_beam_dir", _beam.aim_dir)
		RenderingServer.global_shader_parameter_set("pf_beam_reach", _beam.current_reach)
		RenderingServer.global_shader_parameter_set("pf_beam_half_angle", deg_to_rad(_beam.current_width_deg * 0.5))
		RenderingServer.global_shader_parameter_set("pf_beam_strength", b_str)
		RenderingServer.global_shader_parameter_set("pf_beam_is_burning", 1.0 if _beam.is_burning else 0.0)
	else:
		_sea_mat.set_shader_parameter("beam_strength", 0.0)
		_sea_mat.set_shader_parameter("beam_is_burning", 0.0)
		RenderingServer.global_shader_parameter_set("pf_beam_strength", 0.0)
		RenderingServer.global_shader_parameter_set("pf_beam_is_burning", 0.0)

	# Dynamic water interactors (drifters, near-surface eels, flotsam, tentacle)
	var pos_rad: Array[Vector4] = []
	var vels: Array[Vector2] = []
	for f in _flotsams:
		if pos_rad.size() >= 16:
			break
		if f.global_position.y > -1.6 and not f.broken and not f.expired:
			var depth_fade := clampf(1.0 + f.global_position.y / 1.6, 0.0, 1.0)
			pos_rad.append(Vector4(f.global_position.x, f.global_position.z, 0.78, 0.85 * depth_fade))
			vels.append(Vector2.ZERO)

	for t in _tentacles:
		if pos_rad.size() >= 16:
			break
		if is_instance_valid(t):
			var w_str := t.get_wake_strength()
			if w_str > 0.02:
				var tpos := t.get_waterline_surface_pos()
				pos_rad.append(Vector4(tpos.x, tpos.z, 1.35, w_str))
				vels.append(Vector2.ZERO)

	if _kraken_head and _kraken_head.visible and pos_rad.size() < 16:
		var head_surf_t := clampf((_kraken_head.position.y - (-6.5)) / 4.5, 0.0, 1.0)
		if head_surf_t > 0.02:
			pos_rad.append(Vector4(_kraken_head.global_position.x, _kraken_head.global_position.z, 4.4, 0.95 * head_surf_t))
			vels.append(Vector2.ZERO)

	var secondary_wakes: Array[Dictionary] = []
	for c in _creatures:
		if pos_rad.size() >= 16:
			break
		var h_vis := c.get_effective_side_vis()
		if c.dead or c.dying or c._emerge_body_alpha <= 0.01 or h_vis <= 0.01:
			continue
		if c._dawn_sinking and c.global_position.y < -1.8:
			continue
		if c.is_surface_type():
			var px := c.global_position.x
			var pz := c.global_position.z
			var cur_v := c.get_current_velocity()
			var vel := Vector2(cur_v.x, cur_v.z)
			var dir2 := Vector2(c._drifter_heading.x, c._drifter_heading.z)
			if dir2.length_squared() < 0.001:
				var to_c := Vector2(-px, -pz)
				dir2 = to_c.normalized() if to_c.length_squared() > 0.001 else Vector2(0.0, -1.0)
			else:
				dir2 = dir2.normalized()
			var fwd_off := 2.8 if c.kind == Creature.Type.MOSSBACK else (2.4 if c.kind == Creature.Type.DRIFTER else (0.34 if c.kind == Creature.Type.SKITTER else 1.8))
			var w_pos := Vector2(px, pz) + dir2 * fwd_off
			var sink_fade := clampf(1.0 + c.global_position.y / 1.8, 0.0, 1.0) if c._dawn_sinking else 1.0
			var base_rad := 4.8 if c.kind == Creature.Type.MOSSBACK else (3.1 if c.kind == Creature.Type.GLOOM_RAY else (0.48 if c.kind == Creature.Type.SKITTER else 2.65))
			if c.is_submerged():
				base_rad = 3.2 if c.kind == Creature.Type.MOSSBACK else 2.1
			var wake_str := (0.72 if c.is_submerged() else (0.62 if c.kind == Creature.Type.SKITTER else (0.92 if c.kind == Creature.Type.GLOOM_RAY else 1.05))) * c._emerge_body_alpha * sink_fade * h_vis
			pos_rad.append(Vector4(w_pos.x, w_pos.y, base_rad, wake_str))
			vels.append(vel)
			if not c.is_submerged() and c.kind != Creature.Type.SKITTER:
				var rear_pos := Vector2(px, pz) - dir2 * 2.8
				secondary_wakes.append({"pr": Vector4(rear_pos.x, rear_pos.y, base_rad * 0.90, wake_str * 0.88), "vel": vel})
		elif c.kind == Creature.Type.LURKER and c.global_position.y > -9.5:
			var px := c.global_position.x
			var pz := c.global_position.z
			var depth_str := clampf(1.0 - (-c.global_position.y - 2.0) / 8.5, 0.25, 0.88)
			var cur_v := c.get_current_velocity()
			var vel := Vector2(cur_v.x, cur_v.z) * 0.7
			pos_rad.append(Vector4(px, pz, 1.65, depth_str * 0.80 * c._emerge_body_alpha * h_vis))
			vels.append(vel)

	for sw in secondary_wakes:
		if pos_rad.size() >= 16:
			break
		pos_rad.append(sw["pr"] as Vector4)
		vels.append(sw["vel"] as Vector2)

	var count := pos_rad.size()
	while pos_rad.size() < 16:
		pos_rad.append(Vector4.ZERO)
		vels.append(Vector2.ZERO)
	_sea_mat.set_shader_parameter("wake_count", count)
	_sea_mat.set_shader_parameter("wake_pos_rad", pos_rad)
	_sea_mat.set_shader_parameter("wake_vel", vels)


func _update_proximity_dread(target_dread: float, delta: float, instant: bool = false) -> void:
	var clamped_target := clampf(target_dread, 0.0, 1.0)
	if instant:
		_proximity_dread_smooth = clamped_target
	else:
		var rate := 1.15 if clamped_target > _proximity_dread_smooth else 1.80
		_proximity_dread_smooth = lerpf(_proximity_dread_smooth, clamped_target, clampf(delta * rate, 0.0, 1.0))
	if _sea_mat:
		_sea_mat.set_shader_parameter("threat_dim", _proximity_dread_smooth)
	if _underwater_bg_mat:
		_underwater_bg_mat.set_shader_parameter("threat_dim", _proximity_dread_smooth)
	if _lighthouse:
		_lighthouse.set_threat_dim(_proximity_dread_smooth)
	if _underwater_atmo:
		_underwater_atmo.set_threat_dim(_proximity_dread_smooth)
	if _sound:
		_sound.set_proximity_dread(_proximity_dread_smooth)


func _sync_storm_atmosphere(delta: float) -> void:
	if not _storm_atmo:
		return
	var lamp_pos := _lighthouse.get_lamp_world_pos() if _lighthouse else Vector3(0.0, 6.6, 0.0)
	var b_dir := _beam.aim_dir if _beam else Vector3.RIGHT
	var b_reach := _beam.current_reach if _beam else 18.0
	var b_half := deg_to_rad(_beam.current_width_deg * 0.5) if _beam else deg_to_rad(10.0)
	var b_str := 0.0
	var b_burn := false
	if _beam and not _beam.is_beam_off and ((not _in_menu) or _prewarm_active):
		b_burn = _beam.is_burning
		b_str = (1.0 + _beam.current_flare * 0.45) if b_burn else (0.24 * _beam.current_flicker)
		if _victory_started:
			b_str = 0.65 * _victory_beam_fade

	var in_gameplay := (not _in_menu) and (not _game_over)
	var allow_lightning := in_gameplay and (not _dawn_started) and (not _victory_started) and (_night_fall_t <= 0.05)
	var night_prog := 1.0
	if _current_night < 3:
		night_prog = clampf(_night_time / maxf(1.0, _get_night_duration()), 0.0, 1.0)

	_storm_atmo.update_atmosphere(
		delta,
		_side_t,
		_dawn_t,
		_current_night,
		night_prog,
		in_gameplay,
		allow_lightning,
		lamp_pos,
		b_dir,
		b_reach,
		b_half,
		b_str,
		b_burn,
		_dawn_cam_t,
		_get_sun_pos(),
		_get_sun_vis()
	)
	if _sea_mat:
		_sea_mat.set_shader_parameter("moon_breakthrough", _storm_atmo.get_moon_breakthrough())
		_sea_mat.set_shader_parameter("lightning_flash", _storm_atmo.get_lightning_flash())
	_apply_environment_lighting()


func _setup_entities() -> void:
	_lighthouse = get_node_or_null("Lighthouse") as Lighthouse
	if not _lighthouse:
		_lighthouse = Lighthouse.new()
		_lighthouse.name = "Lighthouse"
		add_child(_lighthouse)

	_beam = BeamController.new()
	add_child(_beam)

	_particles = ParticlePool.new()
	add_child(_particles)

	_sound = SoundBank.new()
	add_child(_sound)

	_hud = GameHUD.new()
	add_child(_hud)

	_beam.beam_powered_up.connect(_sound.play_thump)
	if _storm_atmo:
		_storm_atmo.thunder_rumble_requested.connect(_sound.play_thunder)
	_hud.input_mode_selected.connect(_on_input_mode_selected)
	_hud.start_tutorial_requested.connect(_start_new_run.bind(0))
	_hud.start_night_1_requested.connect(_start_new_run.bind(1))
	_hud.skip_to_kraken_requested.connect(_start_new_run.bind(3))
	_hud.skip_tutorial_in_game_requested.connect(_skip_tutorial_to_night_1)
	_hud.return_to_menu_requested.connect(_enter_menu.bind(false))
	_hud.dawn_card_dismiss_requested.connect(_advance_from_dawn_card)


func _on_input_mode_selected(is_touchpad: bool) -> void:
	_touchpad_mode = is_touchpad
