extends CanvasLayer
class_name GameHUD

signal start_tutorial_requested
signal start_night_1_requested
signal skip_to_kraken_requested
signal skip_tutorial_in_game_requested
signal return_to_menu_requested
signal input_mode_selected(is_touchpad: bool)
signal dawn_card_dismiss_requested

enum HintKind { NONE, MOUSE_LMB, SPACE_KEYCAP, DOWN_ARROW_AND_SPACE }
enum CaptionIcon { NONE, MOUSE_LMB, SPACE_KEYCAP }
enum CaptionState { HIDDEN, FADE_IN, VISIBLE, FADE_OUT }

const CAPTION_FADE_IN_DURATION := 0.25
const CAPTION_FADE_OUT_DURATION := 0.25
const CAPTION_ANCHOR_Y_BOTTOM := 0.85
const CAPTION_ANCHOR_Y_SKY := 0.16

const MENU_COL_LAMP_AMBER := Color("F2B33D")
const MENU_COL_AGED_BRASS := Color("B88A4A")
const MENU_COL_VERDIGRIS := Color("4F8C84")
const MENU_COL_NIGHT_INK := Color("0E1620")
const MENU_COL_PARCHMENT := Color("E9DFC8")
const KRAKEN_COL_ROPE_MAGENTA := Color("C2185B")

const MENU_FONT_REGULAR_URL := "https://raw.githubusercontent.com/google/fonts/main/ofl/imfellenglish/IMFellEnglish-Regular.ttf"
const MENU_FONT_ITALIC_URL := "https://raw.githubusercontent.com/google/fonts/main/ofl/imfellenglish/IMFellEnglish-Italic.ttf"

const LANTERN_SMOKE_DURATION := 1.7
const OIL_LOW_THRESHOLD := 0.28

var _gameplay_root: Control
var _pane_boxes: Array[Control] = []
var _pane_count: int = 5
var _pane_smoke_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]

var _upgrade_ctrl: Control
var _upgrade_levels: Array[int] = [0, 0, 0]
var _upgrade_flash: Array[float] = [0.0, 0.0, 0.0]

var _oil_gauge: Control
var _oil_label: Label
var _oil_frac: float = 1.0
var _oil_prev_frac: float = 1.0
var _oil_sputtering: bool = false
var _oil_slosh_phase: float = 0.0
var _oil_slosh_amp: float = 0.22

var _night_entry_box: VBoxContainer
var _night_wash_ctrl: Control
var _night_label: Label
var _night_rule: Control
var _night_title_mat: ShaderMaterial
var _night_banner_alpha: float = 0.0
var _night_banner_text: String = ""
var _dawn_bar_fill: ColorRect
var _dawn_bar_bg: Panel
var _in_game_skip_link: Label
var _kraken_title_ctrl: Control

var _flash_rect: ColorRect
var _fade_rect: ColorRect
var _end_overlay: Control
var _end_vbox: VBoxContainer
var _end_title: Label
var _end_subtitle: Label
var _end_stats: Label
var _end_prompt: Label
var _victory_end_root: Control
var _victory_logo_scrim: TextureRect
var _victory_logo_rect: TextureRect
var _victory_logo_mat: ShaderMaterial
var _victory_quote_label: Label
var _victory_prompt_label: Label

var _dawn_card: PanelContainer
var _dawn_card_title: Label
var _dawn_card_burned_val: Label
var _dawn_card_upgrades_val: Label
var _dawn_card_footer: Label
var _dawn_card_visible: bool = false
var _dawn_card_alpha: float = 0.0
var _dawn_card_target: float = 0.0
var _dawn_card_age: float = 0.0

const MENU_FADE_DURATION := 1.0

var _menu_overlay: Control
var _menu_bg: ColorRect
var _menu_art: TextureRect
var _menu_art_mat: ShaderMaterial
var _menu_ui_box: VBoxContainer
var _menu_cta_spacer: Control
var _menu_skip_spacer: Control
var _menu_subtitle: Label
var _menu_font_regular: Font
var _menu_font_italic: Font
var _menu_zoom_elapsed: float = 0.0
var _menu_lamp_flicker: float = 1.0
var _menu_fading_out: bool = false
var _menu_fade_elapsed: float = 0.0
var _plaque_glow_tex: GradientTexture2D
var _mouse_btn: Button
var _touchpad_btn: Button
var _tutorial_link: Label
var _skip_link: Label
var _menu_active: bool = false
var _has_completed_run: bool = false

var _kraken_box: VBoxContainer
var _kraken_rope_bar: Control
var _tentacle_bar_fill: ColorRect

var _popups: Array[Dictionary] = []

var _hint_ctrl: Control
var _hint_kind: int = HintKind.NONE
var _hint_base_pos: Vector2 = Vector2.ZERO
var _hint_mouse_held: bool = false

var _caption_container: Control
var _caption_glow_ctrl: Control
var _caption_glow_tex: GradientTexture2D
var _caption_box: HBoxContainer
var _caption_icon: Control
var _caption_label: Label
var _caption_state: int = CaptionState.HIDDEN
var _caption_alpha: float = 0.0
var _caption_icon_kind: int = CaptionIcon.NONE
var _caption_text: String = ""
var _caption_in_sky: bool = false
var _caption_has_pending: bool = false
var _caption_pending_icon: int = CaptionIcon.NONE
var _caption_pending_text: String = ""
var _caption_pending_in_sky: bool = false

var _flash_alpha: float = 0.0
var _night_timer: float = 0.0
var _time_acc: float = 0.0
var _end_active: bool = false
var _end_ready_for_click: bool = false
var _end_fade_target: float = 0.0
var _end_fade_alpha: float = 0.0
var _is_victory_end: bool = false
var _victory_end_elapsed: float = 0.0

var _kraken_hp_frac: float = 1.0
var _kraken_trail_frac: float = 1.0
var _kraken_trail_start_frac: float = 1.0
var _kraken_trail_timer: float = 0.0

var _danger_vignette_rect: TextureRect
var _danger_vignette_target: float = 0.0
var _danger_vignette_alpha: float = 0.0

var _edge_glow_ctrl: Control
var _edge_glow_tex: GradientTexture2D
var _edge_warning_states: Dictionary = {}
var _edge_glow_needs_clear_draw: bool = false


func _ready() -> void:
	layer = 10
	_build_hud()


func _process(delta: float) -> void:
	_time_acc += delta

	if (_menu_active or _menu_fading_out) and _menu_overlay and _menu_overlay.visible:
		_update_menu_atmosphere(delta)
	if _menu_fading_out and _menu_overlay:
		_menu_fade_elapsed += delta
		var u := clampf(_menu_fade_elapsed / MENU_FADE_DURATION, 0.0, 1.0)
		var eased := u * u * (3.0 - 2.0 * u)
		if _menu_bg:
			_menu_bg.modulate.a = 1.0 - eased
		if _menu_art_mat:
			_menu_art_mat.set_shader_parameter("fade_alpha", 1.0 - eased)
		if _menu_ui_box:
			var ui_u := clampf(u / 0.45, 0.0, 1.0)
			_menu_ui_box.modulate.a = 1.0 - ui_u * ui_u * (3.0 - 2.0 * ui_u)
		if _gameplay_root:
			var hud_u := clampf((u - 0.35) / 0.65, 0.0, 1.0)
			_gameplay_root.modulate.a = hud_u * hud_u * (3.0 - 2.0 * hud_u)
		if u >= 1.0:
			_menu_fading_out = false
			_menu_overlay.visible = false
			if _menu_bg:
				_menu_bg.modulate.a = 1.0
			if _menu_art_mat:
				_menu_art_mat.set_shader_parameter("fade_alpha", 1.0)
			if _menu_ui_box:
				_menu_ui_box.modulate.a = 1.0
			if _gameplay_root:
				_gameplay_root.modulate.a = 1.0

	if _gameplay_root and _gameplay_root.visible:
		for pi in _pane_boxes.size():
			if pi < _pane_smoke_timers.size() and _pane_smoke_timers[pi] > 0.0:
				_pane_smoke_timers[pi] = maxf(0.0, _pane_smoke_timers[pi] - delta)
			_pane_boxes[pi].queue_redraw()

		_oil_slosh_phase += delta * 3.4
		_oil_slosh_amp = move_toward(_oil_slosh_amp, 0.24, delta * 1.45)
		if _oil_gauge:
			_oil_gauge.queue_redraw()
		_refresh_oil_label_color()

		var upgrade_anim := false
		for ui in _upgrade_flash.size():
			if _upgrade_flash[ui] > 0.0:
				_upgrade_flash[ui] = maxf(0.0, _upgrade_flash[ui] - delta * 2.2)
				upgrade_anim = true
		if upgrade_anim and _upgrade_ctrl:
			_upgrade_ctrl.queue_redraw()

	if _hint_ctrl and _hint_kind != HintKind.NONE:
		_update_hint_transform()
		_hint_ctrl.queue_redraw()

	_update_caption_fade(delta)

	if _danger_vignette_rect:
		_danger_vignette_alpha = lerpf(_danger_vignette_alpha, _danger_vignette_target, clampf(delta * 5.0, 0.0, 1.0))
		var pulse := 1.0 + 0.08 * sin(_time_acc * 3.6)
		_danger_vignette_rect.modulate.a = clampf(_danger_vignette_alpha * 0.62 * pulse, 0.0, 0.72)

	if _edge_glow_ctrl:
		var had_any := not _edge_warning_states.is_empty()
		var to_remove: Array = []
		var lerp_rate := clampf(delta * 8.0, 0.0, 1.0)
		for key in _edge_warning_states.keys():
			var st: Dictionary = _edge_warning_states[key]
			var target_a := float(st["target_alpha"])
			var cur_a := float(st["alpha"])
			var rate := 3.2 if target_a > cur_a else 2.2
			cur_a = move_toward(cur_a, target_a, delta * rate)
			st["alpha"] = cur_a
			var cur_dir := (st["dir"] as Vector2).lerp(st["target_dir"] as Vector2, lerp_rate)
			st["dir"] = cur_dir.normalized() if cur_dir.length_squared() > 0.0001 else Vector2(0.0, 1.0)
			st["closeness"] = lerpf(float(st["closeness"]), float(st["target_closeness"]), lerp_rate)
			st["x_norm"] = lerpf(float(st["x_norm"]), float(st["target_x_norm"]), lerp_rate)
			if cur_a <= 0.001 and target_a <= 0.001:
				to_remove.append(key)
		for key in to_remove:
			_edge_warning_states.erase(key)
		if had_any or _edge_glow_needs_clear_draw:
			_edge_glow_needs_clear_draw = not _edge_warning_states.is_empty()
			_edge_glow_ctrl.queue_redraw()

	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.4)
		_flash_rect.color.a = _flash_alpha

	# Night logbook banner fades in and out with ink-bleed softness over 4 seconds
	if _night_timer < 4.0 and not _night_banner_text.is_empty():
		_night_timer += delta
		var fade_in := smoothstep(0.0, 0.42, _night_timer)
		var fade_out := 1.0 - smoothstep(2.5, 4.0, _night_timer)
		_night_banner_alpha = clampf(fade_in * fade_out, 0.0, 1.0)
		if _night_entry_box:
			_night_entry_box.visible = _night_banner_alpha > 0.002
			_night_entry_box.modulate.a = _night_banner_alpha
		if _night_label:
			var bleed := 1.0 - _night_banner_alpha
			_night_label.add_theme_constant_override("shadow_outline_size", int(roundf(lerpf(7.0, 15.0, bleed))))
			_night_label.add_theme_color_override("font_shadow_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, lerpf(0.74, 0.44, bleed)))
		if _night_title_mat:
			var flicker := 0.94 + 0.06 * sin(_time_acc * 3.1)
			_night_title_mat.set_shader_parameter("lamp_flicker", flicker)
			_night_title_mat.set_shader_parameter("beam_active", 0.0)
			_night_title_mat.set_shader_parameter("title_beam_boost", 0.22)
			var vp := get_viewport()
			if vp and _night_label:
				var vp_sz := vp.get_visible_rect().size
				if vp_sz.x > 1.0 and vp_sz.y > 1.0:
					var tr := _night_label.get_global_rect()
					if tr.size.x > 1.0 and tr.size.y > 1.0:
						_night_title_mat.set_shader_parameter("title_uv_min", tr.position / vp_sz)
						_night_title_mat.set_shader_parameter("title_uv_max", (tr.position + tr.size) / vp_sz)
		if _night_wash_ctrl:
			_night_wash_ctrl.queue_redraw()
		if _night_rule:
			_night_rule.queue_redraw()
	else:
		_night_banner_alpha = 0.0
		if _night_entry_box:
			_night_entry_box.modulate.a = 0.0
			_night_entry_box.visible = false

	# Kraken health pale trail catches up 0.6s after each hit
	if _kraken_trail_timer > 0.0:
		_kraken_trail_timer = maxf(0.0, _kraken_trail_timer - delta)
		if _kraken_trail_timer <= 0.35:
			var move_t := 1.0 - (_kraken_trail_timer / 0.35)
			var eased := move_t * move_t * (3.0 - 2.0 * move_t)
			_kraken_trail_frac = lerpf(_kraken_trail_start_frac, _kraken_hp_frac, eased)
	else:
		_kraken_trail_frac = _kraken_hp_frac
	if _kraken_box and _kraken_box.visible and _kraken_rope_bar:
		_kraken_rope_bar.queue_redraw()

	# Dawn card fade
	if _dawn_card and (_dawn_card_visible or _dawn_card_alpha > 0.001):
		_dawn_card_age += delta
		var rate := 3.2 if _dawn_card_target > 0.5 else 5.5
		_dawn_card_alpha = move_toward(_dawn_card_alpha, _dawn_card_target, delta * rate)
		_dawn_card.modulate.a = _dawn_card_alpha
		_dawn_card.visible = _dawn_card_alpha > 0.005

	# End screen fade
	if _end_active:
		if _is_victory_end:
			_victory_end_elapsed += delta
			_end_fade_alpha = lerpf(_end_fade_alpha, _end_fade_target, clampf(delta * 1.6, 0.0, 1.0))
			_fade_rect.color.a = _end_fade_alpha
			var logo_u := clampf(_victory_end_elapsed / 1.85, 0.0, 1.0)
			var logo_eased := logo_u * logo_u * (3.0 - 2.0 * logo_u)
			_end_overlay.modulate.a = 1.0
			if _victory_end_root:
				_victory_end_root.modulate.a = logo_eased
			if _victory_logo_mat:
				_victory_logo_mat.set_shader_parameter("fade_alpha", logo_eased)
				_victory_logo_mat.set_shader_parameter("time_sec", _time_acc)
			if _victory_prompt_label:
				var prompt_u := clampf((_victory_end_elapsed - 1.1) / 1.0, 0.0, 1.0)
				_victory_prompt_label.modulate.a = prompt_u * prompt_u * (3.0 - 2.0 * prompt_u)
			if _victory_end_elapsed >= 1.4:
				_end_ready_for_click = true
		else:
			_end_fade_alpha = lerpf(_end_fade_alpha, _end_fade_target, clampf(delta * 2.2, 0.0, 1.0))
			_fade_rect.color.a = _end_fade_alpha
			_end_overlay.modulate.a = clampf((_end_fade_alpha - 0.25) / 0.65, 0.0, 1.0) if _end_fade_target > 0.5 else minf(1.0, _end_overlay.modulate.a + delta * 1.4)
			if _end_overlay.modulate.a > 0.75:
				_end_ready_for_click = true

	# Update floating upgrade popups
	var i := _popups.size() - 1
	while i >= 0:
		var pop := _popups[i]
		pop["age"] = float(pop["age"]) + delta
		var t := float(pop["age"]) / float(pop["dur"])
		var lbl: Label = pop["label"]
		if t >= 1.0:
			lbl.queue_free()
			_popups.remove_at(i)
		else:
			lbl.position.y -= 44.0 * delta
			lbl.modulate.a = 1.0 - pow(t, 1.6)
		i -= 1


func _unhandled_input(event: InputEvent) -> void:
	if _dawn_card_visible and _dawn_card_age >= 0.75:
		var clicked: bool = (event is InputEventMouseButton) and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		var keyed: bool = (event is InputEventKey) and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)
		if clicked or keyed:
			dawn_card_dismiss_requested.emit()
			get_viewport().set_input_as_handled()
			return
	if _end_active and _end_ready_for_click:
		var end_clicked: bool = (event is InputEventMouseButton) and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		var end_keyed: bool = _is_victory_end and (event is InputEventKey) and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER)
		if end_clicked or end_keyed:
			return_to_menu_requested.emit()
			get_viewport().set_input_as_handled()


func reset_hud() -> void:
	_end_active = false
	_end_ready_for_click = false
	_is_victory_end = false
	_victory_end_elapsed = 0.0
	_end_fade_alpha = 0.0
	_end_fade_target = 0.0
	_fade_rect.color.a = 0.0
	_end_overlay.visible = false
	_end_overlay.modulate.a = 0.0
	if _end_vbox:
		_end_vbox.visible = true
	if _victory_end_root:
		_victory_end_root.visible = false
		_victory_end_root.modulate.a = 0.0
	if _victory_logo_mat:
		_victory_logo_mat.set_shader_parameter("fade_alpha", 0.0)
	if _victory_prompt_label:
		_victory_prompt_label.modulate.a = 0.0
	if _gameplay_root:
		_gameplay_root.modulate.a = 1.0
	_end_subtitle.visible = false
	hide_dawn_card(true)
	_flash_alpha = 0.0
	_flash_rect.color.a = 0.0
	_danger_vignette_target = 0.0
	_danger_vignette_alpha = 0.0
	if _danger_vignette_rect:
		_danger_vignette_rect.modulate.a = 0.0
	clear_edge_warnings(true)
	show_night_banner("NIGHT 1", true)
	set_kraken_hud_visible(false)
	set_tutorial_skip_visible(false)
	reset_kraken_hud(1000.0)
	for pi in _pane_smoke_timers.size():
		_pane_smoke_timers[pi] = 0.0
	_pane_count = 5
	update_panes(5)
	for ui in _upgrade_flash.size():
		_upgrade_flash[ui] = 0.0
	_upgrade_levels = [0, 0, 0]
	update_upgrades(0, 0, 0)
	_oil_prev_frac = 1.0
	_oil_slosh_amp = 0.24
	update_oil(100.0, 100.0, false)
	update_dawn_progress(0.0)
	clear_tutorial_hint()
	clear_tutorial_caption(true)
	for pop in _popups:
		(pop["label"] as Label).queue_free()
	_popups.clear()


func show_main_menu(has_completed_run: bool = false) -> void:
	reset_hud()
	set_gameplay_hud_visible(false)
	_has_completed_run = has_completed_run
	_menu_active = true
	_menu_fading_out = false
	_menu_fade_elapsed = 0.0
	_menu_zoom_elapsed = 0.0
	if _menu_overlay:
		_menu_overlay.visible = true
		_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	if _menu_bg:
		_menu_bg.modulate.a = 1.0
	if _menu_art_mat:
		_menu_art_mat.set_shader_parameter("fade_alpha", 1.0)
	if _menu_ui_box:
		_menu_ui_box.modulate.a = 1.0
	if _gameplay_root:
		_gameplay_root.modulate.a = 1.0
	for btn in [_mouse_btn, _touchpad_btn]:
		if btn:
			btn.set_meta("hover_t", 0.0)
			_refresh_mode_button_visuals(btn)
	var rest_col := Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70)
	if _tutorial_link:
		_tutorial_link.text = "Replay the tutorial" if has_completed_run else "Skip the tutorial"
		_tutorial_link.add_theme_color_override("font_color", rest_col)
	if _skip_link:
		_skip_link.add_theme_color_override("font_color", rest_col)
	_layout_main_menu()
	_update_menu_atmosphere(0.0)


func hide_main_menu(immediate: bool = false) -> void:
	_menu_active = false
	if immediate or not _menu_overlay or not _menu_overlay.visible:
		_menu_fading_out = false
		_menu_fade_elapsed = 0.0
		if _menu_overlay:
			_menu_overlay.visible = false
		if _menu_bg:
			_menu_bg.modulate.a = 1.0
		if _menu_art_mat:
			_menu_art_mat.set_shader_parameter("fade_alpha", 1.0)
		if _menu_ui_box:
			_menu_ui_box.modulate.a = 1.0
		if _gameplay_root:
			_gameplay_root.modulate.a = 1.0
		return
	_menu_fading_out = true
	_menu_fade_elapsed = 0.0
	_menu_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _gameplay_root:
		_gameplay_root.modulate.a = 0.0


func set_tutorial_skip_visible(vis: bool) -> void:
	if _in_game_skip_link:
		_in_game_skip_link.visible = vis
		_in_game_skip_link.add_theme_color_override("font_color", Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70))


func set_gameplay_hud_visible(vis: bool) -> void:
	if _gameplay_root:
		_gameplay_root.visible = vis
		if vis:
			_gameplay_root.modulate.a = 1.0


func fade_out_gameplay_hud(delta: float) -> void:
	if _gameplay_root and _gameplay_root.visible:
		_gameplay_root.modulate.a = maxf(0.0, _gameplay_root.modulate.a - delta * 0.75)
		if _gameplay_root.modulate.a <= 0.002:
			_gameplay_root.visible = false


func show_night_banner(text: String, show_dawn_bar: bool) -> void:
	_night_banner_text = text
	_night_label.text = text
	_night_timer = 0.0
	_dawn_bar_bg.visible = show_dawn_bar
	if text.is_empty():
		_night_timer = 4.0
		_night_banner_alpha = 0.0
		if _night_entry_box:
			_night_entry_box.visible = false
			_night_entry_box.modulate.a = 0.0
		return
	if _night_entry_box:
		_night_entry_box.visible = true
		_night_entry_box.modulate.a = 0.0
	_night_banner_alpha = 0.0
	if text == "THE KRAKEN":
		_night_label.add_theme_font_size_override("font_size", 34)
	else:
		_night_label.add_theme_font_size_override("font_size", 22)
	_night_label.add_theme_color_override("font_color", MENU_COL_LAMP_AMBER)
	if _night_wash_ctrl:
		_night_wash_ctrl.queue_redraw()
	if _night_rule:
		_night_rule.queue_redraw()


func set_kraken_hud_visible(vis: bool) -> void:
	if _kraken_box:
		_kraken_box.visible = vis
	if vis and _kraken_rope_bar:
		_kraken_rope_bar.queue_redraw()
	if vis and _kraken_title_ctrl:
		_kraken_title_ctrl.queue_redraw()


func reset_kraken_hud(max_hp: float) -> void:
	_kraken_hp_frac = 1.0
	_kraken_trail_frac = 1.0
	_kraken_trail_start_frac = 1.0
	_kraken_trail_timer = 0.0
	if _kraken_rope_bar:
		_kraken_rope_bar.queue_redraw()
	update_tentacle_countdown(0.0, false)
	update_kraken_hp(max_hp, max_hp)


func update_kraken_hp(hp: float, max_hp: float) -> void:
	var new_frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	if new_frac < _kraken_hp_frac - 0.0001:
		_kraken_trail_start_frac = _kraken_trail_frac
		_kraken_trail_timer = 0.6
	elif new_frac > _kraken_hp_frac:
		_kraken_trail_frac = new_frac
		_kraken_trail_start_frac = new_frac
		_kraken_trail_timer = 0.0
	_kraken_hp_frac = new_frac
	if _kraken_rope_bar:
		_kraken_rope_bar.queue_redraw()


func update_tentacle_countdown(frac: float, is_warning: bool) -> void:
	if not _tentacle_bar_fill:
		return
	_tentacle_bar_fill.anchor_right = clampf(frac, 0.0, 1.0)
	var base_brass := MENU_COL_AGED_BRASS.lerp(MENU_COL_LAMP_AMBER, 0.62)
	base_brass.a = 0.92
	if is_warning:
		var blink := 0.5 + 0.5 * sin(_time_acc * 18.0)
		var ember_warn := Color("E8631A").lerp(Color("B82914"), blink * 0.65)
		ember_warn.a = 0.96
		_tentacle_bar_fill.color = ember_warn
	else:
		_tentacle_bar_fill.color = base_brass


func trigger_crack_flash() -> void:
	_flash_alpha = 0.52
	_flash_rect.color.a = _flash_alpha


func update_panes(panes_left: int) -> void:
	var clamped := clampi(panes_left, 0, _pane_boxes.size())
	if clamped < _pane_count:
		for i in range(clamped, mini(_pane_count, _pane_smoke_timers.size())):
			_pane_smoke_timers[i] = LANTERN_SMOKE_DURATION
	elif clamped > _pane_count:
		for i in _pane_smoke_timers.size():
			_pane_smoke_timers[i] = 0.0
	_pane_count = clamped
	for i in _pane_boxes.size():
		var intact := i < clamped
		_pane_boxes[i].set_meta("intact", intact)
		_pane_boxes[i].queue_redraw()


func update_upgrades(range_lv: int, width_lv: int, power_lv: int) -> void:
	var new_levels := [clampi(range_lv, 0, 4), clampi(width_lv, 0, 4), clampi(power_lv, 0, 4)]
	for i in 3:
		if new_levels[i] > _upgrade_levels[i]:
			_upgrade_flash[i] = 1.0
		_upgrade_levels[i] = new_levels[i]
	if _upgrade_ctrl:
		_upgrade_ctrl.queue_redraw()


func update_oil(oil: float, max_oil: float, sputtering: bool) -> void:
	var frac := clampf(oil / maxf(1.0, max_oil), 0.0, 1.0)
	var df := frac - _oil_prev_frac
	if absf(df) > 0.0005:
		_oil_slosh_amp = minf(1.0, _oil_slosh_amp + absf(df) * 16.0)
	_oil_prev_frac = frac
	_oil_frac = frac
	_oil_sputtering = sputtering
	_refresh_oil_label_color()
	if _oil_gauge:
		_oil_gauge.queue_redraw()


func _compute_oil_low_and_flicker() -> Vector2:
	var low_t := clampf((OIL_LOW_THRESHOLD - _oil_frac) / 0.22, 0.0, 1.0)
	if _oil_sputtering:
		low_t = 1.0
	var flicker := 0.95 + 0.05 * sin(_time_acc * 3.1)
	if low_t > 0.01:
		var sput := 0.5 + 0.5 * sin(_time_acc * 21.0 + sin(_time_acc * 7.3) * 1.4)
		var jitter := 0.5 + 0.5 * sin(_time_acc * 37.0 + 1.1)
		var min_lvl := lerpf(0.68, 0.42, low_t)
		var low_f := lerpf(min_lvl, 1.04, 0.65 * sput + 0.35 * jitter)
		flicker = lerpf(flicker, low_f, low_t)
	return Vector2(low_t, flicker)


func _refresh_oil_label_color() -> void:
	if not _oil_label:
		return
	var lf := _compute_oil_low_and_flicker()
	var low_t := lf.x
	var flicker := lf.y
	var normal_col := MENU_COL_AGED_BRASS.lerp(MENU_COL_PARCHMENT, 0.24)
	if low_t > 0.01:
		var deep_orange := Color("E8631A")
		var ember := Color("A6340C")
		var low_col := ember.lerp(deep_orange, clampf((flicker - 0.35) / 0.65, 0.0, 1.0))
		_oil_label.add_theme_color_override("font_color", normal_col.lerp(low_col, low_t))
	else:
		_oil_label.add_theme_color_override("font_color", normal_col)


func update_dawn_progress(progress_01: float) -> void:
	_dawn_bar_fill.anchor_right = clampf(progress_01, 0.0, 1.0)


func update_tutorial_hint(kind: int, screen_pos: Vector2, mouse_held: bool = false) -> void:
	_hint_kind = kind
	_hint_base_pos = screen_pos
	_hint_mouse_held = mouse_held
	if not _hint_ctrl:
		return
	if kind == HintKind.NONE:
		_hint_ctrl.visible = false
		return
	_hint_ctrl.visible = true
	match kind:
		HintKind.MOUSE_LMB:
			_hint_ctrl.size = Vector2(32.0, 44.0)
		HintKind.SPACE_KEYCAP:
			_hint_ctrl.size = Vector2(54.0, 26.0)
		HintKind.DOWN_ARROW_AND_SPACE:
			_hint_ctrl.size = Vector2(84.0, 34.0)
	_update_hint_transform()
	_hint_ctrl.queue_redraw()


func clear_tutorial_hint() -> void:
	_hint_kind = HintKind.NONE
	_hint_mouse_held = false
	if _hint_ctrl:
		_hint_ctrl.visible = false


func _update_hint_transform() -> void:
	if not _hint_ctrl or _hint_kind == HintKind.NONE:
		return
	var sz := _hint_ctrl.size
	var pos := _hint_base_pos - sz * 0.5
	if _hint_kind == HintKind.SPACE_KEYCAP or _hint_kind == HintKind.DOWN_ARROW_AND_SPACE:
		pos.y += sin(_time_acc * 3.8) * 3.5
	var vp := get_viewport()
	if vp:
		var vp_sz := vp.get_visible_rect().size
		pos.x = clampf(pos.x, 8.0, maxf(8.0, vp_sz.x - sz.x - 8.0))
		pos.y = clampf(pos.y, 8.0, maxf(8.0, vp_sz.y - sz.y - 8.0))
	_hint_ctrl.position = pos


func set_tutorial_caption(icon_kind: int, text: String, in_sky: bool = false) -> void:
	if _caption_state != CaptionState.HIDDEN and _caption_state != CaptionState.FADE_OUT:
		if _caption_icon_kind == icon_kind and _caption_text == text and _caption_in_sky == in_sky:
			_caption_has_pending = false
			return
	if _caption_state == CaptionState.FADE_OUT and _caption_has_pending and _caption_pending_icon == icon_kind and _caption_pending_text == text and _caption_pending_in_sky == in_sky:
		return
	if _caption_state == CaptionState.FADE_OUT and _caption_icon_kind == icon_kind and _caption_text == text and _caption_in_sky == in_sky and not _caption_has_pending:
		_caption_state = CaptionState.FADE_IN
		return

	if _caption_state == CaptionState.HIDDEN or _caption_alpha <= 0.001:
		_caption_has_pending = false
		_apply_caption(icon_kind, text, in_sky)
		_caption_alpha = 0.0
		_caption_state = CaptionState.FADE_IN
		if _caption_container:
			_caption_container.visible = true
			_caption_container.modulate.a = 0.0
	else:
		_caption_has_pending = true
		_caption_pending_icon = icon_kind
		_caption_pending_text = text
		_caption_pending_in_sky = in_sky
		_caption_state = CaptionState.FADE_OUT


func clear_tutorial_caption(immediate: bool = false) -> void:
	_caption_has_pending = false
	if immediate:
		_caption_state = CaptionState.HIDDEN
		_caption_alpha = 0.0
		_caption_icon_kind = CaptionIcon.NONE
		_caption_text = ""
		_caption_in_sky = false
		_caption_pending_in_sky = false
		if _caption_container:
			_caption_container.visible = false
			_caption_container.modulate.a = 0.0
	else:
		if _caption_state != CaptionState.HIDDEN:
			_caption_state = CaptionState.FADE_OUT


func _apply_caption(icon_kind: int, text: String, in_sky: bool) -> void:
	_caption_icon_kind = icon_kind
	_caption_text = text
	_caption_in_sky = in_sky
	if _caption_container:
		var anchor_y := CAPTION_ANCHOR_Y_SKY if in_sky else CAPTION_ANCHOR_Y_BOTTOM
		_caption_container.anchor_top = anchor_y
		_caption_container.anchor_bottom = anchor_y
		_caption_container.offset_top = -24.0
		_caption_container.offset_bottom = 24.0
	if _caption_label:
		_caption_label.text = text
		_caption_label.add_theme_color_override("font_color", MENU_COL_PARCHMENT)
	if _caption_icon:
		match icon_kind:
			CaptionIcon.NONE:
				_caption_icon.visible = false
			CaptionIcon.MOUSE_LMB:
				_caption_icon.visible = true
				_caption_icon.custom_minimum_size = Vector2(26.0, 36.0)
				_caption_icon.size = Vector2(26.0, 36.0)
				_caption_icon.queue_redraw()
			CaptionIcon.SPACE_KEYCAP:
				_caption_icon.visible = true
				_caption_icon.custom_minimum_size = Vector2(54.0, 26.0)
				_caption_icon.size = Vector2(54.0, 26.0)
				_caption_icon.queue_redraw()
	if _caption_glow_ctrl:
		_caption_glow_ctrl.queue_redraw()


func _update_caption_fade(delta: float) -> void:
	if not _caption_container:
		return
	match _caption_state:
		CaptionState.HIDDEN:
			return
		CaptionState.FADE_IN:
			_caption_alpha = minf(1.0, _caption_alpha + delta / CAPTION_FADE_IN_DURATION)
			var lit_t := _caption_alpha * _caption_alpha * (3.0 - 2.0 * _caption_alpha)
			_caption_container.visible = true
			_caption_container.modulate.a = lit_t
			if _caption_label:
				var warm_init := MENU_COL_AGED_BRASS.lerp(MENU_COL_LAMP_AMBER, 0.55)
				_caption_label.add_theme_color_override("font_color", warm_init.lerp(MENU_COL_PARCHMENT, pow(lit_t, 0.72)))
			if _caption_glow_ctrl:
				_caption_glow_ctrl.queue_redraw()
			if _caption_alpha >= 1.0:
				_caption_state = CaptionState.VISIBLE
				if _caption_label:
					_caption_label.add_theme_color_override("font_color", MENU_COL_PARCHMENT)
		CaptionState.VISIBLE:
			_caption_container.visible = true
			_caption_container.modulate.a = 1.0
			if _caption_glow_ctrl:
				_caption_glow_ctrl.queue_redraw()
		CaptionState.FADE_OUT:
			_caption_alpha = maxf(0.0, _caption_alpha - delta / CAPTION_FADE_OUT_DURATION)
			var out_t := _caption_alpha * _caption_alpha * (3.0 - 2.0 * _caption_alpha)
			_caption_container.modulate.a = out_t
			if _caption_glow_ctrl:
				_caption_glow_ctrl.queue_redraw()
			if _caption_alpha <= 0.0:
				if _caption_has_pending:
					_caption_has_pending = false
					_apply_caption(_caption_pending_icon, _caption_pending_text, _caption_pending_in_sky)
					_caption_state = CaptionState.FADE_IN
					_caption_container.visible = true
				else:
					_caption_state = CaptionState.HIDDEN
					_caption_icon_kind = CaptionIcon.NONE
					_caption_text = ""
					_caption_in_sky = false
					_caption_container.visible = false


func spawn_popup(screen_pos: Vector2, text: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.position = screen_pos - Vector2(120.0, 20.0)
	lbl.size = Vector2(240.0, 30.0)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)
	_popups.append({
		"label": lbl,
		"age": 0.0,
		"dur": 1.35,
	})


func set_danger_close(strength: float) -> void:
	_danger_vignette_target = clampf(strength, 0.0, 1.0)


func update_edge_warnings(warnings: Array[Dictionary]) -> void:
	for state in _edge_warning_states.values():
		(state as Dictionary)["seen"] = false

	for w in warnings:
		var wid: int = int(w.get("id", 0))
		var edge_mode: String = String(w.get("edge_mode", "auto"))
		var key := "%d_%s" % [wid, edge_mode]
		var dir: Vector2 = w.get("dir", Vector2(0.0, 1.0)) as Vector2
		if dir.length_squared() < 0.0001:
			dir = Vector2(0.0, 1.0)
		else:
			dir = dir.normalized()
		var closeness := clampf(float(w.get("closeness", 0.0)), 0.0, 1.0)
		var x_norm := clampf(float(w.get("screen_x_norm", 0.0)), -0.88, 0.88)
		var phase := float(w.get("phase", 0.0))

		if _edge_warning_states.has(key):
			var st: Dictionary = _edge_warning_states[key]
			st["seen"] = true
			st["target_alpha"] = 1.0
			st["target_dir"] = dir
			st["target_closeness"] = closeness
			st["target_x_norm"] = x_norm
		else:
			_edge_warning_states[key] = {
				"seen": true,
				"alpha": 0.0,
				"target_alpha": 1.0,
				"dir": dir,
				"target_dir": dir,
				"edge_mode": edge_mode,
				"closeness": closeness,
				"target_closeness": closeness,
				"x_norm": x_norm,
				"target_x_norm": x_norm,
				"phase": phase,
			}

	for key in _edge_warning_states.keys():
		var st: Dictionary = _edge_warning_states[key]
		if not bool(st["seen"]):
			st["target_alpha"] = 0.0

	if _edge_glow_ctrl and not _edge_warning_states.is_empty():
		_edge_glow_needs_clear_draw = true


func clear_edge_warnings(immediate: bool = false) -> void:
	if _edge_warning_states.is_empty():
		return
	if immediate:
		_edge_warning_states.clear()
		_edge_glow_needs_clear_draw = false
		if _edge_glow_ctrl:
			_edge_glow_ctrl.queue_redraw()
	else:
		for key in _edge_warning_states.keys():
			(_edge_warning_states[key] as Dictionary)["target_alpha"] = 0.0
		_edge_glow_needs_clear_draw = true


func _compute_edge_vignette_placement(st: Dictionary, vp_size: Vector2) -> Dictionary:
	var mode: String = String(st.get("edge_mode", "auto"))
	var min_dim := minf(vp_size.x, vp_size.y)
	if mode == "top" or mode == "bottom":
		var nx := clampf(float(st.get("x_norm", 0.0)), -0.88, 0.88)
		var px := (nx * 0.5 + 0.5) * vp_size.x
		var py := -8.0 if mode == "top" else (vp_size.y + 8.0)
		var outer_w := clampf(vp_size.x * 0.58, 420.0, 820.0)
		var outer_h := clampf(vp_size.y * 0.34, 170.0, 280.0)
		var inner_w := clampf(vp_size.x * 0.36, 260.0, 520.0)
		var inner_h := clampf(vp_size.y * 0.18, 90.0, 150.0)
		return {
			"pos": Vector2(px, py),
			"rot": 0.0,
			"outer_sz": Vector2(outer_w, outer_h),
			"inner_sz": Vector2(inner_w, inner_h),
		}

	var dir: Vector2 = st.get("dir", Vector2(0.0, 1.0)) as Vector2
	if dir.length_squared() < 0.0001:
		dir = Vector2(0.0, 1.0)
	else:
		dir = dir.normalized()
	var center := vp_size * 0.5
	var tx := (center.x / absf(dir.x)) if absf(dir.x) > 0.0001 else 1e9
	var ty := (center.y / absf(dir.y)) if absf(dir.y) > 0.0001 else 1e9
	var edge_pos := center + dir * (minf(tx, ty) + 8.0)
	var outer_w_a := clampf(min_dim * 0.68, 340.0, 620.0)
	var outer_h_a := clampf(min_dim * 0.30, 150.0, 240.0)
	var inner_w_a := clampf(min_dim * 0.42, 220.0, 390.0)
	var inner_h_a := clampf(min_dim * 0.16, 80.0, 130.0)
	return {
		"pos": edge_pos,
		"rot": dir.angle() + PI * 0.5,
		"outer_sz": Vector2(outer_w_a, outer_h_a),
		"inner_sz": Vector2(inner_w_a, inner_h_a),
	}


func _draw_edge_warnings() -> void:
	if not _edge_glow_ctrl or not _edge_glow_tex or _edge_warning_states.is_empty():
		return
	var vp_size := _edge_glow_ctrl.size
	if vp_size.x < 4.0 or vp_size.y < 4.0:
		return

	var amber := MENU_COL_LAMP_AMBER
	var inner_amber := amber.lerp(Color(1.0, 0.90, 0.66), 0.20)
	var items: Array[Dictionary] = []
	for st_v in _edge_warning_states.values():
		var st: Dictionary = st_v
		var fade_a := float(st.get("alpha", 0.0))
		if fade_a <= 0.002:
			continue
		var placement := _compute_edge_vignette_placement(st, vp_size)
		items.append({
			"st": st,
			"fade_a": fade_a,
			"pos": placement["pos"] as Vector2,
			"rot": float(placement["rot"]),
			"outer_sz": placement["outer_sz"] as Vector2,
			"inner_sz": placement["inner_sz"] as Vector2,
		})

	for idx in items.size():
		var it := items[idx]
		var st: Dictionary = it["st"]
		var pos: Vector2 = it["pos"]
		var rot: float = float(it["rot"])
		var outer_sz: Vector2 = it["outer_sz"]
		var inner_sz: Vector2 = it["inner_sz"]
		var fade_a: float = float(it["fade_a"])

		var overlap_weight := 0.0
		for other_idx in items.size():
			var o := items[other_idx]
			var dist := pos.distance_to(o["pos"] as Vector2)
			var w_near := clampf(1.0 - dist / 240.0, 0.0, 1.0)
			overlap_weight += w_near * float(o["fade_a"])
		var crowd_scale := 1.0 / sqrt(maxf(1.0, overlap_weight))

		var closeness := clampf(float(st.get("closeness", 0.0)), 0.0, 1.0)
		var strength := lerpf(0.58, 1.0, closeness)
		var phase := float(st.get("phase", 0.0))
		var pulse := 0.78 + 0.22 * sin(_time_acc * 2.4 + phase * 0.25)
		var a_total := clampf(fade_a * strength * pulse * crowd_scale, 0.0, 1.0)

		_edge_glow_ctrl.draw_set_transform(pos, rot, Vector2.ONE)
		var outer_col := Color(amber.r, amber.g, amber.b, 0.28 * a_total)
		_edge_glow_ctrl.draw_texture_rect(_edge_glow_tex, Rect2(-outer_sz * 0.5, outer_sz), false, outer_col)

		var core_col := Color(inner_amber.r, inner_amber.g, inner_amber.b, 0.34 * a_total)
		_edge_glow_ctrl.draw_texture_rect(_edge_glow_tex, Rect2(-inner_sz * 0.5, inner_sz), false, core_col)

	_edge_glow_ctrl.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func show_lose_screen(nights_survived: int, things_burned: int) -> void:
	clear_edge_warnings()
	set_danger_close(0.0)
	set_kraken_hud_visible(false)
	_is_victory_end = false
	_end_active = true
	_end_ready_for_click = false
	_end_fade_target = 1.0
	_end_overlay.visible = true
	_end_overlay.modulate.a = 0.0
	if _end_vbox:
		_end_vbox.visible = true
	if _victory_end_root:
		_victory_end_root.visible = false
	_end_title.text = "The light went out"
	_end_title.add_theme_color_override("font_color", Color(0.85, 0.80, 0.72))
	_end_subtitle.visible = false
	_end_stats.text = "Nights survived: %d\nThings burned: %d" % [nights_survived, things_burned]
	_end_prompt.text = "Click to play again"


func show_dawn_screen(nights_survived: int, things_burned: int) -> void:
	clear_edge_warnings()
	set_danger_close(0.0)
	set_kraken_hud_visible(false)
	_is_victory_end = false
	_end_active = true
	_end_ready_for_click = false
	_end_fade_target = 0.35
	_end_overlay.visible = true
	_end_overlay.modulate.a = 0.0
	if _end_vbox:
		_end_vbox.visible = true
	if _victory_end_root:
		_victory_end_root.visible = false
	_end_title.text = "Dawn breaks"
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.68))
	_end_subtitle.visible = false
	_end_stats.text = "Nights survived: %d\nThings burned: %d" % [nights_survived, things_burned]
	_end_prompt.text = "Click to play again"


func show_dawn_card(night_survived: int, creatures_burned: int, upgrades_found: int) -> void:
	clear_edge_warnings()
	set_danger_close(0.0)
	if _dawn_card_title:
		_dawn_card_title.text = "NIGHT %d SURVIVED" % night_survived
	if _dawn_card_burned_val:
		_dawn_card_burned_val.text = "%d" % creatures_burned
	if _dawn_card_upgrades_val:
		_dawn_card_upgrades_val.text = "%d" % upgrades_found
	if _dawn_card_footer:
		_dawn_card_footer.text = "Night %d approaches..." % (night_survived + 1)
	_dawn_card_visible = true
	_dawn_card_target = 1.0
	_dawn_card_age = 0.0
	if _dawn_card:
		_dawn_card.visible = true


func hide_dawn_card(immediate: bool = false) -> void:
	_dawn_card_visible = false
	_dawn_card_target = 0.0
	if immediate:
		_dawn_card_alpha = 0.0
		if _dawn_card:
			_dawn_card.modulate.a = 0.0
			_dawn_card.visible = false


func show_victory_screen(_things_burned: int, _panes_left: int) -> void:
	clear_edge_warnings()
	set_danger_close(0.0)
	set_kraken_hud_visible(false)
	_is_victory_end = true
	_victory_end_elapsed = 0.0
	_end_active = true
	_end_ready_for_click = false
	_end_fade_target = 0.14
	_end_overlay.visible = true
	_end_overlay.modulate.a = 1.0
	if _end_vbox:
		_end_vbox.visible = false
	if _victory_end_root:
		_victory_end_root.visible = true
		_victory_end_root.modulate.a = 0.0
	if _victory_logo_mat:
		_victory_logo_mat.set_shader_parameter("fade_alpha", 0.0)
	if _victory_prompt_label:
		_victory_prompt_label.modulate.a = 0.0
	_layout_victory_end()


func _build_hud() -> void:
	_init_menu_fonts()

	# Root control covering viewport
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Soft screen-edge vignette behind HUD & menus
	var vig_grad := Gradient.new()
	vig_grad.set_color(0, Color(0.01, 0.015, 0.028, 0.0))
	vig_grad.set_color(1, Color(0.01, 0.015, 0.028, 0.56))
	vig_grad.add_point(0.50, Color(0.01, 0.015, 0.028, 0.0))
	vig_grad.add_point(0.72, Color(0.01, 0.015, 0.028, 0.22))
	vig_grad.add_point(0.90, Color(0.01, 0.015, 0.028, 0.42))

	var vig_tex := GradientTexture2D.new()
	vig_tex.gradient = vig_grad
	vig_tex.fill = GradientTexture2D.FILL_RADIAL
	vig_tex.fill_from = Vector2(0.5, 0.5)
	vig_tex.fill_to = Vector2(1.0, 1.0)
	vig_tex.width = 128
	vig_tex.height = 128

	var vignette_rect := TextureRect.new()
	vignette_rect.texture = vig_tex
	vignette_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette_rect.stretch_mode = TextureRect.STRETCH_SCALE
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette_rect)

	# Danger-close extra edge-darkening vignette
	var dv_grad := Gradient.new()
	dv_grad.set_color(0, Color(0.005, 0.008, 0.018, 0.0))
	dv_grad.set_color(1, Color(0.005, 0.008, 0.018, 0.72))
	dv_grad.add_point(0.48, Color(0.005, 0.008, 0.018, 0.0))
	dv_grad.add_point(0.72, Color(0.005, 0.008, 0.018, 0.30))
	dv_grad.add_point(0.90, Color(0.005, 0.008, 0.018, 0.56))

	var dv_tex := GradientTexture2D.new()
	dv_tex.gradient = dv_grad
	dv_tex.fill = GradientTexture2D.FILL_RADIAL
	dv_tex.fill_from = Vector2(0.5, 0.5)
	dv_tex.fill_to = Vector2(1.0, 1.0)
	dv_tex.width = 128
	dv_tex.height = 128

	_danger_vignette_rect = TextureRect.new()
	_danger_vignette_rect.texture = dv_tex
	_danger_vignette_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_danger_vignette_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_danger_vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_danger_vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_danger_vignette_rect.modulate.a = 0.0
	root.add_child(_danger_vignette_rect)

	# Gameplay HUD container (hidden while main menu is active)
	_gameplay_root = Control.new()
	_gameplay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameplay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_gameplay_root)

	# Off-screen & other-view edge warning soft pulsing amber vignette layer
	var eg_grad := Gradient.new()
	eg_grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	eg_grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	eg_grad.add_point(0.20, Color(1.0, 1.0, 1.0, 0.76))
	eg_grad.add_point(0.42, Color(1.0, 1.0, 1.0, 0.40))
	eg_grad.add_point(0.66, Color(1.0, 1.0, 1.0, 0.14))
	eg_grad.add_point(0.85, Color(1.0, 1.0, 1.0, 0.03))
	_edge_glow_tex = GradientTexture2D.new()
	_edge_glow_tex.gradient = eg_grad
	_edge_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_edge_glow_tex.fill_from = Vector2(0.5, 0.5)
	_edge_glow_tex.fill_to = Vector2(0.5, 0.0)
	_edge_glow_tex.width = 128
	_edge_glow_tex.height = 128

	var eg_mat := CanvasItemMaterial.new()
	eg_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_edge_glow_ctrl = Control.new()
	_edge_glow_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edge_glow_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edge_glow_ctrl.material = eg_mat
	_edge_glow_ctrl.draw.connect(_draw_edge_warnings)
	_gameplay_root.add_child(_edge_glow_ctrl)

	# Top centre: Night banner (keeper's logbook entry) and thin dawn bar
	var top_box := VBoxContainer.new()
	top_box.anchor_left = 0.5
	top_box.anchor_right = 0.5
	top_box.anchor_top = 0.0
	top_box.offset_left = -380.0
	top_box.offset_right = 380.0
	top_box.offset_top = 18.0
	top_box.offset_bottom = 86.0
	top_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	top_box.add_theme_constant_override("separation", 6)
	top_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameplay_root.add_child(top_box)

	_dawn_bar_bg = Panel.new()
	_dawn_bar_bg.custom_minimum_size = Vector2(260.0, 6.0)
	_dawn_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dawn_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dawn_style := StyleBoxFlat.new()
	dawn_style.bg_color = Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.78)
	dawn_style.border_color = Color(MENU_COL_AGED_BRASS.r, MENU_COL_AGED_BRASS.g, MENU_COL_AGED_BRASS.b, 0.72)
	dawn_style.set_border_width_all(1)
	dawn_style.set_corner_radius_all(3)
	_dawn_bar_bg.add_theme_stylebox_override("panel", dawn_style)
	top_box.add_child(_dawn_bar_bg)

	_dawn_bar_fill = ColorRect.new()
	_dawn_bar_fill.color = MENU_COL_LAMP_AMBER.lerp(MENU_COL_PARCHMENT, 0.35)
	_dawn_bar_fill.color.a = 0.92
	_dawn_bar_fill.anchor_left = 0.0
	_dawn_bar_fill.anchor_top = 0.0
	_dawn_bar_fill.anchor_bottom = 1.0
	_dawn_bar_fill.anchor_right = 0.0
	_dawn_bar_fill.offset_left = 1.0
	_dawn_bar_fill.offset_top = 1.0
	_dawn_bar_fill.offset_bottom = -1.0
	_dawn_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dawn_bar_bg.add_child(_dawn_bar_fill)

	_night_entry_box = VBoxContainer.new()
	_night_entry_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_night_entry_box.add_theme_constant_override("separation", 2)
	_night_entry_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_box.add_child(_night_entry_box)

	_night_title_mat = ShaderMaterial.new()
	_night_title_mat.shader = load("res://shaders/menu_title_brass.gdshader")
	_night_title_mat.set_shader_parameter("lamp_flicker", 1.0)
	_night_title_mat.set_shader_parameter("beam_active", 0.0)
	_night_title_mat.set_shader_parameter("title_beam_boost", 0.22)
	_night_title_mat.set_shader_parameter("title_uv_min", Vector2(0.32, 0.04))
	_night_title_mat.set_shader_parameter("title_uv_max", Vector2(0.68, 0.10))

	_night_label = Label.new()
	_night_label.text = "NIGHT 1"
	_night_label.uppercase = true
	_night_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _menu_font_regular:
		_night_label.add_theme_font_override("font", _menu_font_regular)
	_night_label.add_theme_font_size_override("font_size", 22)
	_night_label.add_theme_color_override("font_color", MENU_COL_LAMP_AMBER)
	_night_label.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.92))
	_night_label.add_theme_constant_override("outline_size", 4)
	_night_label.add_theme_color_override("font_shadow_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.72))
	_night_label.add_theme_constant_override("shadow_offset_x", 0)
	_night_label.add_theme_constant_override("shadow_offset_y", 2)
	_night_label.add_theme_constant_override("shadow_outline_size", 7)
	_night_label.material = _night_title_mat
	_night_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_entry_box.add_child(_night_label)

	_night_wash_ctrl = Control.new()
	_night_wash_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night_wash_ctrl.show_behind_parent = true
	_night_wash_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_wash_ctrl.draw.connect(_draw_night_wash)
	_night_label.add_child(_night_wash_ctrl)

	_night_rule = Control.new()
	_night_rule.custom_minimum_size = Vector2(360.0, 10.0)
	_night_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_night_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night_rule.draw.connect(_draw_night_rule)
	_night_entry_box.add_child(_night_rule)

	# Bottom left: 5 lantern lives, engraved upgrade line, brass oil reservoir gauge
	var bl_box := VBoxContainer.new()
	bl_box.anchor_left = 0.0
	bl_box.anchor_top = 1.0
	bl_box.anchor_bottom = 1.0
	bl_box.offset_left = 22.0
	bl_box.offset_top = -106.0
	bl_box.offset_right = 310.0
	bl_box.offset_bottom = -18.0
	bl_box.add_theme_constant_override("separation", 7)
	bl_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameplay_root.add_child(bl_box)

	var panes_row := HBoxContainer.new()
	panes_row.add_theme_constant_override("separation", 7)
	panes_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_box.add_child(panes_row)

	for i in 5:
		var p := Control.new()
		p.custom_minimum_size = Vector2(22.0, 28.0)
		p.set_meta("intact", true)
		p.set_meta("index", i)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.draw.connect(_draw_pane_marker.bind(p))
		panes_row.add_child(p)
		_pane_boxes.append(p)

	_upgrade_ctrl = Control.new()
	_upgrade_ctrl.custom_minimum_size = Vector2(276.0, 18.0)
	_upgrade_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_ctrl.draw.connect(_draw_upgrades)
	bl_box.add_child(_upgrade_ctrl)

	var oil_row := HBoxContainer.new()
	oil_row.add_theme_constant_override("separation", 8)
	oil_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_box.add_child(oil_row)

	_oil_label = Label.new()
	_oil_label.text = "OIL"
	_oil_label.uppercase = true
	_oil_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _menu_font_regular:
		_oil_label.add_theme_font_override("font", _menu_font_regular)
	_oil_label.add_theme_font_size_override("font_size", 13)
	_oil_label.add_theme_color_override("font_color", MENU_COL_AGED_BRASS.lerp(MENU_COL_PARCHMENT, 0.24))
	_oil_label.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.90))
	_oil_label.add_theme_constant_override("outline_size", 3)
	_oil_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oil_row.add_child(_oil_label)

	_oil_gauge = Control.new()
	_oil_gauge.custom_minimum_size = Vector2(184.0, 20.0)
	_oil_gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_oil_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oil_gauge.draw.connect(_draw_oil_gauge)
	oil_row.add_child(_oil_gauge)

	# Bottom centre: Kraken Boss Health (thick frayed magenta rope in brass frame) & Tentacle Strike Countdown
	_kraken_box = VBoxContainer.new()
	_kraken_box.anchor_left = 0.5
	_kraken_box.anchor_right = 0.5
	_kraken_box.anchor_top = 1.0
	_kraken_box.anchor_bottom = 1.0
	_kraken_box.offset_left = -220.0
	_kraken_box.offset_right = 220.0
	_kraken_box.offset_top = -78.0
	_kraken_box.offset_bottom = -18.0
	_kraken_box.add_theme_constant_override("separation", 4)
	_kraken_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kraken_box.visible = false
	_gameplay_root.add_child(_kraken_box)

	_kraken_title_ctrl = Control.new()
	_kraken_title_ctrl.custom_minimum_size = Vector2(440.0, 18.0)
	_kraken_title_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kraken_title_ctrl.draw.connect(_draw_kraken_title)
	_kraken_box.add_child(_kraken_title_ctrl)

	_kraken_rope_bar = Control.new()
	_kraken_rope_bar.custom_minimum_size = Vector2(440.0, 22.0)
	_kraken_rope_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kraken_rope_bar.draw.connect(_draw_kraken_rope_bar)
	_kraken_box.add_child(_kraken_rope_bar)

	var tentacle_bar_frame := Panel.new()
	tentacle_bar_frame.custom_minimum_size = Vector2(440.0, 7.0)
	tentacle_bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tbar_style := StyleBoxFlat.new()
	tbar_style.bg_color = Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.88)
	tbar_style.border_color = Color(MENU_COL_AGED_BRASS.r, MENU_COL_AGED_BRASS.g, MENU_COL_AGED_BRASS.b, 0.72)
	tbar_style.set_border_width_all(1)
	tbar_style.set_corner_radius_all(2)
	tentacle_bar_frame.add_theme_stylebox_override("panel", tbar_style)
	_kraken_box.add_child(tentacle_bar_frame)

	var tbar_inner := Control.new()
	tbar_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	tbar_inner.offset_left = 1.0
	tbar_inner.offset_top = 1.0
	tbar_inner.offset_right = -1.0
	tbar_inner.offset_bottom = -1.0
	tbar_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tentacle_bar_frame.add_child(tbar_inner)

	_tentacle_bar_fill = ColorRect.new()
	var tbar_brass := MENU_COL_AGED_BRASS.lerp(MENU_COL_LAMP_AMBER, 0.62)
	tbar_brass.a = 0.92
	_tentacle_bar_fill.color = tbar_brass
	_tentacle_bar_fill.anchor_left = 0.0
	_tentacle_bar_fill.anchor_top = 0.0
	_tentacle_bar_fill.anchor_bottom = 1.0
	_tentacle_bar_fill.anchor_right = 0.0
	_tentacle_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tbar_inner.add_child(_tentacle_bar_fill)

	# Top right: small "Skip" link shown during Night 0 tutorial
	_in_game_skip_link = Label.new()
	_in_game_skip_link.text = "Skip"
	_in_game_skip_link.uppercase = true
	_in_game_skip_link.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_in_game_skip_link.anchor_left = 1.0
	_in_game_skip_link.anchor_right = 1.0
	_in_game_skip_link.anchor_top = 0.0
	_in_game_skip_link.offset_left = -90.0
	_in_game_skip_link.offset_right = -22.0
	_in_game_skip_link.offset_top = 18.0
	_in_game_skip_link.offset_bottom = 44.0
	if _menu_font_regular:
		_in_game_skip_link.add_theme_font_override("font", _menu_font_regular)
	_in_game_skip_link.add_theme_font_size_override("font_size", 13)
	_in_game_skip_link.add_theme_color_override("font_color", Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70))
	_in_game_skip_link.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.85))
	_in_game_skip_link.add_theme_constant_override("outline_size", 2)
	_in_game_skip_link.mouse_filter = Control.MOUSE_FILTER_STOP
	_in_game_skip_link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_in_game_skip_link.visible = false
	_in_game_skip_link.gui_input.connect(_on_in_game_skip_link_gui_input)
	_in_game_skip_link.mouse_entered.connect(_on_in_game_skip_link_mouse_entered)
	_in_game_skip_link.mouse_exited.connect(_on_in_game_skip_link_mouse_exited)
	_gameplay_root.add_child(_in_game_skip_link)

	# Night 0 tutorial caption (centered in bottom third over the water, or above lighthouse in sky for side view)
	_caption_container = Control.new()
	_caption_container.anchor_left = 0.0
	_caption_container.anchor_right = 1.0
	_caption_container.anchor_top = CAPTION_ANCHOR_Y_BOTTOM
	_caption_container.anchor_bottom = CAPTION_ANCHOR_Y_BOTTOM
	_caption_container.offset_top = -24.0
	_caption_container.offset_bottom = 24.0
	_caption_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_container.visible = false
	_gameplay_root.add_child(_caption_container)

	var cap_grad := Gradient.new()
	cap_grad.set_color(0, Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.55))
	cap_grad.set_color(1, Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.0))
	cap_grad.add_point(0.45, Color(MENU_COL_AGED_BRASS.r, MENU_COL_AGED_BRASS.g, MENU_COL_AGED_BRASS.b, 0.22))
	_caption_glow_tex = GradientTexture2D.new()
	_caption_glow_tex.gradient = cap_grad
	_caption_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_caption_glow_tex.fill_from = Vector2(0.5, 0.5)
	_caption_glow_tex.fill_to = Vector2(0.5, 0.0)
	_caption_glow_tex.width = 96
	_caption_glow_tex.height = 48

	var cap_glow_mat := CanvasItemMaterial.new()
	cap_glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_caption_glow_ctrl = Control.new()
	_caption_glow_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption_glow_ctrl.material = cap_glow_mat
	_caption_glow_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_glow_ctrl.draw.connect(_draw_caption_glow)
	_caption_container.add_child(_caption_glow_ctrl)

	_caption_box = HBoxContainer.new()
	_caption_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_caption_box.add_theme_constant_override("separation", 8)
	_caption_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_container.add_child(_caption_box)

	_caption_icon = Control.new()
	_caption_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_caption_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_icon.visible = false
	_caption_icon.draw.connect(_draw_caption_icon)
	_caption_box.add_child(_caption_icon)

	_caption_label = Label.new()
	_caption_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _menu_font_regular:
		_caption_label.add_theme_font_override("font", _menu_font_regular)
	_caption_label.add_theme_font_size_override("font_size", 26)
	_caption_label.add_theme_color_override("font_color", MENU_COL_PARCHMENT)
	_caption_label.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.94))
	_caption_label.add_theme_constant_override("outline_size", 5)
	_caption_label.add_theme_color_override("font_shadow_color", Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.24))
	_caption_label.add_theme_constant_override("shadow_offset_x", 0)
	_caption_label.add_theme_constant_override("shadow_offset_y", 0)
	_caption_label.add_theme_constant_override("shadow_outline_size", 9)
	_caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_box.add_child(_caption_label)

	# Single tutorial hint icon overlay
	_hint_ctrl = Control.new()
	_hint_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_ctrl.visible = false
	_hint_ctrl.draw.connect(_draw_tutorial_hint)
	_gameplay_root.add_child(_hint_ctrl)

	# White flash overlay (pane crack)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.98, 0.94, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash_rect)

	# Black fade overlay
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.01, 0.015, 0.02, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade_rect)

	# Main menu overlay with #0E1620 backdrop, aspect-preserved artwork, and controls below
	_menu_overlay = Control.new()
	_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.visible = false
	_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_menu_overlay)

	_menu_bg = ColorRect.new()
	_menu_bg.color = MENU_COL_NIGHT_INK
	_menu_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_overlay.add_child(_menu_bg)

	var art_tex := load("res://assets/textures/title_artwork.jpeg") as Texture2D
	_menu_art_mat = ShaderMaterial.new()
	_menu_art_mat.shader = load("res://shaders/title_artwork.gdshader")
	_menu_art_mat.set_shader_parameter("viewport_size", Vector2(1280.0, 720.0))
	_menu_art_mat.set_shader_parameter("time_sec", 0.0)
	_menu_art_mat.set_shader_parameter("zoom_t", 0.0)
	_menu_art_mat.set_shader_parameter("lamp_flicker", 1.0)
	_menu_art_mat.set_shader_parameter("beam_pulse", 0.5)
	_menu_art_mat.set_shader_parameter("fade_alpha", 1.0)

	_menu_art = TextureRect.new()
	_menu_art.texture = art_tex
	_menu_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_menu_art.stretch_mode = TextureRect.STRETCH_SCALE
	_menu_art.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_menu_art.material = _menu_art_mat
	_menu_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_overlay.add_child(_menu_art)

	_menu_ui_box = VBoxContainer.new()
	_menu_ui_box.anchor_left = 0.0
	_menu_ui_box.anchor_right = 1.0
	_menu_ui_box.anchor_top = 0.0
	_menu_ui_box.anchor_bottom = 0.0
	_menu_ui_box.offset_left = 24.0
	_menu_ui_box.offset_right = -24.0
	_menu_ui_box.offset_top = 440.0
	_menu_ui_box.offset_bottom = 706.0
	_menu_ui_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_ui_box.add_theme_constant_override("separation", 10)
	_menu_ui_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_overlay.add_child(_menu_ui_box)

	_menu_subtitle = Label.new()
	_menu_subtitle.text = "Things are coming for the light. Keep it burning until dawn."
	_menu_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_subtitle.add_theme_font_override("font", _menu_font_italic)
	_menu_subtitle.add_theme_font_size_override("font_size", 19)
	_menu_subtitle.add_theme_color_override("font_color", Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.94))
	_menu_subtitle.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.90))
	_menu_subtitle.add_theme_constant_override("outline_size", 4)
	_menu_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_ui_box.add_child(_menu_subtitle)

	_menu_cta_spacer = Control.new()
	_menu_cta_spacer.custom_minimum_size = Vector2(0.0, 18.0)
	_menu_cta_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_ui_box.add_child(_menu_cta_spacer)

	var modes_row := HBoxContainer.new()
	modes_row.alignment = BoxContainer.ALIGNMENT_CENTER
	modes_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modes_row.add_theme_constant_override("separation", 24)
	modes_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_ui_box.add_child(modes_row)

	_mouse_btn = _create_mode_button("Play with mouse", false)
	_mouse_btn.pressed.connect(_on_mode_button_pressed.bind(false))
	modes_row.add_child(_mouse_btn)

	_touchpad_btn = _create_mode_button("Play with touchpad", true)
	_touchpad_btn.pressed.connect(_on_mode_button_pressed.bind(true))
	modes_row.add_child(_touchpad_btn)

	_menu_skip_spacer = Control.new()
	_menu_skip_spacer.custom_minimum_size = Vector2(0.0, 12.0)
	_menu_skip_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_ui_box.add_child(_menu_skip_spacer)

	var links_row := HBoxContainer.new()
	links_row.alignment = BoxContainer.ALIGNMENT_CENTER
	links_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	links_row.add_theme_constant_override("separation", 28)
	links_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_ui_box.add_child(links_row)

	var link_rest_col := Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70)
	_tutorial_link = Label.new()
	_tutorial_link.text = "Skip the tutorial"
	_tutorial_link.uppercase = true
	_tutorial_link.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tutorial_link.add_theme_font_override("font", _menu_font_regular)
	_tutorial_link.add_theme_font_size_override("font_size", 13)
	_tutorial_link.add_theme_color_override("font_color", link_rest_col)
	_tutorial_link.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.85))
	_tutorial_link.add_theme_constant_override("outline_size", 2)
	_tutorial_link.mouse_filter = Control.MOUSE_FILTER_STOP
	_tutorial_link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tutorial_link.gui_input.connect(_on_tutorial_link_gui_input)
	_tutorial_link.mouse_entered.connect(_on_tutorial_link_mouse_entered)
	_tutorial_link.mouse_exited.connect(_on_tutorial_link_mouse_exited)
	links_row.add_child(_tutorial_link)

	_skip_link = Label.new()
	_skip_link.text = "Skip to the kraken"
	_skip_link.uppercase = true
	_skip_link.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_link.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_skip_link.add_theme_font_override("font", _menu_font_regular)
	_skip_link.add_theme_font_size_override("font_size", 13)
	_skip_link.add_theme_color_override("font_color", link_rest_col)
	_skip_link.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.85))
	_skip_link.add_theme_constant_override("outline_size", 2)
	_skip_link.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip_link.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_link.gui_input.connect(_on_skip_link_gui_input)
	_skip_link.mouse_entered.connect(_on_skip_link_mouse_entered)
	_skip_link.mouse_exited.connect(_on_skip_link_mouse_exited)
	links_row.add_child(_skip_link)

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_layout_main_menu):
		vp.size_changed.connect(_layout_main_menu)
	_menu_overlay.resized.connect(_layout_main_menu)
	_layout_main_menu()

	# End / Dawn / Victory overlay
	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	_end_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_end_overlay)

	_end_vbox = VBoxContainer.new()
	_end_vbox.anchor_left = 0.5
	_end_vbox.anchor_right = 0.5
	_end_vbox.anchor_top = 0.5
	_end_vbox.anchor_bottom = 0.5
	_end_vbox.offset_left = -380.0
	_end_vbox.offset_right = 380.0
	_end_vbox.offset_top = -120.0
	_end_vbox.offset_bottom = 120.0
	_end_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_vbox.add_theme_constant_override("separation", 12)
	_end_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_overlay.add_child(_end_vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 36)
	_end_title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_end_title.add_theme_constant_override("outline_size", 5)
	_end_vbox.add_child(_end_title)

	_end_subtitle = Label.new()
	_end_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_subtitle.add_theme_font_size_override("font_size", 21)
	_end_subtitle.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
	_end_subtitle.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_end_subtitle.add_theme_constant_override("outline_size", 4)
	_end_subtitle.visible = false
	_end_vbox.add_child(_end_subtitle)

	_end_stats = Label.new()
	_end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats.add_theme_font_size_override("font_size", 20)
	_end_stats.add_theme_color_override("font_color", Color(0.84, 0.86, 0.88))
	_end_stats.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_end_stats.add_theme_constant_override("outline_size", 4)
	_end_vbox.add_child(_end_stats)

	_end_prompt = Label.new()
	_end_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_prompt.add_theme_font_size_override("font_size", 17)
	_end_prompt.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	_end_prompt.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_end_prompt.add_theme_constant_override("outline_size", 4)
	_end_vbox.add_child(_end_prompt)

	# Victory logo end screen (fades in over golden dawn sea after Kraken defeat)
	_victory_end_root = Control.new()
	_victory_end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_end_root.visible = false
	_victory_end_root.modulate.a = 0.0
	_victory_end_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_overlay.add_child(_victory_end_root)

	var scrim_grad := Gradient.new()
	scrim_grad.set_color(0, Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.22))
	scrim_grad.set_color(1, Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.0))
	scrim_grad.add_point(0.45, Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.12))
	scrim_grad.add_point(0.78, Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.02))
	var scrim_tex := GradientTexture2D.new()
	scrim_tex.gradient = scrim_grad
	scrim_tex.fill = GradientTexture2D.FILL_RADIAL
	scrim_tex.fill_from = Vector2(0.5, 0.5)
	scrim_tex.fill_to = Vector2(0.5, 0.0)
	scrim_tex.width = 128
	scrim_tex.height = 128

	_victory_logo_scrim = TextureRect.new()
	_victory_logo_scrim.texture = scrim_tex
	_victory_logo_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_logo_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	_victory_logo_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_end_root.add_child(_victory_logo_scrim)

	_victory_logo_mat = ShaderMaterial.new()
	_victory_logo_mat.shader = load("res://shaders/victory_logo.gdshader")
	_victory_logo_mat.set_shader_parameter("fade_alpha", 0.0)
	_victory_logo_mat.set_shader_parameter("time_sec", 0.0)

	_victory_logo_rect = TextureRect.new()
	_victory_logo_rect.texture = art_tex
	_victory_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_logo_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_victory_logo_rect.material = _victory_logo_mat
	_victory_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_end_root.add_child(_victory_logo_rect)

	_victory_quote_label = Label.new()
	_victory_quote_label.text = "The light held. Dawn has come."
	_victory_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_quote_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _menu_font_italic:
		_victory_quote_label.add_theme_font_override("font", _menu_font_italic)
	_victory_quote_label.add_theme_font_size_override("font_size", 25)
	_victory_quote_label.add_theme_color_override("font_color", MENU_COL_PARCHMENT)
	_victory_quote_label.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.96))
	_victory_quote_label.add_theme_constant_override("outline_size", 6)
	_victory_quote_label.add_theme_color_override("font_shadow_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.85))
	_victory_quote_label.add_theme_constant_override("shadow_offset_x", 0)
	_victory_quote_label.add_theme_constant_override("shadow_offset_y", 2)
	_victory_quote_label.add_theme_constant_override("shadow_outline_size", 9)
	_victory_quote_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_end_root.add_child(_victory_quote_label)

	_victory_prompt_label = Label.new()
	_victory_prompt_label.text = "Click to return to title"
	_victory_prompt_label.uppercase = true
	_victory_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _menu_font_regular:
		_victory_prompt_label.add_theme_font_override("font", _menu_font_regular)
	_victory_prompt_label.add_theme_font_size_override("font_size", 14)
	_victory_prompt_label.add_theme_color_override("font_color", MENU_COL_PARCHMENT.lerp(MENU_COL_LAMP_AMBER, 0.25))
	_victory_prompt_label.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.96))
	_victory_prompt_label.add_theme_constant_override("outline_size", 5)
	_victory_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_prompt_label.modulate.a = 0.0
	_victory_end_root.add_child(_victory_prompt_label)

	if vp and not vp.size_changed.is_connected(_layout_victory_end):
		vp.size_changed.connect(_layout_victory_end)
	_end_overlay.resized.connect(_layout_victory_end)
	_layout_victory_end()

	# Between-night Dawn Summary Card
	_dawn_card = PanelContainer.new()
	_dawn_card.anchor_left = 0.5
	_dawn_card.anchor_right = 0.5
	_dawn_card.anchor_top = 0.5
	_dawn_card.anchor_bottom = 0.5
	_dawn_card.offset_left = -210.0
	_dawn_card.offset_right = 210.0
	_dawn_card.offset_top = -105.0
	_dawn_card.offset_bottom = 105.0
	_dawn_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dawn_card.visible = false
	_dawn_card.modulate.a = 0.0
	var dc_style := StyleBoxFlat.new()
	dc_style.bg_color = Color(0.03, 0.042, 0.072, 0.88)
	dc_style.border_color = Color(0.96, 0.78, 0.36, 0.90)
	dc_style.set_border_width_all(2)
	dc_style.set_corner_radius_all(10)
	dc_style.content_margin_left = 30.0
	dc_style.content_margin_right = 30.0
	dc_style.content_margin_top = 24.0
	dc_style.content_margin_bottom = 22.0
	_dawn_card.add_theme_stylebox_override("panel", dc_style)
	root.add_child(_dawn_card)

	var dc_vbox := VBoxContainer.new()
	dc_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	dc_vbox.add_theme_constant_override("separation", 12)
	dc_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dawn_card.add_child(dc_vbox)

	_dawn_card_title = Label.new()
	_dawn_card_title.text = "NIGHT 1 SURVIVED"
	_dawn_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dawn_card_title.add_theme_font_size_override("font_size", 28)
	_dawn_card_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52))
	_dawn_card_title.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.90))
	_dawn_card_title.add_theme_constant_override("outline_size", 4)
	dc_vbox.add_child(_dawn_card_title)

	var dc_rule := ColorRect.new()
	dc_rule.custom_minimum_size = Vector2(0.0, 1.5)
	dc_rule.color = Color(0.95, 0.78, 0.38, 0.45)
	dc_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dc_vbox.add_child(dc_rule)

	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 7)
	stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dc_vbox.add_child(stats_box)

	var row1 := HBoxContainer.new()
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(row1)
	var lbl1 := Label.new()
	lbl1.text = "Creatures burned"
	lbl1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl1.add_theme_font_size_override("font_size", 18)
	lbl1.add_theme_color_override("font_color", Color(0.84, 0.86, 0.88))
	row1.add_child(lbl1)
	_dawn_card_burned_val = Label.new()
	_dawn_card_burned_val.text = "0"
	_dawn_card_burned_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dawn_card_burned_val.add_theme_font_size_override("font_size", 20)
	_dawn_card_burned_val.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	row1.add_child(_dawn_card_burned_val)

	var row2 := HBoxContainer.new()
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(row2)
	var lbl2 := Label.new()
	lbl2.text = "Upgrades found"
	lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl2.add_theme_font_size_override("font_size", 18)
	lbl2.add_theme_color_override("font_color", Color(0.84, 0.86, 0.88))
	row2.add_child(lbl2)
	_dawn_card_upgrades_val = Label.new()
	_dawn_card_upgrades_val.text = "0"
	_dawn_card_upgrades_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dawn_card_upgrades_val.add_theme_font_size_override("font_size", 20)
	_dawn_card_upgrades_val.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	row2.add_child(_dawn_card_upgrades_val)

	_dawn_card_footer = Label.new()
	_dawn_card_footer.text = "Night 2 approaches..."
	_dawn_card_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dawn_card_footer.add_theme_font_size_override("font_size", 14)
	_dawn_card_footer.add_theme_color_override("font_color", Color(0.82, 0.80, 0.72, 0.80))
	dc_vbox.add_child(_dawn_card_footer)


func _init_menu_fonts() -> void:
	var fallback_reg := SystemFont.new()
	fallback_reg.font_names = PackedStringArray(["Georgia", "Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"])
	fallback_reg.font_italic = false
	_menu_font_regular = fallback_reg

	var fallback_ital := SystemFont.new()
	fallback_ital.font_names = PackedStringArray(["Georgia", "Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"])
	fallback_ital.font_italic = true
	if fallback_ital.get_rids().is_empty():
		var fv_ital := FontVariation.new()
		var base_f: Font = ThemeDB.fallback_font
		if base_f is FontVariation and (base_f as FontVariation).base_font:
			fv_ital.base_font = (base_f as FontVariation).base_font
			fv_ital.fallbacks = (base_f as FontVariation).fallbacks
		else:
			fv_ital.base_font = base_f
		fv_ital.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.22, 1.0), Vector2.ZERO)
		_menu_font_italic = fv_ital
	else:
		_menu_font_italic = fallback_ital

	_fetch_menu_font(MENU_FONT_REGULAR_URL, false)
	_fetch_menu_font(MENU_FONT_ITALIC_URL, true)


func _fetch_menu_font(url: String, is_italic: bool) -> void:
	var http := HTTPRequest.new()
	http.timeout = 6.0
	add_child(http)
	http.request_completed.connect(func(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		if is_instance_valid(http):
			http.queue_free()
		if not is_inside_tree():
			return
		if result == HTTPRequest.RESULT_SUCCESS and response_code == 200 and body.size() > 1024:
			var ff := FontFile.new()
			ff.data = body
			if ff.get_face_count() > 0:
				if is_italic:
					_menu_font_italic = ff
				else:
					_menu_font_regular = ff
				_apply_menu_fonts()
	)
	var err := http.request(url)
	if err != OK:
		http.queue_free()


func _apply_menu_fonts() -> void:
	if _menu_subtitle and _menu_font_italic:
		_menu_subtitle.add_theme_font_override("font", _menu_font_italic)
	for btn in [_mouse_btn, _touchpad_btn]:
		if btn and btn.has_meta("label") and _menu_font_regular:
			var lbl := btn.get_meta("label") as Label
			if lbl:
				lbl.add_theme_font_override("font", _menu_font_regular)
	if _tutorial_link and _menu_font_regular:
		_tutorial_link.add_theme_font_override("font", _menu_font_regular)
	if _skip_link and _menu_font_regular:
		_skip_link.add_theme_font_override("font", _menu_font_regular)
	if _in_game_skip_link and _menu_font_regular:
		_in_game_skip_link.add_theme_font_override("font", _menu_font_regular)
	if _oil_label and _menu_font_regular:
		_oil_label.add_theme_font_override("font", _menu_font_regular)
	if _night_label and _menu_font_regular:
		_night_label.add_theme_font_override("font", _menu_font_regular)
	if _caption_label and _menu_font_regular:
		_caption_label.add_theme_font_override("font", _menu_font_regular)
	if _victory_quote_label and _menu_font_italic:
		_victory_quote_label.add_theme_font_override("font", _menu_font_italic)
	if _victory_prompt_label and _menu_font_regular:
		_victory_prompt_label.add_theme_font_override("font", _menu_font_regular)
	if _night_rule:
		_night_rule.queue_redraw()
	if _kraken_title_ctrl:
		_kraken_title_ctrl.queue_redraw()
	if _upgrade_ctrl:
		_upgrade_ctrl.queue_redraw()


func _layout_victory_end() -> void:
	if not _end_overlay or not _victory_logo_rect:
		return
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp else Vector2(1280.0, 720.0)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		if _end_overlay.size.x > 1.0 and _end_overlay.size.y > 1.0:
			vp_sz = _end_overlay.size
		else:
			vp_sz = Vector2(1280.0, 720.0)

	var tex_sz := _victory_logo_rect.texture.get_size() if _victory_logo_rect.texture else Vector2(2752.0, 1536.0)
	if tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		tex_sz = Vector2(2752.0, 1536.0)

	var scale_f := minf((vp_sz.x * 0.52) / tex_sz.x, (vp_sz.y * 0.40) / tex_sz.y)
	var art_w := tex_sz.x * scale_f
	var art_h := tex_sz.y * scale_f

	var quote_fs := clampi(int(roundf(vp_sz.y * 0.035)), 18, 28)
	var prompt_fs := clampi(int(roundf(vp_sz.y * 0.021)), 13, 17)
	var quote_w := minf(vp_sz.x - 48.0, maxf(art_w + 120.0, 520.0))
	var quote_h := float(quote_fs) * 1.55
	var prompt_h := float(prompt_fs) * 1.55
	var gap1 := maxf(0.0, vp_sz.y * 0.004)
	var gap2 := clampf(vp_sz.y * 0.018, 8.0, 18.0)
	var block_h := art_h + gap1 + quote_h
	var top_y := clampf(vp_sz.y * 0.020, 6.0, maxf(6.0, vp_sz.y - block_h - prompt_h - 40.0))

	_victory_logo_rect.position = Vector2((vp_sz.x - art_w) * 0.5, top_y)
	_victory_logo_rect.size = Vector2(art_w, art_h)

	if _victory_quote_label:
		_victory_quote_label.add_theme_font_size_override("font_size", quote_fs)
		_victory_quote_label.position = Vector2((vp_sz.x - quote_w) * 0.5, top_y + art_h + gap1)
		_victory_quote_label.size = Vector2(quote_w, quote_h)

	if _victory_prompt_label:
		_victory_prompt_label.add_theme_font_size_override("font_size", prompt_fs)
		var prompt_y := maxf(top_y + block_h + gap2, vp_sz.y - prompt_h - clampf(vp_sz.y * 0.04, 18.0, 36.0))
		_victory_prompt_label.position = Vector2((vp_sz.x - quote_w) * 0.5, prompt_y)
		_victory_prompt_label.size = Vector2(quote_w, prompt_h)

	if _victory_logo_scrim:
		_victory_logo_scrim.visible = false


func _layout_main_menu() -> void:
	if not _menu_overlay or not _menu_art:
		return
	var vp := get_viewport()
	var vp_sz := vp.get_visible_rect().size if vp else Vector2(1280.0, 720.0)
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		if _menu_overlay.size.x > 1.0 and _menu_overlay.size.y > 1.0:
			vp_sz = _menu_overlay.size
		else:
			vp_sz = Vector2(1280.0, 720.0)

	var tex_sz := _menu_art.texture.get_size() if _menu_art.texture else Vector2(2752.0, 1536.0)
	if tex_sz.x <= 0.0 or tex_sz.y <= 0.0:
		tex_sz = Vector2(2752.0, 1536.0)

	var scale_f := minf((vp_sz.x * 0.70) / tex_sz.x, (vp_sz.y * 0.55) / tex_sz.y)
	var art_w := tex_sz.x * scale_f
	var art_h := tex_sz.y * scale_f
	var top_margin := clampf(vp_sz.y * 0.04, 10.0, 48.0)

	_menu_art.position = Vector2((vp_sz.x - art_w) * 0.5, top_margin)
	_menu_art.size = Vector2(art_w, art_h)

	if _menu_ui_box:
		var gap := clampf(vp_sz.y * 0.015, 6.0, 16.0)
		var bottom_margin := clampf(vp_sz.y * 0.02, 8.0, 20.0)
		var ui_top := top_margin + art_h + gap
		var avail_h := maxf(120.0, vp_sz.y - ui_top - bottom_margin)
		var ui_box_h := minf(avail_h, 320.0)

		_menu_ui_box.anchor_left = 0.0
		_menu_ui_box.anchor_right = 1.0
		_menu_ui_box.anchor_top = 0.0
		_menu_ui_box.anchor_bottom = 0.0
		_menu_ui_box.offset_left = 24.0
		_menu_ui_box.offset_right = -24.0
		_menu_ui_box.offset_top = ui_top
		_menu_ui_box.offset_bottom = ui_top + ui_box_h

		var squeeze := clampf((avail_h - 120.0) / 90.0, 0.0, 1.0)
		_menu_ui_box.add_theme_constant_override("separation", int(roundf(lerpf(4.0, 10.0, squeeze))))
		if _menu_cta_spacer:
			_menu_cta_spacer.custom_minimum_size.y = lerpf(4.0, 18.0, squeeze)
		if _menu_skip_spacer:
			_menu_skip_spacer.custom_minimum_size.y = lerpf(2.0, 12.0, squeeze)

		var btn_w := clampf((vp_sz.x - 72.0) * 0.5, 200.0, 290.0)
		var btn_h := lerpf(50.0, 64.0, squeeze)
		for btn in [_mouse_btn, _touchpad_btn]:
			if btn:
				btn.custom_minimum_size = Vector2(btn_w, btn_h)

	if _menu_art_mat:
		_menu_art_mat.set_shader_parameter("viewport_size", vp_sz)


func _update_menu_atmosphere(delta: float) -> void:
	var t := _time_acc
	_menu_zoom_elapsed += delta

	# Unsteady oil-lamp flicker with an occasional quick double-flicker every ~9 seconds
	var slow := 0.5 + 0.5 * sin(t * 2.1 + 0.4 * sin(t * 0.73))
	var flutter := 0.5 + 0.5 * sin(t * 11.7 + sin(t * 4.3) * 1.4)
	var df_phase := fmod(t + 3.1, 9.2)
	var double_flicker := 0.0
	if df_phase < 0.15:
		double_flicker = sin(df_phase / 0.15 * PI)
	elif df_phase >= 0.22 and df_phase < 0.38:
		double_flicker = sin((df_phase - 0.22) / 0.16 * PI) * 0.85
	_menu_lamp_flicker = clampf(0.83 + 0.10 * slow + 0.08 * flutter - 0.25 * double_flicker, 0.54, 1.06)

	# Beam brightening and dimming (~4 second full pulse)
	var beam_pulse := 0.5 + 0.5 * sin(t * TAU / 4.0)

	if _menu_art_mat:
		var vp := get_viewport()
		var vp_sz := vp.get_visible_rect().size if vp else Vector2(1280.0, 720.0)
		if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
			vp_sz = Vector2(1280.0, 720.0)
		_menu_art_mat.set_shader_parameter("viewport_size", vp_sz)
		_menu_art_mat.set_shader_parameter("time_sec", t)
		_menu_art_mat.set_shader_parameter("zoom_t", _menu_zoom_elapsed)
		_menu_art_mat.set_shader_parameter("lamp_flicker", _menu_lamp_flicker)
		_menu_art_mat.set_shader_parameter("beam_pulse", beam_pulse)

	for btn in [_mouse_btn, _touchpad_btn]:
		if not btn:
			continue
		var target := 1.0 if (btn.is_hovered() or btn.button_pressed) else 0.0
		var cur := float(btn.get_meta("hover_t", 0.0))
		var next_t := move_toward(cur, target, delta * 7.5) if delta > 0.0 else target
		if absf(next_t - cur) > 0.001 or target > 0.01:
			btn.set_meta("hover_t", next_t)
			_refresh_mode_button_visuals(btn)


func _create_mode_button(label_text: String, is_touchpad: bool) -> Button:
	if not _plaque_glow_tex:
		var pgrad := Gradient.new()
		pgrad.set_color(0, Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.42))
		pgrad.set_color(1, Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.0))
		pgrad.add_point(0.55, Color(MENU_COL_AGED_BRASS.r, MENU_COL_AGED_BRASS.g, MENU_COL_AGED_BRASS.b, 0.14))
		_plaque_glow_tex = GradientTexture2D.new()
		_plaque_glow_tex.gradient = pgrad
		_plaque_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_plaque_glow_tex.fill_from = Vector2(0.5, 0.5)
		_plaque_glow_tex.fill_to = Vector2(0.5, 0.0)
		_plaque_glow_tex.width = 96
		_plaque_glow_tex.height = 48

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(290.0, 64.0)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_meta("hover_t", 0.0)

	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.84)
	normal_style.border_color = Color(MENU_COL_AGED_BRASS.r, MENU_COL_AGED_BRASS.g, MENU_COL_AGED_BRASS.b, 0.92)
	normal_style.set_border_width_all(2)
	normal_style.set_corner_radius_all(4)
	normal_style.shadow_color = Color(0.01, 0.02, 0.03, 0.65)
	normal_style.shadow_size = 5
	normal_style.shadow_offset = Vector2(0.0, 2.0)

	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.09, 0.105, 0.125, 0.90)
	hover_style.border_color = MENU_COL_LAMP_AMBER
	hover_style.set_border_width_all(2)
	hover_style.set_corner_radius_all(4)
	hover_style.shadow_color = Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.42)
	hover_style.shadow_size = 14
	hover_style.shadow_offset = Vector2.ZERO

	var pressed_style := StyleBoxFlat.new()
	pressed_style.bg_color = Color(0.14, 0.135, 0.105, 0.94)
	pressed_style.border_color = MENU_COL_LAMP_AMBER.lerp(MENU_COL_PARCHMENT, 0.35)
	pressed_style.set_border_width_all(2)
	pressed_style.set_corner_radius_all(4)
	pressed_style.shadow_color = Color(MENU_COL_LAMP_AMBER.r, MENU_COL_LAMP_AMBER.g, MENU_COL_LAMP_AMBER.b, 0.56)
	pressed_style.shadow_size = 16
	pressed_style.shadow_offset = Vector2.ZERO

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var plaque_fx := Control.new()
	plaque_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	plaque_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque_fx.draw.connect(_draw_brass_plaque_overlay.bind(plaque_fx, btn))
	btn.add_child(plaque_fx)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hbox)

	var icon := Control.new()
	icon.custom_minimum_size = Vector2(30.0, 26.0) if is_touchpad else Vector2(24.0, 32.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_meta("button", btn)
	icon.draw.connect(_draw_menu_mode_icon.bind(icon, is_touchpad))
	hbox.add_child(icon)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _menu_font_regular)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", MENU_COL_PARCHMENT.lerp(MENU_COL_AGED_BRASS, 0.25))
	lbl.add_theme_color_override("font_outline_color", Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.94))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(lbl)

	btn.set_meta("plaque_fx", plaque_fx)
	btn.set_meta("icon", icon)
	btn.set_meta("label", lbl)
	btn.mouse_entered.connect(_refresh_mode_button_visuals.bind(btn))
	btn.mouse_exited.connect(_refresh_mode_button_visuals.bind(btn))

	return btn


func _refresh_mode_button_visuals(btn: Button) -> void:
	if not btn:
		return
	var hover_t := float(btn.get_meta("hover_t", 0.0))
	if btn.has_meta("plaque_fx"):
		var plaque_fx := btn.get_meta("plaque_fx") as Control
		if plaque_fx:
			plaque_fx.queue_redraw()
	if btn.has_meta("icon"):
		var icon := btn.get_meta("icon") as Control
		if icon:
			icon.queue_redraw()
	if btn.has_meta("label"):
		var lbl := btn.get_meta("label") as Label
		if lbl:
			var rest_col := MENU_COL_PARCHMENT.lerp(MENU_COL_AGED_BRASS, 0.25)
			var lit_col := MENU_COL_LAMP_AMBER.lerp(MENU_COL_PARCHMENT, 0.22) * (0.94 + 0.08 * _menu_lamp_flicker)
			lbl.add_theme_color_override("font_color", rest_col.lerp(lit_col, hover_t))


func _draw_brass_plaque_overlay(ctrl: Control, btn: Button) -> void:
	var sz := ctrl.size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var hover_t := float(btn.get_meta("hover_t", 0.0))
	var flicker := _menu_lamp_flicker

	# Faint verdigris (#4F8C84) patina softly feathered inward from the edges
	var edge_fade := 1.0 - 0.35 * hover_t
	var verd_outer := Color(MENU_COL_VERDIGRIS.r, MENU_COL_VERDIGRIS.g, MENU_COL_VERDIGRIS.b, 0.14 * edge_fade)
	var verd_mid := Color(MENU_COL_VERDIGRIS.r, MENU_COL_VERDIGRIS.g, MENU_COL_VERDIGRIS.b, 0.06 * edge_fade)
	ctrl.draw_rect(Rect2(2.0, 2.0, sz.x - 4.0, sz.y - 4.0), verd_outer, false, 3.0)
	ctrl.draw_rect(Rect2(4.0, 4.0, sz.x - 8.0, sz.y - 8.0), verd_mid, false, 4.0)
	ctrl.draw_rect(Rect2(2.0, sz.y - 7.0, 48.0, 5.0), verd_mid, true)
	ctrl.draw_rect(Rect2(sz.x - 54.0, 2.0, 52.0, 5.0), verd_mid, true)

	# Subtle salt-crust micro-flecks near the sea-worn lower edge
	var salt := Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.11)
	ctrl.draw_rect(Rect2(18.0, sz.y - 5.0, 2.0, 1.5), salt, true)
	ctrl.draw_rect(Rect2(31.0, sz.y - 4.0, 1.5, 1.0), salt, true)
	ctrl.draw_rect(Rect2(sz.x - 28.0, 4.0, 2.0, 1.0), salt, true)
	ctrl.draw_rect(Rect2(sz.x - 42.0, sz.y - 4.5, 2.5, 1.0), salt, true)

	# Lit amber lamp glow inside plaque on hover
	if hover_t > 0.01 and _plaque_glow_tex:
		var glow_col := Color(1.0, 1.0, 1.0, hover_t * (0.78 + 0.18 * flicker))
		ctrl.draw_texture_rect(_plaque_glow_tex, Rect2(3.0, 3.0, sz.x - 6.0, sz.y - 6.0), false, glow_col)

	# Thin engraved inner brass border
	var inner_col := MENU_COL_AGED_BRASS.lerp(MENU_COL_LAMP_AMBER, hover_t)
	inner_col.a = 0.34 + 0.44 * hover_t
	ctrl.draw_rect(Rect2(5.5, 5.5, sz.x - 11.0, sz.y - 11.0), inner_col, false, 1.0)

	# 4 corner brass rivets
	var rivet_off := 8.5
	var rivets := [
		Vector2(rivet_off, rivet_off),
		Vector2(sz.x - rivet_off, rivet_off),
		Vector2(rivet_off, sz.y - rivet_off),
		Vector2(sz.x - rivet_off, sz.y - rivet_off),
	]
	var rivet_brass := MENU_COL_AGED_BRASS.lerp(MENU_COL_LAMP_AMBER, 0.25 + 0.65 * hover_t)
	var rivet_hi := MENU_COL_PARCHMENT.lerp(MENU_COL_LAMP_AMBER, 0.45)
	for rp in rivets:
		var p: Vector2 = rp
		ctrl.draw_circle(p, 4.0, Color(MENU_COL_VERDIGRIS.r, MENU_COL_VERDIGRIS.g, MENU_COL_VERDIGRIS.b, 0.22))
		ctrl.draw_circle(p, 3.0, MENU_COL_NIGHT_INK)
		ctrl.draw_circle(p, 2.2, rivet_brass)
		ctrl.draw_circle(p + Vector2(-0.6, -0.6), 0.75, rivet_hi)


func _draw_menu_mode_icon(ctrl: Control, is_touchpad: bool) -> void:
	var hover_t := 0.0
	if ctrl.has_meta("button"):
		var btn := ctrl.get_meta("button") as Button
		if btn:
			hover_t = float(btn.get_meta("hover_t", 0.0))

	var rest_ink := MENU_COL_PARCHMENT.lerp(MENU_COL_AGED_BRASS, 0.35)
	var lit_ink := MENU_COL_LAMP_AMBER.lerp(MENU_COL_PARCHMENT, 0.18)
	var line_col := rest_ink.lerp(lit_ink, hover_t)
	var engrave_shadow := Color(MENU_COL_NIGHT_INK.r, MENU_COL_NIGHT_INK.g, MENU_COL_NIGHT_INK.b, 0.85)
	var shadow_off := Vector2(0.8, 1.0)

	if not is_touchpad:
		var rect := Rect2(Vector2(3.0, 3.0), Vector2(18.0, 26.0))
		var body_poly := _draw_rounded_rect_poly(rect, 8.0, 6)
		var closed := PackedVector2Array(body_poly)
		closed.append(body_poly[0])
		var closed_sh := PackedVector2Array()
		for pt in closed:
			closed_sh.append(pt + shadow_off)

		var split_y := rect.position.y + 11.5
		var mid_x := rect.position.x + rect.size.x * 0.5
		var wheel_top := rect.position.y + 3.6
		var wheel_bot := rect.position.y + 8.0

		# Engraved dark shadow pass
		ctrl.draw_polyline(closed_sh, engrave_shadow, 1.6, true)
		ctrl.draw_line(Vector2(rect.position.x + 1.0, split_y) + shadow_off, Vector2(rect.position.x + rect.size.x - 1.0, split_y) + shadow_off, engrave_shadow, 1.4)
		ctrl.draw_line(Vector2(mid_x, rect.position.y + 1.0) + shadow_off, Vector2(mid_x, split_y) + shadow_off, engrave_shadow, 1.4)

		# Thin engraved brass/amber lines
		ctrl.draw_polyline(closed, line_col, 1.4, true)
		ctrl.draw_line(Vector2(rect.position.x + 1.0, split_y), Vector2(rect.position.x + rect.size.x - 1.0, split_y), line_col, 1.2)
		ctrl.draw_line(Vector2(mid_x, rect.position.y + 1.0), Vector2(mid_x, split_y), line_col, 1.2)
		ctrl.draw_line(Vector2(mid_x, wheel_top), Vector2(mid_x, wheel_bot), line_col, 2.0)

		# Delicate engraved hatch marks inside left mouse button
		var hatch_col := Color(line_col.r, line_col.g, line_col.b, 0.55 + 0.35 * hover_t)
		ctrl.draw_line(Vector2(rect.position.x + 3.2, rect.position.y + 9.2), Vector2(rect.position.x + 6.8, rect.position.y + 4.4), hatch_col, 1.0)
		ctrl.draw_line(Vector2(rect.position.x + 5.6, rect.position.y + 9.6), Vector2(rect.position.x + 7.8, rect.position.y + 6.8), hatch_col, 1.0)
	else:
		var rect := Rect2(Vector2(2.0, 3.0), Vector2(26.0, 20.0))
		var poly := _draw_rounded_rect_poly(rect, 3.0, 5)
		var closed := PackedVector2Array(poly)
		closed.append(poly[0])
		var closed_sh := PackedVector2Array()
		for pt in closed:
			closed_sh.append(pt + shadow_off)

		var split_y := rect.position.y + rect.size.y * 0.68
		var mid_x := rect.position.x + rect.size.x * 0.5
		var tap_center := Vector2(mid_x, rect.position.y + rect.size.y * 0.35)

		# Engraved dark shadow pass
		ctrl.draw_polyline(closed_sh, engrave_shadow, 1.6, true)
		ctrl.draw_line(Vector2(rect.position.x + 1.0, split_y) + shadow_off, Vector2(rect.position.x + rect.size.x - 1.0, split_y) + shadow_off, engrave_shadow, 1.4)
		ctrl.draw_line(Vector2(mid_x, split_y) + shadow_off, Vector2(mid_x, rect.position.y + rect.size.y - 1.0) + shadow_off, engrave_shadow, 1.4)

		# Thin engraved brass/amber lines
		ctrl.draw_polyline(closed, line_col, 1.4, true)
		ctrl.draw_line(Vector2(rect.position.x + 1.0, split_y), Vector2(rect.position.x + rect.size.x - 1.0, split_y), line_col, 1.2)
		ctrl.draw_line(Vector2(mid_x, split_y), Vector2(mid_x, rect.position.y + rect.size.y - 1.0), line_col, 1.2)
		ctrl.draw_arc(tap_center, 2.0, 0.0, TAU, 12, line_col, 1.2)
		ctrl.draw_arc(tap_center, 5.0, -PI * 0.85, -PI * 0.15, 10, Color(line_col.r, line_col.g, line_col.b, 0.65 + 0.30 * hover_t), 1.1)


func _on_mode_button_pressed(is_touchpad: bool) -> void:
	if not _menu_active:
		return
	input_mode_selected.emit(is_touchpad)
	if _has_completed_run:
		start_night_1_requested.emit()
	else:
		start_tutorial_requested.emit()


func _on_tutorial_link_gui_input(event: InputEvent) -> void:
	if not _menu_active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tutorial_link.accept_event()
		if _has_completed_run:
			start_tutorial_requested.emit()
		else:
			start_night_1_requested.emit()


func _on_tutorial_link_mouse_entered() -> void:
	if _tutorial_link:
		var lit := MENU_COL_PARCHMENT.lerp(MENU_COL_LAMP_AMBER, 0.18)
		_tutorial_link.add_theme_color_override("font_color", Color(lit.r, lit.g, lit.b, 1.0))


func _on_tutorial_link_mouse_exited() -> void:
	if _tutorial_link:
		_tutorial_link.add_theme_color_override("font_color", Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70))


func _on_skip_link_gui_input(event: InputEvent) -> void:
	if not _menu_active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_skip_link.accept_event()
		skip_to_kraken_requested.emit()


func _on_skip_link_mouse_entered() -> void:
	if _skip_link:
		var lit := MENU_COL_PARCHMENT.lerp(MENU_COL_LAMP_AMBER, 0.18)
		_skip_link.add_theme_color_override("font_color", Color(lit.r, lit.g, lit.b, 1.0))


func _on_skip_link_mouse_exited() -> void:
	if _skip_link:
		_skip_link.add_theme_color_override("font_color", Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70))


func _on_in_game_skip_link_gui_input(event: InputEvent) -> void:
	if not _in_game_skip_link or not _in_game_skip_link.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_in_game_skip_link.accept_event()
		skip_tutorial_in_game_requested.emit()


func _on_in_game_skip_link_mouse_entered() -> void:
	if _in_game_skip_link:
		var lit := MENU_COL_PARCHMENT.lerp(MENU_COL_LAMP_AMBER, 0.18)
		_in_game_skip_link.add_theme_color_override("font_color", Color(lit.r, lit.g, lit.b, 1.0))


func _on_in_game_skip_link_mouse_exited() -> void:
	if _in_game_skip_link:
		_in_game_skip_link.add_theme_color_override("font_color", Color(MENU_COL_PARCHMENT.r, MENU_COL_PARCHMENT.g, MENU_COL_PARCHMENT.b, 0.70))


func _draw_pane_marker(ctrl: Control) -> void:
	var idx: int = int(ctrl.get_meta("index", 0))
	var intact: bool = bool(ctrl.get_meta("intact", true))
	var smoke_rem: float = _pane_smoke_timers[idx] if idx < _pane_smoke_timers.size() else 0.0

	var cx := ctrl.size.x * 0.5
	var phase := float(idx) * 1.93
	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var verdigris := MENU_COL_VERDIGRIS

	# Gentle warm flicker per lantern
	var f1 := sin(_time_acc * 4.5 + phase)
	var f2 := sin(_time_acc * 10.7 + phase * 1.6)
	var f3 := sin(_time_acc * 2.2 + phase * 0.7)
	var flicker := clampf(0.90 + 0.05 * f1 + 0.03 * f2 + 0.03 * f3, 0.76, 1.04)
	var flame_sway := (0.65 * sin(_time_acc * 6.0 + phase) + 0.30 * sin(_time_acc * 13.1 + phase)) * 0.65

	# Soft ambient glow behind lit lantern
	if intact:
		var glow_center := Vector2(cx, 15.0)
		ctrl.draw_circle(glow_center, 15.0, Color(amber.r, amber.g, amber.b, 0.07 * flicker))
		ctrl.draw_circle(glow_center, 10.5, Color(amber.r, amber.g, amber.b, 0.14 * flicker))
		ctrl.draw_circle(glow_center, 7.2, Color(amber.r, amber.g, amber.b, 0.24 * flicker))

	var frame_brass := brass.lerp(amber, 0.24 * flicker) if intact else brass.lerp(ink, 0.46).lerp(verdigris, 0.16)
	var frame_hi := parchment.lerp(amber, 0.42) if intact else brass.lerp(ink, 0.22)
	var outline_col := Color(ink.r, ink.g, ink.b, 0.94)

	# Bail / handle ring at top
	var bail_col := frame_brass if intact else frame_brass.lerp(ink, 0.15)
	ctrl.draw_arc(Vector2(cx, 5.2), 3.2, PI, TAU, 10, outline_col, 2.8, true)
	ctrl.draw_arc(Vector2(cx, 5.2), 3.2, PI, TAU, 10, bail_col, 1.3, true)

	# Finial tip
	ctrl.draw_circle(Vector2(cx, 2.2), 1.9, outline_col)
	ctrl.draw_circle(Vector2(cx, 2.2), 1.1, frame_hi)

	# Glass globe polygon (tapered barrel)
	var globe_poly := PackedVector2Array([
		Vector2(cx - 5.2, 8.6),
		Vector2(cx + 5.2, 8.6),
		Vector2(cx + 6.4, 14.8),
		Vector2(cx + 5.0, 21.4),
		Vector2(cx - 5.0, 21.4),
		Vector2(cx - 6.4, 14.8),
	])
	var globe_closed := PackedVector2Array(globe_poly)
	globe_closed.append(globe_poly[0])
	ctrl.draw_polyline(globe_closed, outline_col, 2.6, true)

	if intact:
		# Warm glowing oil-lamp glass cavity
		var glass_warm := amber.lerp(Color(0.55, 0.24, 0.04), 0.34)
		glass_warm.a = 0.92
		ctrl.draw_colored_polygon(globe_poly, glass_warm)
		ctrl.draw_circle(Vector2(cx, 15.3), 4.6, Color(amber.r, amber.g, amber.b, 0.65 * flicker))
		ctrl.draw_circle(Vector2(cx, 15.6), 2.8, Color(parchment.r, parchment.g, parchment.b, 0.48 * flicker))

		# Dancing teardrop flame inside
		var tip_x := cx + flame_sway
		var tip_y := 11.4 - 0.7 * (flicker - 0.9)
		var flame_outer := PackedVector2Array([
			Vector2(tip_x, tip_y),
			Vector2(cx + 2.2, 15.6),
			Vector2(cx + 1.4, 18.6),
			Vector2(cx, 19.2),
			Vector2(cx - 1.4, 18.6),
			Vector2(cx - 2.2, 15.6),
		])
		ctrl.draw_colored_polygon(flame_outer, Color(amber.r, amber.g, amber.b, 0.96))

		var flame_inner := PackedVector2Array([
			Vector2(cx + flame_sway * 0.55, tip_y + 2.0),
			Vector2(cx + 1.15, 16.0),
			Vector2(cx, 18.2),
			Vector2(cx - 1.15, 16.0),
		])
		ctrl.draw_colored_polygon(flame_inner, Color(parchment.r, parchment.g, parchment.b, 0.95))

		# Burner collar / wick base
		ctrl.draw_rect(Rect2(cx - 2.2, 19.2, 4.4, 2.2), frame_brass, true)
		# Specular glass sheen on left curve
		ctrl.draw_line(Vector2(cx - 4.4, 10.6), Vector2(cx - 4.8, 15.0), Color(parchment.r, parchment.g, parchment.b, 0.44), 1.1)
	else:
		# Dark empty snuffed glass cavity
		var empty_glass := Color(ink.r, ink.g, ink.b, 0.90)
		ctrl.draw_colored_polygon(globe_poly, empty_glass)
		# Faint cold verdigris glass edge tint
		var cold_edge := verdigris.lerp(ink, 0.66)
		ctrl.draw_line(Vector2(cx - 4.3, 10.5), Vector2(cx - 4.9, 15.0), Color(cold_edge.r, cold_edge.g, cold_edge.b, 0.42), 1.1)
		ctrl.draw_line(Vector2(cx - 4.9, 15.0), Vector2(cx - 3.9, 19.6), Color(cold_edge.r, cold_edge.g, cold_edge.b, 0.25), 1.0)
		# Charred wick stub + brief dying ember right after snuff
		ctrl.draw_rect(Rect2(cx - 2.0, 19.3, 4.0, 2.1), frame_brass.lerp(ink, 0.25), true)
		ctrl.draw_line(Vector2(cx, 19.3), Vector2(cx + 0.3, 17.5), Color(0.14, 0.16, 0.19, 0.95), 1.3)
		if smoke_rem > LANTERN_SMOKE_DURATION - 0.32:
			var ember_t := clampf((smoke_rem - (LANTERN_SMOKE_DURATION - 0.32)) / 0.32, 0.0, 1.0)
			ctrl.draw_circle(Vector2(cx + 0.3, 17.3), 1.4, Color(0.95, 0.38, 0.12, ember_t * 0.90))

	# Vertical brass guard struts
	var strut_col := Color(frame_brass.r, frame_brass.g, frame_brass.b, 0.92 if intact else 0.78)
	ctrl.draw_polyline(PackedVector2Array([Vector2(cx - 5.2, 8.6), Vector2(cx - 6.4, 14.8), Vector2(cx - 5.0, 21.4)]), strut_col, 1.2, true)
	ctrl.draw_polyline(PackedVector2Array([Vector2(cx + 5.2, 8.6), Vector2(cx + 6.4, 14.8), Vector2(cx + 5.0, 21.4)]), strut_col, 1.2, true)

	# Chimney cap / ventilator hood
	var cap_poly := PackedVector2Array([
		Vector2(cx - 3.2, 4.6),
		Vector2(cx + 3.2, 4.6),
		Vector2(cx + 6.4, 7.6),
		Vector2(cx + 6.8, 8.9),
		Vector2(cx - 6.8, 8.9),
		Vector2(cx - 6.4, 7.6),
	])
	var cap_closed := PackedVector2Array(cap_poly)
	cap_closed.append(cap_poly[0])
	ctrl.draw_polyline(cap_closed, outline_col, 2.2, true)
	ctrl.draw_colored_polygon(cap_poly, frame_brass)
	ctrl.draw_line(Vector2(cx - 5.8, 7.7), Vector2(cx + 5.8, 7.7), Color(frame_hi.r, frame_hi.g, frame_hi.b, 0.55 if intact else 0.22), 1.0)

	# Brass oil fount base
	var base_poly := PackedVector2Array([
		Vector2(cx - 6.4, 21.3),
		Vector2(cx + 6.4, 21.3),
		Vector2(cx + 7.4, 23.4),
		Vector2(cx + 6.6, 25.8),
		Vector2(cx - 6.6, 25.8),
		Vector2(cx - 7.4, 23.4),
	])
	var base_closed := PackedVector2Array(base_poly)
	base_closed.append(base_poly[0])
	ctrl.draw_polyline(base_closed, outline_col, 2.2, true)
	ctrl.draw_colored_polygon(base_poly, frame_brass)
	ctrl.draw_line(Vector2(cx - 5.6, 22.3), Vector2(cx + 5.6, 22.3), Color(frame_hi.r, frame_hi.g, frame_hi.b, 0.50 if intact else 0.20), 1.0)
	ctrl.draw_line(Vector2(cx - 6.0, 24.8), Vector2(cx + 6.0, 24.8), Color(ink.r, ink.g, ink.b, 0.50), 1.0)

	# Animated curl of smoke when recently snuffed out
	if not intact and smoke_rem > 0.0:
		var u := 1.0 - clampf(smoke_rem / LANTERN_SMOKE_DURATION, 0.0, 1.0)
		var smoke_col_base := parchment.lerp(verdigris, 0.22)
		var pts := PackedVector2Array()
		var puff_count := 12
		for k in puff_count:
			var life := clampf((u - float(k) * 0.032) / 0.68, 0.0, 1.0)
			if life <= 0.0 or life >= 1.0:
				continue
			var rise := 1.0 - pow(1.0 - life, 1.75)
			var sy := 3.5 - rise * 28.0
			var curl := sin(rise * 8.2 + phase + _time_acc * 1.6) * (2.0 + 3.8 * rise)
			var sx := cx + curl + rise * 2.4
			var sr := lerpf(1.6, 4.6, rise)
			var sa := sin(life * PI) * 0.64 * (1.0 - rise * 0.25)
			ctrl.draw_circle(Vector2(sx, sy), sr, Color(smoke_col_base.r, smoke_col_base.g, smoke_col_base.b, sa))
			pts.append(Vector2(sx, sy))
		if pts.size() >= 2:
			var ribbon_a := sin(clampf(u, 0.0, 1.0) * PI) * 0.56
			ctrl.draw_polyline(pts, Color(parchment.r, parchment.g, parchment.b, ribbon_a), 2.0, true)


func _draw_upgrades() -> void:
	if not _upgrade_ctrl:
		return
	var font: Font = _menu_font_regular if _menu_font_regular else ThemeDB.fallback_font
	var items := [
		["R", "ANGE", _upgrade_levels[0], _upgrade_flash[0]],
		["W", "IDTH", _upgrade_levels[1], _upgrade_flash[1]],
		["P", "OWER", _upgrade_levels[2], _upgrade_flash[2]],
	]

	var big_sz := 15
	var small_sz := 12
	var baseline_y := 14.5
	var x := 0.0

	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var verdigris := MENU_COL_VERDIGRIS
	var outline_col := Color(ink.r, ink.g, ink.b, 0.92)

	for idx in items.size():
		var item: Array = items[idx]
		var first_ch: String = String(item[0])
		var rest_ch: String = String(item[1])
		var lv: int = int(item[2])
		var flash: float = float(item[3])

		var base_brass := brass.lerp(parchment, 0.24)
		var lit_brass := base_brass.lerp(amber, clampf(float(lv) * 0.14 + flash * 0.45, 0.0, 0.85))
		var engrave_shadow := Color(ink.r, ink.g, ink.b, 0.80)

		var w1 := font.get_string_size(first_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big_sz).x

		# Engraved dark outline + subtle recessed shadow + aged brass small capitals
		font.draw_string_outline(_upgrade_ctrl.get_canvas_item(), Vector2(x, baseline_y), first_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big_sz, 3, outline_col)
		font.draw_string(_upgrade_ctrl.get_canvas_item(), Vector2(x + 0.6, baseline_y + 0.9), first_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big_sz, engrave_shadow)
		font.draw_string(_upgrade_ctrl.get_canvas_item(), Vector2(x, baseline_y), first_ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big_sz, lit_brass)

		var rx := x + w1 + 0.8
		for ci in rest_ch.length():
			var ch := rest_ch.substr(ci, 1)
			var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, small_sz).x
			font.draw_string_outline(_upgrade_ctrl.get_canvas_item(), Vector2(rx, baseline_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, small_sz, 3, outline_col)
			font.draw_string(_upgrade_ctrl.get_canvas_item(), Vector2(rx + 0.5, baseline_y + 0.8), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, small_sz, engrave_shadow)
			font.draw_string(_upgrade_ctrl.get_canvas_item(), Vector2(rx, baseline_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, small_sz, lit_brass)
			rx += cw + 0.5

		# 4 small brass/amber level notches beside each label
		var nx := rx + 4.5
		var notch_w := 4.0
		var notch_h := 9.0
		var notch_y := 4.0
		var notch_step := 6.2
		for slot in 4:
			var nr := Rect2(nx + float(slot) * notch_step, notch_y, notch_w, notch_h)
			if slot < lv:
				var glow_a := 0.20 + (0.34 * flash if slot == lv - 1 else 0.0)
				_upgrade_ctrl.draw_circle(nr.get_center(), 5.5, Color(amber.r, amber.g, amber.b, glow_a))
				_upgrade_ctrl.draw_rect(nr.grow(1.0), outline_col, true)
				var fill_c := amber.lerp(parchment, 0.35 * flash if slot == lv - 1 else 0.08)
				_upgrade_ctrl.draw_rect(nr, fill_c, true)
				_upgrade_ctrl.draw_rect(Rect2(nr.position.x, nr.position.y, nr.size.x, 2.0), parchment.lerp(amber, 0.4), true)
				_upgrade_ctrl.draw_rect(Rect2(nr.position.x, nr.end.y - 2.0, nr.size.x, 2.0), brass, true)
			else:
				_upgrade_ctrl.draw_rect(nr, Color(ink.r, ink.g, ink.b, 0.85), true)
				_upgrade_ctrl.draw_rect(nr, Color(brass.r, brass.g, brass.b, 0.38), false, 1.0)
				_upgrade_ctrl.draw_line(Vector2(nr.position.x + 1.0, nr.position.y + 1.0), Vector2(nr.end.x - 1.0, nr.position.y + 1.0), Color(verdigris.r, verdigris.g, verdigris.b, 0.18), 1.0)

		x = nx + 4.0 * notch_step + 11.0


func _draw_oil_gauge() -> void:
	if not _oil_gauge:
		return
	var sz := _oil_gauge.size
	var w := sz.x
	var h := sz.y
	if w < 30.0 or h < 12.0:
		return

	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var verdigris := MENU_COL_VERDIGRIS

	var lf := _compute_oil_low_and_flicker()
	var low_t := lf.x
	var flicker := lf.y

	var glass := Rect2(10.0, 4.0, w - 20.0, h - 8.0)

	# Outer shadow behind tube
	_oil_gauge.draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(ink.r, ink.g, ink.b, 0.60), true)

	# Dark recessed glass tube cavity
	_oil_gauge.draw_rect(glass, Color(ink.r, ink.g, ink.b, 0.94), true)
	_oil_gauge.draw_rect(Rect2(glass.position.x, glass.position.y + 3.0, glass.size.x, glass.size.y - 6.0), Color(0.08, 0.13, 0.18, 0.45), true)

	# Glowing oil liquid with gently sloshing surface
	if _oil_frac > 0.004:
		var fill_w := clampf(_oil_frac, 0.0, 1.0) * glass.size.x
		var x0 := glass.position.x
		var x1_base := x0 + fill_w
		var y_bot := glass.end.y
		var slosh_tilt := sin(_oil_slosh_phase * 1.15) * (1.0 + 2.0 * _oil_slosh_amp)

		var x_top_end := glass.end.x
		var x_bot_end := glass.end.x
		if _oil_frac < 0.995:
			x_top_end = clampf(x1_base + slosh_tilt * 0.8, x0 + 1.5, glass.end.x)
			x_bot_end = clampf(x1_base - slosh_tilt * 0.8, x0 + 1.5, glass.end.x)

		var wave_amp := 0.45 + 0.85 * _oil_slosh_amp
		var surf_base_y := glass.position.y + 1.7
		var steps := maxi(4, int(ceilf(maxf(fill_w, 8.0) / 7.0)))

		var surf_pts := PackedVector2Array()
		for s in steps + 1:
			var t := float(s) / float(steps)
			var sx := lerpf(x0, x_top_end, t)
			var sy := surf_base_y + sin((sx - x0) * 0.13 - _oil_slosh_phase) * wave_amp
			sy = clampf(sy, glass.position.y + 0.5, y_bot - 2.0)
			surf_pts.append(Vector2(sx, sy))

		var liq_poly := PackedVector2Array(surf_pts)
		if _oil_frac < 0.995:
			var mid_x := lerpf(x_top_end, x_bot_end, 0.5) + sin(_oil_slosh_phase * 2.1) * 0.5
			var mid_y := lerpf(surf_pts[surf_pts.size() - 1].y, y_bot, 0.5)
			liq_poly.append(Vector2(clampf(mid_x, x0 + 1.0, glass.end.x), mid_y))
		liq_poly.append(Vector2(x_bot_end, y_bot))
		liq_poly.append(Vector2(x0, y_bot))

		# Palette: glowing lamp amber normally, flickering deeper orange when low
		var norm_body := amber
		var norm_deep := Color(0.68, 0.39, 0.07)
		var norm_hi := amber.lerp(parchment, 0.52)

		var low_body := Color("D94F14")
		var low_deep := Color("7D2207")
		var low_hi := Color("F58A2C")

		var oil_body := norm_body.lerp(low_body, low_t) * flicker
		oil_body.a = 0.94
		var oil_deep := norm_deep.lerp(low_deep, low_t) * (0.85 + 0.15 * flicker)
		oil_deep.a = 0.96
		var oil_hi := norm_hi.lerp(low_hi, low_t) * clampf(flicker * 1.06, 0.45, 1.12)
		oil_hi.a = 0.90

		# Soft glowing aura inside/around filled portion
		var glow_col := amber.lerp(low_body, low_t)
		_oil_gauge.draw_rect(Rect2(x0, glass.position.y - 1.0, maxf(2.0, x_top_end - x0), glass.size.y + 2.0), Color(glow_col.r, glow_col.g, glow_col.b, 0.18 * flicker), true)

		# Main glowing oil body
		_oil_gauge.draw_colored_polygon(liq_poly, oil_body)

		# Richer darker honey/ember bottom layer
		var bot_poly := PackedVector2Array()
		for p in surf_pts:
			bot_poly.append(Vector2(p.x, lerpf(p.y, y_bot, 0.56)))
		bot_poly.append(Vector2(x_bot_end, y_bot))
		bot_poly.append(Vector2(x0, y_bot))
		_oil_gauge.draw_colored_polygon(bot_poly, oil_deep)

		# Bright upper oil shimmer band right under the sloshing surface
		var hi_poly := PackedVector2Array(surf_pts)
		for idx_b in range(surf_pts.size() - 1, -1, -1):
			var sp := surf_pts[idx_b]
			hi_poly.append(Vector2(sp.x, minf(y_bot - 0.5, sp.y + 2.3)))
		_oil_gauge.draw_colored_polygon(hi_poly, Color(oil_hi.r, oil_hi.g, oil_hi.b, 0.55))

		# Bright sloshing meniscus rim
		_oil_gauge.draw_polyline(surf_pts, oil_hi, 1.2, true)
		if _oil_frac < 0.995:
			var meniscus_pts := PackedVector2Array([
				surf_pts[surf_pts.size() - 1],
				Vector2(clampf(lerpf(x_top_end, x_bot_end, 0.5) + sin(_oil_slosh_phase * 2.1) * 0.5, x0 + 1.0, glass.end.x), lerpf(surf_pts[surf_pts.size() - 1].y, y_bot, 0.5)),
				Vector2(x_bot_end, y_bot),
			])
			_oil_gauge.draw_polyline(meniscus_pts, Color(oil_hi.r, oil_hi.g, oil_hi.b, 0.85), 1.4, true)

	# Faint etched glass graduation marks (25%, 50%, 75%)
	for q in [0.25, 0.5, 0.75]:
		var tx := glass.position.x + glass.size.x * float(q)
		_oil_gauge.draw_line(Vector2(tx, glass.end.y - 3.5), Vector2(tx, glass.end.y), Color(ink.r, ink.g, ink.b, 0.65), 1.2)
		_oil_gauge.draw_line(Vector2(tx + 0.8, glass.end.y - 3.0), Vector2(tx + 0.8, glass.end.y), Color(parchment.r, parchment.g, parchment.b, 0.18), 0.9)

	# Cylindrical glass reflection streak across top of tube
	_oil_gauge.draw_line(Vector2(glass.position.x + 2.0, glass.position.y + 1.8), Vector2(glass.end.x - 2.0, glass.position.y + 1.8), Color(parchment.r, parchment.g, parchment.b, 0.24), 1.1)
	_oil_gauge.draw_line(Vector2(glass.position.x + 4.0, glass.end.y - 1.1), Vector2(glass.end.x - 4.0, glass.end.y - 1.1), Color(verdigris.r, verdigris.g, verdigris.b, 0.16), 0.9)

	# Brass frame rails (top & bottom) with subtle verdigris patina near collars
	var rail_brass := brass.lerp(Color("D95414"), low_t * 0.22 * (1.0 - 0.35 * (1.0 - flicker)))
	var rail_hi := parchment.lerp(amber, 0.45)
	_oil_gauge.draw_rect(Rect2(8.0, 1.5, w - 16.0, 2.5), rail_brass, true)
	_oil_gauge.draw_line(Vector2(9.0, 2.0), Vector2(w - 9.0, 2.0), Color(rail_hi.r, rail_hi.g, rail_hi.b, 0.45), 0.9)
	_oil_gauge.draw_rect(Rect2(8.0, h - 4.0, w - 16.0, 2.5), rail_brass.lerp(ink, 0.22), true)

	# Verdigris accents tucked along the inside brass collars
	var verd_acc := Color(verdigris.r, verdigris.g, verdigris.b, 0.26)
	_oil_gauge.draw_rect(Rect2(glass.position.x, glass.position.y, 4.0, glass.size.y), verd_acc, true)
	_oil_gauge.draw_rect(Rect2(glass.end.x - 4.0, glass.position.y, 4.0, glass.size.y), verd_acc, true)
	_oil_gauge.draw_line(Vector2(glass.position.x, glass.position.y + 0.5), Vector2(glass.position.x + 22.0, glass.position.y + 0.5), Color(verdigris.r, verdigris.g, verdigris.b, 0.22), 1.0)
	_oil_gauge.draw_line(Vector2(glass.end.x - 22.0, glass.end.y - 0.5), Vector2(glass.end.x, glass.end.y - 0.5), Color(verdigris.r, verdigris.g, verdigris.b, 0.22), 1.0)

	# Left & Right brass end-caps with tiny rivets & verdigris rings
	for cap_x_v in [0.0, w - 10.0]:
		var cap_x: float = float(cap_x_v)
		var cap_r := Rect2(cap_x, 0.5, 10.0, h - 1.0)
		_oil_gauge.draw_rect(cap_r, ink, false, 2.2)
		_oil_gauge.draw_rect(cap_r, rail_brass, true)
		_oil_gauge.draw_rect(Rect2(cap_x + 1.5, 2.0, 7.0, 4.0), Color(rail_hi.r, rail_hi.g, rail_hi.b, 0.35), true)
		_oil_gauge.draw_rect(Rect2(cap_x + 1.5, h - 5.5, 7.0, 4.0), Color(ink.r, ink.g, ink.b, 0.32), true)
		# Inner collar lip
		var lip_x: float = (cap_x + 9.0) if cap_x < 1.0 else (cap_x + 1.0)
		_oil_gauge.draw_line(Vector2(lip_x, 1.5), Vector2(lip_x, h - 1.5), ink, 1.2)

		# Two tiny rivets per end-cap with verdigris patina halo
		for ry in [4.5, h - 4.5]:
			var rp := Vector2(cap_x + 5.0, ry)
			_oil_gauge.draw_circle(rp, 2.5, Color(verdigris.r, verdigris.g, verdigris.b, 0.28))
			_oil_gauge.draw_circle(rp, 1.8, ink)
			_oil_gauge.draw_circle(rp, 1.25, brass.lerp(amber, 0.35))
			_oil_gauge.draw_circle(rp + Vector2(-0.35, -0.35), 0.45, parchment)

	# Outer dark ink frame border
	_oil_gauge.draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(ink.r, ink.g, ink.b, 0.85), false, 1.2)


func _get_arrow_polygon(dir: int, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var base: PackedVector2Array
	if dir < 0:
		base = PackedVector2Array([
			Vector2(12.0, 3.0),
			Vector2(21.0, 14.0),
			Vector2(15.0, 14.0),
			Vector2(15.0, 28.0),
			Vector2(9.0, 28.0),
			Vector2(9.0, 14.0),
			Vector2(3.0, 14.0),
		])
	else:
		base = PackedVector2Array([
			Vector2(12.0, 29.0),
			Vector2(21.0, 18.0),
			Vector2(15.0, 18.0),
			Vector2(15.0, 4.0),
			Vector2(9.0, 4.0),
			Vector2(9.0, 18.0),
			Vector2(3.0, 18.0),
		])
	if offset != Vector2.ZERO:
		for i in base.size():
			base[i] += offset
	return base


func _draw_night_wash() -> void:
	if not _night_wash_ctrl or not _night_label or _night_banner_text.is_empty():
		return
	var sz := _night_wash_ctrl.size
	if sz.x < 8.0 or sz.y < 8.0:
		return
	var font: Font = _menu_font_regular if _menu_font_regular else ThemeDB.fallback_font
	var fsize := 34 if _night_banner_text == "THE KRAKEN" else 22
	var str_w := font.get_string_size(_night_banner_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var bleed := 1.0 - clampf(_night_banner_alpha, 0.0, 1.0)
	var cx := sz.x * 0.5
	var cy := sz.y * 0.52
	var half_w := clampf(str_w * 0.5 + 34.0 + bleed * 16.0, 90.0, 350.0)
	var half_h := (18.0 if _night_banner_text == "THE KRAKEN" else 14.0) + bleed * 6.0

	var ink := MENU_COL_NIGHT_INK
	var amber := MENU_COL_LAMP_AMBER
	# Layered soft ink-bleed wash behind the logbook title (smooth gradient without visible step edges)
	for layer_i in 8:
		var t := float(layer_i) / 7.0
		var lw := half_w * lerpf(1.36, 0.56, t)
		var lh := half_h * lerpf(1.42, 0.64, t)
		var la := lerpf(0.03, 0.12, t * t) * (1.0 - bleed * 0.40)
		var r := Rect2(cx - lw, cy - lh, lw * 2.0, lh * 2.0)
		var poly := _draw_rounded_rect_poly(r, lh, 6)
		_night_wash_ctrl.draw_colored_polygon(poly, Color(ink.r, ink.g, ink.b, la))
	# Faint warm lamp glow right behind the brass capitals
	var lamp_r := Rect2(cx - half_w * 0.68, cy - half_h * 0.72, half_w * 1.36, half_h * 1.44)
	_night_wash_ctrl.draw_colored_polygon(_draw_rounded_rect_poly(lamp_r, half_h * 0.72, 5), Color(amber.r, amber.g, amber.b, 0.06))


func _draw_night_rule() -> void:
	if not _night_rule or _night_banner_text.is_empty():
		return
	var sz := _night_rule.size
	if sz.x < 16.0 or sz.y < 4.0:
		return
	var font: Font = _menu_font_regular if _menu_font_regular else ThemeDB.fallback_font
	var fsize := 34 if _night_banner_text == "THE KRAKEN" else 22
	var str_w := font.get_string_size(_night_banner_text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var rule_w := clampf(str_w + 56.0, 150.0, minf(sz.x - 16.0, 348.0))
	var reveal_t := smoothstep(0.0, 0.55, _night_timer)
	var bleed := 1.0 - clampf(_night_banner_alpha, 0.0, 1.0)
	var half_w := rule_w * 0.5 * lerpf(0.25, 1.0, reveal_t)

	var cx := sz.x * 0.5
	var y := sz.y * 0.45
	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var rule_col := brass.lerp(amber, 0.42)

	# Soft ink-bleed shadow under the rule
	var segs := 16
	for s in segs:
		var t0 := float(s) / float(segs)
		var t1 := float(s + 1) / float(segs)
		var tm := (t0 + t1) * 0.5
		var edge_fade := sin(tm * PI)
		var x_a := lerpf(cx - half_w, cx + half_w, t0)
		var x_b := lerpf(cx - half_w, cx + half_w, t1)
		_night_rule.draw_line(Vector2(x_a, y + 1.1), Vector2(x_b, y + 1.1), Color(ink.r, ink.g, ink.b, 0.72 * edge_fade), 2.4 + bleed * 1.4)
		_night_rule.draw_line(Vector2(x_a, y), Vector2(x_b, y), Color(rule_col.r, rule_col.g, rule_col.b, 0.92 * edge_fade), 1.25)

	# Central engraved brass diamond pip & subtle end-nib dots
	var pip_a := 0.90 * reveal_t
	var d := 2.4
	var diamond := PackedVector2Array([
		Vector2(cx, y - d),
		Vector2(cx + d * 1.25, y),
		Vector2(cx, y + d),
		Vector2(cx - d * 1.25, y),
	])
	_night_rule.draw_colored_polygon(diamond, Color(ink.r, ink.g, ink.b, 0.85 * reveal_t))
	var d_in := 1.5
	var diamond_in := PackedVector2Array([
		Vector2(cx, y - d_in),
		Vector2(cx + d_in * 1.25, y),
		Vector2(cx, y + d_in),
		Vector2(cx - d_in * 1.25, y),
	])
	_night_rule.draw_colored_polygon(diamond_in, Color(amber.r, amber.g, amber.b, pip_a))

	if reveal_t > 0.35:
		var dot_a := clampf((reveal_t - 0.35) / 0.65, 0.0, 1.0) * 0.68
		for sx_v in [-1.0, 1.0]:
			var sx: float = float(sx_v)
			var dp := Vector2(cx + sx * (half_w + 5.0), y)
			_night_rule.draw_circle(dp, 1.9, Color(ink.r, ink.g, ink.b, dot_a))
			_night_rule.draw_circle(dp, 1.0, Color(brass.r, brass.g, brass.b, dot_a))


func _draw_kraken_title() -> void:
	if not _kraken_title_ctrl:
		return
	var sz := _kraken_title_ctrl.size
	if sz.x < 40.0 or sz.y < 10.0:
		return
	var font: Font = _menu_font_regular if _menu_font_regular else ThemeDB.fallback_font
	var title_txt := "THE KRAKEN"
	var fsize := 15
	var str_sz := font.get_string_size(title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var cx := sz.x * 0.5
	var tx := cx - str_sz.x * 0.5
	var baseline_y := 14.0

	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var outline_col := Color(ink.r, ink.g, ink.b, 0.94)
	var engrave_shadow := Color(ink.r, ink.g, ink.b, 0.84)
	var text_col := brass.lerp(parchment, 0.28)

	# Subtle engraved brass nameplate lines & rivets flanking "THE KRAKEN"
	var line_y := 9.5
	var inner_gap := str_sz.x * 0.5 + 12.0
	var outer_span := minf(sz.x * 0.5 - 16.0, inner_gap + 68.0)
	for side_v in [-1.0, 1.0]:
		var side_s: float = float(side_v)
		var x_near: float = cx + side_s * inner_gap
		var x_far: float = cx + side_s * outer_span
		_kraken_title_ctrl.draw_line(Vector2(x_near, line_y + 0.9), Vector2(x_far, line_y + 0.9), engrave_shadow, 1.8)
		_kraken_title_ctrl.draw_line(Vector2(x_near, line_y), Vector2(x_far, line_y), Color(brass.r, brass.g, brass.b, 0.72), 1.1)
		_kraken_title_ctrl.draw_circle(Vector2(x_near, line_y), 1.6, outline_col)
		_kraken_title_ctrl.draw_circle(Vector2(x_near, line_y), 0.9, amber.lerp(brass, 0.4))

	# Engraved brass text: outline + recessed ink shadow + aged brass capitals
	var ci := _kraken_title_ctrl.get_canvas_item()
	font.draw_string_outline(ci, Vector2(tx, baseline_y), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 4, outline_col)
	font.draw_string(ci, Vector2(tx + 0.6, baseline_y + 1.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, engrave_shadow)
	font.draw_string(ci, Vector2(tx, baseline_y), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, text_col)


func _draw_kraken_rope_bar() -> void:
	if not _kraken_rope_bar:
		return
	var sz := _kraken_rope_bar.size
	var w := sz.x
	var h := sz.y
	if w < 40.0 or h < 12.0:
		return

	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var verdigris := MENU_COL_VERDIGRIS
	var rope_mag := KRAKEN_COL_ROPE_MAGENTA

	var trough := Rect2(12.0, 4.0, w - 24.0, h - 8.0)
	var x0 := trough.position.x
	var x1 := trough.end.x
	var span := x1 - x0
	var cy := h * 0.5

	# Outer ink shadow behind brass frame
	_kraken_rope_bar.draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(ink.r, ink.g, ink.b, 0.68), true)

	# Dark recessed trough
	_kraken_rope_bar.draw_rect(trough, Color(ink.r, ink.g, ink.b, 0.95), true)
	_kraken_rope_bar.draw_rect(Rect2(trough.position.x, trough.position.y + 3.0, trough.size.x, trough.size.y - 6.0), Color(0.04, 0.06, 0.09, 0.55), true)

	var hp_f := clampf(_kraken_hp_frac, 0.0, 1.0)
	var trail_f := clampf(_kraken_trail_frac, hp_f, 1.0)
	var damage_t := 1.0 - hp_f
	var hit_flash := clampf(_kraken_trail_timer / 0.6, 0.0, 1.0)

	var hp_x := x0 + hp_f * span
	var trail_x := x0 + trail_f * span

	# Subtle severed rope shadow groove in empty portion of trough
	if hp_f < 0.995:
		var empty_start := maxf(hp_x, x0)
		_kraken_rope_bar.draw_line(Vector2(empty_start, cy), Vector2(x1, cy), Color(0.14, 0.09, 0.12, 0.45), 4.0)
		for tick_i in 12:
			var gx := lerpf(x0, x1, float(tick_i + 1) / 13.0)
			if gx > empty_start + 3.0:
				_kraken_rope_bar.draw_line(Vector2(gx, cy - 2.0), Vector2(gx + 3.0, cy + 2.0), Color(brass.r, brass.g, brass.b, 0.12), 1.0)

	# Trailing recently-damaged ember section (catches up 0.6s after each hit)
	if trail_x > hp_x + 1.5:
		var trail_col := rope_mag.lerp(parchment, 0.44)
		_kraken_rope_bar.draw_rect(Rect2(hp_x, cy - 5.0, trail_x - hp_x, 10.0), Color(rope_mag.r, rope_mag.g, rope_mag.b, 0.25), true)
		_kraken_rope_bar.draw_line(Vector2(hp_x, cy), Vector2(trail_x, cy), Color(trail_col.r, trail_col.g, trail_col.b, 0.88), 5.5)
		_kraken_rope_bar.draw_line(Vector2(hp_x, cy - 1.5), Vector2(trail_x, cy + 1.5), Color(parchment.r, parchment.g, parchment.b, 0.48), 1.4)

	# Glowing magenta (#C2185B) thick ship's rope
	if hp_x > x0 + 1.5:
		var rope_len := hp_x - x0
		var pulse := 0.84 + 0.16 * sin(_time_acc * (3.2 + 3.8 * damage_t)) + 0.22 * hit_flash
		var rope_half_h := 5.1

		# Soft magenta glow aura around intact rope (only place magenta appears in UI)
		_kraken_rope_bar.draw_rect(
			Rect2(x0 - 2.0, cy - rope_half_h - 4.0, rope_len + 4.0, (rope_half_h + 4.0) * 2.0),
			Color(rope_mag.r, rope_mag.g, rope_mag.b, 0.18 * pulse),
			true
		)
		_kraken_rope_bar.draw_rect(
			Rect2(x0, cy - rope_half_h - 2.0, rope_len, (rope_half_h + 2.0) * 2.0),
			Color(rope_mag.r, rope_mag.g, rope_mag.b, 0.30 * pulse),
			true
		)

		# Dark ink rope outline & rich deep magenta core
		_kraken_rope_bar.draw_rect(Rect2(x0, cy - rope_half_h - 1.2, rope_len, (rope_half_h + 1.2) * 2.0), ink, true)
		var core_col := rope_mag.lerp(ink, 0.44)
		_kraken_rope_bar.draw_rect(Rect2(x0, cy - rope_half_h, rope_len, rope_half_h * 2.0), core_col, true)

		# Helical 3-strand twisted ship's rope lays along the intact length
		var pitch := 9.0
		var slant := 5.0
		var strand_body := rope_mag.lerp(parchment, 0.10 * hit_flash)
		var strand_hi := rope_mag.lerp(parchment, 0.38)
		var strand_sh := rope_mag.lerp(ink, 0.56)
		var seg_count := int(ceilf(rope_len / pitch)) + 1
		for si in seg_count:
			var sx := x0 + float(si) * pitch - 2.0
			if sx >= hp_x:
				break
			var sx_next := minf(sx + pitch - 1.2, hp_x)
			var local_end_t := clampf((hp_x - sx) / 22.0, 0.45, 1.0)
			# Subtle tapering/wearing near the severed tip as health drops
			var h_scale := 1.0 - damage_t * 0.22 * (1.0 - local_end_t)
			var hh := rope_half_h * h_scale

			# Wear gap notch on heavily damaged rope
			var hash_v := fmod(sin(float(si) * 12.9898) * 43758.5453, 1.0)
			if hash_v < 0.0:
				hash_v += 1.0
			if damage_t > 0.35 and hash_v < damage_t * 0.24 and sx > x0 + 18.0:
				hh *= 0.72

			var top_a := clampf(sx + slant, x0, hp_x)
			var top_b := clampf(sx_next + slant, x0, hp_x)
			var bot_a := clampf(sx, x0, hp_x)
			var bot_b := clampf(sx_next, x0, hp_x)
			if bot_b - bot_a < 1.2 and top_b - top_a < 1.2:
				continue

			var lay_poly := PackedVector2Array([
				Vector2(top_a, cy - hh),
				Vector2(top_b, cy - hh),
				Vector2(bot_b, cy + hh),
				Vector2(bot_a, cy + hh),
			])
			_kraken_rope_bar.draw_colored_polygon(lay_poly, strand_body)

			# Upper specular highlight ridge along the twist
			var hi_poly := PackedVector2Array([
				Vector2(top_a, cy - hh),
				Vector2(top_b, cy - hh),
				Vector2(lerpf(top_b, bot_b, 0.34), cy - hh * 0.32),
				Vector2(lerpf(top_a, bot_a, 0.34), cy - hh * 0.32),
			])
			_kraken_rope_bar.draw_colored_polygon(hi_poly, Color(strand_hi.r, strand_hi.g, strand_hi.b, 0.78))

			# Lower shadow curve & deep twist seam
			var sh_poly := PackedVector2Array([
				Vector2(lerpf(top_a, bot_a, 0.68), cy + hh * 0.36),
				Vector2(lerpf(top_b, bot_b, 0.68), cy + hh * 0.36),
				Vector2(bot_b, cy + hh),
				Vector2(bot_a, cy + hh),
			])
			_kraken_rope_bar.draw_colored_polygon(sh_poly, Color(strand_sh.r, strand_sh.g, strand_sh.b, 0.85))
			_kraken_rope_bar.draw_line(Vector2(top_a, cy - hh), Vector2(bot_a, cy + hh), Color(ink.r, ink.g, ink.b, 0.78), 1.2)

		# Fraying loose fibers along the intact rope body as health drops
		if damage_t > 0.08:
			var fray_count := int(lerpf(2.0, 24.0, damage_t))
			for fi in fray_count:
				var u := float(fi + 1) / float(fray_count + 1)
				# Concentrate fraying more toward the severed right portion
				var biased_u := pow(u, 0.65)
				var fx := lerpf(x0 + 8.0, hp_x - 2.0, biased_u)
				if fx <= x0 + 4.0 or fx >= hp_x:
					continue
				var side := -1.0 if (fi % 2 == 0) else 1.0
				var fhash := absf(sin(float(fi) * 7.31 + 1.9))
				var flen := lerpf(2.2, 6.2, fhash * (0.4 + 0.6 * damage_t))
				var sway := sin(_time_acc * 4.8 + float(fi) * 1.7) * (0.6 + 0.9 * damage_t)
				var fy0 := cy + side * (rope_half_h - 0.6)
				var fy_mid := fy0 + side * flen * 0.55
				var fy_tip := fy0 + side * flen
				var fpts := PackedVector2Array([
					Vector2(fx, fy0),
					Vector2(fx + 1.8 + sway * 0.4, fy_mid),
					Vector2(fx + 3.6 + sway, fy_tip),
				])
				var fcol := rope_mag.lerp(parchment, 0.25 + 0.25 * fhash)
				_kraken_rope_bar.draw_polyline(fpts, Color(fcol.r, fcol.g, fcol.b, 0.82), 1.15, true)

		# Splayed unraveling frayed strands at the severed end as health drops
		if hp_f < 0.998 and hp_x > x0 + 3.0:
			var end_scale := 0.55 + 0.45 * damage_t + 0.25 * hit_flash
			var end_strands := 7
			for es in end_strands:
				var frac_s := float(es) / float(end_strands - 1) - 0.5
				var spread_y := frac_s * 13.0 * end_scale
				var len_x := lerpf(6.0, 15.0, 1.0 - absf(frac_s) * 1.1) * end_scale
				len_x = minf(len_x, maxf(4.0, x1 - hp_x + 4.0))
				var flutter := sin(_time_acc * 6.2 + float(es) * 2.1) * (0.8 + 1.1 * damage_t)
				var p0 := Vector2(hp_x - 1.5, cy + frac_s * 7.0)
				var p1 := Vector2(hp_x + len_x * 0.52, cy + spread_y * 0.65 + flutter * 0.5)
				var p2 := Vector2(hp_x + len_x, cy + spread_y + flutter)
				var s_col := rope_mag.lerp(parchment, 0.18 + 0.26 * (1.0 - absf(frac_s)))
				_kraken_rope_bar.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(ink.r, ink.g, ink.b, 0.72), 2.4, true)
				_kraken_rope_bar.draw_polyline(PackedVector2Array([p0, p1, p2]), Color(s_col.r, s_col.g, s_col.b, 0.95), 1.35, true)

	# Top & bottom weathered brass frame rails
	var rail_brass := brass
	var rail_hi := parchment.lerp(amber, 0.45)
	_kraken_rope_bar.draw_rect(Rect2(10.0, 1.5, w - 20.0, 2.5), rail_brass, true)
	_kraken_rope_bar.draw_line(Vector2(11.0, 2.0), Vector2(w - 11.0, 2.0), Color(rail_hi.r, rail_hi.g, rail_hi.b, 0.48), 0.9)
	_kraken_rope_bar.draw_rect(Rect2(10.0, h - 4.0, w - 20.0, 2.5), rail_brass.lerp(ink, 0.24), true)

	# Verdigris patina tucked along inside brass collars
	var verd_acc := Color(verdigris.r, verdigris.g, verdigris.b, 0.24)
	_kraken_rope_bar.draw_rect(Rect2(trough.position.x, trough.position.y, 4.0, trough.size.y), verd_acc, true)
	_kraken_rope_bar.draw_rect(Rect2(trough.end.x - 4.0, trough.position.y, 4.0, trough.size.y), verd_acc, true)
	_kraken_rope_bar.draw_line(Vector2(trough.position.x, trough.position.y + 0.5), Vector2(trough.position.x + 28.0, trough.position.y + 0.5), Color(verdigris.r, verdigris.g, verdigris.b, 0.22), 1.0)
	_kraken_rope_bar.draw_line(Vector2(trough.end.x - 28.0, trough.end.y - 0.5), Vector2(trough.end.x, trough.end.y - 0.5), Color(verdigris.r, verdigris.g, verdigris.b, 0.22), 1.0)

	# Left & right heavy brass fairlead end-caps with rivets
	for cap_x_v in [0.0, w - 12.0]:
		var cap_x: float = float(cap_x_v)
		var cap_r := Rect2(cap_x, 0.5, 12.0, h - 1.0)
		_kraken_rope_bar.draw_rect(cap_r, ink, false, 2.2)
		_kraken_rope_bar.draw_rect(cap_r, rail_brass, true)
		_kraken_rope_bar.draw_rect(Rect2(cap_x + 1.5, 2.0, 9.0, 4.5), Color(rail_hi.r, rail_hi.g, rail_hi.b, 0.36), true)
		_kraken_rope_bar.draw_rect(Rect2(cap_x + 1.5, h - 6.0, 9.0, 4.5), Color(ink.r, ink.g, ink.b, 0.34), true)
		var lip_x: float = (cap_x + 11.0) if cap_x < 1.0 else (cap_x + 1.0)
		_kraken_rope_bar.draw_line(Vector2(lip_x, 1.5), Vector2(lip_x, h - 1.5), ink, 1.2)

		for ry in [5.0, h - 5.0]:
			var rp := Vector2(cap_x + 6.0, ry)
			_kraken_rope_bar.draw_circle(rp, 2.7, Color(verdigris.r, verdigris.g, verdigris.b, 0.28))
			_kraken_rope_bar.draw_circle(rp, 1.9, ink)
			_kraken_rope_bar.draw_circle(rp, 1.3, brass.lerp(amber, 0.35))
			_kraken_rope_bar.draw_circle(rp + Vector2(-0.35, -0.35), 0.45, parchment)

	# Outer dark ink frame border
	_kraken_rope_bar.draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(ink.r, ink.g, ink.b, 0.88), false, 1.2)


func _draw_caption_glow() -> void:
	if not _caption_glow_ctrl or not _caption_glow_tex or not _caption_label:
		return
	if _caption_state == CaptionState.HIDDEN:
		return
	var text_pos := _caption_label.position
	var text_sz := _caption_label.size
	var min_x := text_pos.x
	var max_x := text_pos.x + text_sz.x
	var min_y := text_pos.y
	var max_y := text_pos.y + text_sz.y
	if _caption_icon and _caption_icon.visible:
		min_x = minf(min_x, _caption_icon.position.x)
		max_x = maxf(max_x, _caption_icon.position.x + _caption_icon.size.x)
		min_y = minf(min_y, _caption_icon.position.y)
		max_y = maxf(max_y, _caption_icon.position.y + _caption_icon.size.y)
	if max_x - min_x < 8.0:
		return
	var flicker := 0.92 + 0.08 * sin(_time_acc * 3.4)
	var glow_rect := Rect2(min_x - 68.0, min_y - 22.0, (max_x - min_x) + 136.0, (max_y - min_y) + 44.0)
	_caption_glow_ctrl.draw_texture_rect(_caption_glow_tex, glow_rect, false, Color(1.0, 1.0, 1.0, 0.58 * flicker))


func _draw_tutorial_hint() -> void:
	if not _hint_ctrl or _hint_kind == HintKind.NONE:
		return
	match _hint_kind:
		HintKind.MOUSE_LMB:
			_draw_mouse_lmb_hint(_hint_ctrl)
		HintKind.SPACE_KEYCAP:
			_draw_space_keycap(_hint_ctrl, Vector2(3.0, 3.0), Vector2(48.0, 20.0))
		HintKind.DOWN_ARROW_AND_SPACE:
			_draw_brass_down_arrow(_hint_ctrl, Vector2(0.0, 1.0))
			_draw_space_keycap(_hint_ctrl, Vector2(30.0, 7.0), Vector2(48.0, 20.0))


func _draw_rounded_rect_poly(rect: Rect2, radius: float, segs_per_corner: int = 4) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners := [
		Vector2(rect.position.x + rect.size.x - r, rect.position.y + r),
		Vector2(rect.position.x + rect.size.x - r, rect.position.y + rect.size.y - r),
		Vector2(rect.position.x + r, rect.position.y + rect.size.y - r),
		Vector2(rect.position.x + r, rect.position.y + r),
	]
	var start_angles := [-PI * 0.5, 0.0, PI * 0.5, PI]
	for c in 4:
		var center: Vector2 = corners[c]
		var a0: float = start_angles[c]
		for s in segs_per_corner + 1:
			var a := a0 + (PI * 0.5) * float(s) / float(segs_per_corner)
			pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


func _draw_brass_keycap_shell(ctrl: Control, pos: Vector2, sz: Vector2, lit: float = 0.0) -> void:
	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var verdigris := MENU_COL_VERDIGRIS

	var rect := Rect2(pos, sz)
	var outer := _draw_rounded_rect_poly(rect, 4.0)
	var closed := PackedVector2Array(outer)
	closed.append(outer[0])

	# Subtle warm amber aura behind keycap
	var aura_poly := _draw_rounded_rect_poly(rect.grow(2.5), 6.0)
	ctrl.draw_colored_polygon(aura_poly, Color(amber.r, amber.g, amber.b, 0.10 + 0.10 * lit))

	# Dark night-ink outer border + recessed keycap face
	ctrl.draw_polyline(closed, Color(ink.r, ink.g, ink.b, 0.94), 3.6, true)
	var face_col := ink.lerp(brass, 0.18 + 0.10 * lit)
	face_col.a = 0.94
	ctrl.draw_colored_polygon(outer, face_col)

	# Subtle verdigris patina along bottom corners
	ctrl.draw_rect(Rect2(pos.x + 2.0, pos.y + sz.y - 5.0, 9.0, 3.0), Color(verdigris.r, verdigris.g, verdigris.b, 0.16), true)
	ctrl.draw_rect(Rect2(pos.x + sz.x - 11.0, pos.y + sz.y - 5.0, 9.0, 3.0), Color(verdigris.r, verdigris.g, verdigris.b, 0.16), true)

	# Darker bronze lower keycap lip for engraved 3D depth
	var lip_rect := Rect2(pos + Vector2(1.5, sz.y - 4.2), Vector2(sz.x - 3.0, 3.2))
	ctrl.draw_rect(lip_rect, Color(brass.r * 0.45, brass.g * 0.42, brass.b * 0.36, 0.88), true)

	# Crisp weathered brass outer rim + top specular edge
	var rim_col := brass.lerp(amber, 0.25 + 0.45 * lit)
	ctrl.draw_polyline(closed, rim_col, 1.5, true)
	var hi_col := parchment.lerp(amber, 0.38)
	ctrl.draw_line(Vector2(pos.x + 4.0, pos.y + 1.2), Vector2(pos.x + sz.x - 4.0, pos.y + 1.2), Color(hi_col.r, hi_col.g, hi_col.b, 0.55), 1.0)

	# Thin engraved inner hairline border
	var inner_rect := Rect2(pos + Vector2(2.6, 2.4), sz - Vector2(5.2, 6.2))
	var inner_poly := _draw_rounded_rect_poly(inner_rect, 2.5)
	var inner_closed := PackedVector2Array(inner_poly)
	inner_closed.append(inner_poly[0])
	ctrl.draw_polyline(inner_closed, Color(brass.r, brass.g, brass.b, 0.42), 0.9, true)


func _draw_space_keycap(ctrl: Control, pos: Vector2, sz: Vector2) -> void:
	_draw_brass_keycap_shell(ctrl, pos, sz, 0.15)
	var ink := MENU_COL_NIGHT_INK
	var glyph_col := MENU_COL_PARCHMENT.lerp(MENU_COL_LAMP_AMBER, 0.32)
	var shadow_off := Vector2(0.7, 0.9)

	# Engraved spacebar bracket glyph inside brass keycap
	var cx := pos.x + sz.x * 0.5
	var by := pos.y + sz.y * 0.52
	var hw := sz.x * 0.24
	var tray := PackedVector2Array([
		Vector2(cx - hw, by - 2.8),
		Vector2(cx - hw, by + 1.4),
		Vector2(cx + hw, by + 1.4),
		Vector2(cx + hw, by - 2.8),
	])
	var tray_sh := PackedVector2Array()
	for pt in tray:
		tray_sh.append(pt + shadow_off)
	ctrl.draw_polyline(tray_sh, Color(ink.r, ink.g, ink.b, 0.88), 2.0, true)
	ctrl.draw_polyline(tray, glyph_col, 1.6, true)


func _draw_brass_down_arrow(ctrl: Control, offset: Vector2) -> void:
	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT

	var pts := _get_arrow_polygon(1, offset)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	var shadow_pts := PackedVector2Array()
	for pt in closed:
		shadow_pts.append(pt + Vector2(0.8, 1.1))

	ctrl.draw_polyline(shadow_pts, Color(ink.r, ink.g, ink.b, 0.85), 3.6, true)
	ctrl.draw_polyline(closed, Color(ink.r, ink.g, ink.b, 0.94), 3.4, true)
	ctrl.draw_colored_polygon(pts, ink.lerp(brass, 0.28))
	ctrl.draw_polyline(closed, brass.lerp(amber, 0.35), 1.5, true)
	# Engraved central spine & point highlight
	var cx := 12.0 + offset.x
	ctrl.draw_line(Vector2(cx, 7.0 + offset.y), Vector2(cx, 22.0 + offset.y), Color(ink.r, ink.g, ink.b, 0.85), 2.0)
	ctrl.draw_line(Vector2(cx, 6.5 + offset.y), Vector2(cx, 21.5 + offset.y), parchment.lerp(amber, 0.42), 1.2)


func _draw_caption_icon() -> void:
	if not _caption_icon or _caption_icon_kind == CaptionIcon.NONE:
		return
	match _caption_icon_kind:
		CaptionIcon.MOUSE_LMB:
			var rect := Rect2(Vector2(3.0, 4.0), Vector2(20.0, 28.0))
			_draw_mouse_lmb_icon(_caption_icon, rect, 8.8, 13.2, 1.0, false)
		CaptionIcon.SPACE_KEYCAP:
			_draw_space_keycap(_caption_icon, Vector2(3.0, 3.0), Vector2(48.0, 20.0))


func _draw_mouse_lmb_hint(ctrl: Control) -> void:
	var fill_t := 1.0
	if not _hint_mouse_held:
		var cyc := fmod(_time_acc, 1.35)
		if cyc < 0.85:
			fill_t = clampf(cyc / 0.85, 0.0, 1.0)
		elif cyc < 1.15:
			fill_t = 1.0
		else:
			fill_t = clampf(1.0 - (cyc - 1.15) / 0.20, 0.0, 1.0)
	var rect := Rect2(Vector2(4.0, 5.0), Vector2(24.0, 34.0))
	_draw_mouse_lmb_icon(ctrl, rect, 10.5, 16.0, fill_t, _hint_mouse_held)


func _draw_mouse_lmb_icon(ctrl: Control, rect: Rect2, corner_r: float, split_offset: float, fill_t: float, is_held: bool) -> void:
	var ink := MENU_COL_NIGHT_INK
	var brass := MENU_COL_AGED_BRASS
	var amber := MENU_COL_LAMP_AMBER
	var parchment := MENU_COL_PARCHMENT
	var verdigris := MENU_COL_VERDIGRIS

	var body_poly := _draw_rounded_rect_poly(rect, corner_r, 6)
	var closed := PackedVector2Array(body_poly)
	closed.append(body_poly[0])
	var shadow_off := Vector2(0.8, 1.0)
	var closed_sh := PackedVector2Array()
	for pt in closed:
		closed_sh.append(pt + shadow_off)

	# Faint warm amber halo behind the engraved mouse key
	var aura_poly := _draw_rounded_rect_poly(rect.grow(2.2), corner_r + 2.0, 6)
	ctrl.draw_colored_polygon(aura_poly, Color(amber.r, amber.g, amber.b, 0.14 if is_held else 0.08))

	# Dark outer outline + recessed night-ink interior
	ctrl.draw_polyline(closed, Color(ink.r, ink.g, ink.b, 0.94), 3.8, true)
	ctrl.draw_colored_polygon(body_poly, Color(ink.r, ink.g, ink.b, 0.90))

	# Subtle verdigris rim patina on lower curve
	ctrl.draw_arc(
		Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y - corner_r),
		corner_r - 1.5,
		0.15 * PI,
		0.85 * PI,
		8,
		Color(verdigris.r, verdigris.g, verdigris.b, 0.22),
		1.4
	)

	var split_y := rect.position.y + split_offset
	var mid_x := rect.position.x + rect.size.x * 0.5
	var lmb_col := amber.lerp(parchment, 0.24) if is_held else brass.lerp(amber, 0.62)
	if fill_t > 0.02:
		var top_y := lerpf(split_y, rect.position.y + 1.0, fill_t)
		var r := corner_r
		var arc_cx := rect.position.x + r
		var arc_cy := rect.position.y + r
		var lmb_poly := PackedVector2Array()
		lmb_poly.append(Vector2(rect.position.x, split_y))
		lmb_poly.append(Vector2(rect.position.x, maxf(top_y, arc_cy)))
		if top_y < arc_cy:
			var steps := 8
			for s in range(1, steps + 1):
				var a := PI + (PI * 0.5) * float(s) / float(steps)
				var pt := Vector2(arc_cx + cos(a) * r, arc_cy + sin(a) * r)
				if pt.y >= top_y:
					lmb_poly.append(pt)
				else:
					var dy := clampf(arc_cy - top_y, 0.0, r)
					var x_cross := arc_cx - sqrt(maxf(0.0, r * r - dy * dy))
					lmb_poly.append(Vector2(x_cross, top_y))
					break
		lmb_poly.append(Vector2(mid_x, top_y))
		lmb_poly.append(Vector2(mid_x, split_y))
		if lmb_poly.size() >= 3:
			ctrl.draw_colored_polygon(lmb_poly, Color(lmb_col.r, lmb_col.g, lmb_col.b, 0.88))

	# Engraved dark shadow pass beneath brass lines
	var line_col := parchment.lerp(brass, 0.30) if not is_held else amber.lerp(parchment, 0.20)
	var rim_col := brass.lerp(amber, 0.45 if is_held else 0.25)
	var engrave_sh := Color(ink.r, ink.g, ink.b, 0.86)
	ctrl.draw_polyline(closed_sh, engrave_sh, 1.8, true)
	ctrl.draw_line(Vector2(rect.position.x + 1.0, split_y) + shadow_off, Vector2(rect.position.x + rect.size.x - 1.0, split_y) + shadow_off, engrave_sh, 1.5)
	ctrl.draw_line(Vector2(mid_x, rect.position.y + 1.0) + shadow_off, Vector2(mid_x, split_y) + shadow_off, engrave_sh, 1.5)

	# Crisp engraved brass silhouette & dividers
	ctrl.draw_polyline(closed, rim_col, 1.6, true)
	ctrl.draw_line(Vector2(rect.position.x + 1.0, split_y), Vector2(rect.position.x + rect.size.x - 1.0, split_y), line_col, 1.3)
	ctrl.draw_line(Vector2(mid_x, rect.position.y + 1.0), Vector2(mid_x, split_y), line_col, 1.3)

	# Delicate engraved hatch marks inside left mouse button (matching title screen mouse icon)
	var hatch_col := Color(ink.r, ink.g, ink.b, 0.55) if fill_t > 0.45 else Color(line_col.r, line_col.g, line_col.b, 0.55)
	ctrl.draw_line(Vector2(rect.position.x + 3.2, split_y - 2.4), Vector2(rect.position.x + 7.2, split_y - 7.4), hatch_col, 1.0)
	ctrl.draw_line(Vector2(rect.position.x + 6.0, split_y - 2.2), Vector2(rect.position.x + 8.6, split_y - 5.4), hatch_col, 1.0)

	# Engraved scroll wheel tick on center divider
	var tick_top := rect.position.y + split_offset * 0.32
	var tick_bot := rect.position.y + split_offset * 0.68
	ctrl.draw_line(Vector2(mid_x, tick_top), Vector2(mid_x, tick_bot), engrave_sh, 3.0)
	ctrl.draw_line(Vector2(mid_x, tick_top), Vector2(mid_x, tick_bot), parchment.lerp(amber, 0.35), 1.6)

