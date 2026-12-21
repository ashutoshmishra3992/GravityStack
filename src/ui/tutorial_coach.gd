class_name TutorialCoach
extends Control

enum Step {
	INACTIVE,
	DROP,
	MERGE,
	TILT,
	OVERFLOW,
}

signal tutorial_finished()

const TILT_ADVANCE_DEG: float = 3.0
const TILT_TIMEOUT_SEC: float = 3.5
const OVERFLOW_TIMEOUT_SEC: float = 6.5

var current_step: int = Step.INACTIVE
var _step_elapsed: float = 0.0
var _drag_seen: bool = false
var _anim_time: float = 0.0

var _banner_panel: PanelContainer
var _title_label: Label
var _body_label: Label
var _action_btn: Button
var _dots_hbox: HBoxContainer
var _dots: Array[ColorRect] = []
var _drag_hint: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	_apply_theme()
	visible = false


func _build_ui() -> void:
	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	# Keep clear of the top HUD bar
	var top_spacer := Control.new()
	top_spacer.custom_minimum_size = Vector2(0, 128)
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_spacer)

	var center_row := CenterContainer.new()
	center_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(center_row)

	_banner_panel = PanelContainer.new()
	_banner_panel.custom_minimum_size = Vector2(560, 0)
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center_row.add_child(_banner_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(hbox)

	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 4)
	hbox.add_child(text_col)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	text_col.add_child(head_row)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 20)
	head_row.add_child(_title_label)

	_dots_hbox = HBoxContainer.new()
	_dots_hbox.add_theme_constant_override("separation", 5)
	_dots_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	head_row.add_child(_dots_hbox)
	for i in range(4):
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(8, 8)
		_dots_hbox.add_child(dot)
		_dots.append(dot)

	_body_label = Label.new()
	_body_label.add_theme_font_size_override("font_size", 15)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(_body_label)

	_action_btn = Button.new()
	_action_btn.text = "SKIP"
	_action_btn.custom_minimum_size = Vector2(88, 42)
	_action_btn.add_theme_font_size_override("font_size", 14)
	_action_btn.pressed.connect(_on_action_pressed)
	hbox.add_child(_action_btn)

	# Animated left-right drag arrow indicator (shown during Step.DROP before dragging)
	_drag_hint = Control.new()
	_drag_hint.custom_minimum_size = Vector2(0, 56)
	_drag_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_hint.draw.connect(_draw_drag_hint)
	vbox.add_child(_drag_hint)


func begin() -> void:
	current_step = Step.DROP
	_step_elapsed = 0.0
	_drag_seen = false
	visible = true
	_render_step()


func stop_inactive() -> void:
	current_step = Step.INACTIVE
	visible = false


func skip() -> void:
	_complete()


func on_drag_started() -> void:
	if current_step == Step.DROP and not _drag_seen:
		_drag_seen = true
		_drag_hint.queue_redraw()


func on_orb_dropped(total_drops: int) -> void:
	if current_step == Step.DROP:
		_advance_to(Step.MERGE)
	elif current_step == Step.MERGE and total_drops >= 3:
		_advance_to(Step.TILT)


func on_merge_completed() -> void:
	if current_step == Step.MERGE:
		_advance_to(Step.TILT)


func update_tilt(abs_tilt_deg: float) -> void:
	if current_step == Step.TILT and abs_tilt_deg >= TILT_ADVANCE_DEG:
		_advance_to(Step.OVERFLOW)


func _process(delta: float) -> void:
	if current_step == Step.INACTIVE:
		return
	_anim_time += delta
	_step_elapsed += delta

	if current_step == Step.DROP and not _drag_seen:
		_drag_hint.queue_redraw()
	elif current_step == Step.TILT and _step_elapsed >= TILT_TIMEOUT_SEC:
		_advance_to(Step.OVERFLOW)
	elif current_step == Step.OVERFLOW and _step_elapsed >= OVERFLOW_TIMEOUT_SEC:
		_complete()


func _advance_to(next_step: int) -> void:
	current_step = next_step
	_step_elapsed = 0.0
	_render_step()


func _complete() -> void:
	current_step = Step.INACTIVE
	visible = false
	GameState.mark_tutorial_completed()
	tutorial_finished.emit()


func _on_action_pressed() -> void:
	AudioManager.play_ui_tap()
	if current_step == Step.OVERFLOW:
		_complete()
	else:
		skip()


func _render_step() -> void:
	match current_step:
		Step.DROP:
			_title_label.text = "AIM & DROP"
			_body_label.text = "Drag left or right, then release to drop your orb."
			_action_btn.text = "SKIP"
			_drag_hint.visible = true
		Step.MERGE:
			_title_label.text = "MATCH TO MERGE"
			_body_label.text = "Drop matching orbs together to merge into a bigger tier!"
			_action_btn.text = "SKIP"
			_drag_hint.visible = false
		Step.TILT:
			_title_label.text = "BALANCE THE TILT"
			_body_label.text = "Heavy orbs tip the bucket up to ±18°. Spread weight evenly!"
			_action_btn.text = "SKIP"
			_drag_hint.visible = false
		Step.OVERFLOW:
			_title_label.text = "STAY BELOW THE LINE"
			_body_label.text = "2.5s above the red rim ends the run. Use Shake or Swap to recover!"
			_action_btn.text = "GOT IT"
			_drag_hint.visible = false
	_apply_theme()
	_drag_hint.queue_redraw()


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	var bg: Color = t["card_bg"]
	bg.a = 0.94
	_banner_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(bg, t["accent"], 18, 2))
	_title_label.add_theme_color_override("font_color", t["accent"])
	_body_label.add_theme_color_override("font_color", t["text_primary"])
	var btn_bg: Color = t["accent"] if current_step == Step.OVERFLOW else t["card_border"]
	var btn_txt: Color = Color("#0B1020") if current_step == Step.OVERFLOW else t["text_primary"]
	UIThemeHelper.style_button(_action_btn, btn_bg, btn_txt, t["accent"], 12)

	var active_idx: int = clampi(current_step - 1, 0, 3)
	for i in range(_dots.size()):
		if i == active_idx:
			_dots[i].color = t["accent"]
		elif i < active_idx:
			_dots[i].color = t["accent_secondary"]
		else:
			var dim: Color = t["text_muted"]
			dim.a = 0.4
			_dots[i].color = dim


func _draw_drag_hint() -> void:
	if current_step != Step.DROP or _drag_seen:
		return
	var t: Dictionary = ThemeManager.get_theme_data()
	var accent: Color = t["accent"]
	var cx: float = _drag_hint.size.x * 0.5
	var cy: float = _drag_hint.size.y * 0.5
	var span: float = 110.0
	var track_col := Color(accent.r, accent.g, accent.b, 0.35)
	_drag_hint.draw_line(Vector2(cx - span, cy), Vector2(cx + span, cy), track_col, 4.0)

	# Arrowheads
	_drag_hint.draw_line(Vector2(cx - span, cy), Vector2(cx - span + 14.0, cy - 10.0), accent, 3.0)
	_drag_hint.draw_line(Vector2(cx - span, cy), Vector2(cx - span + 14.0, cy + 10.0), accent, 3.0)
	_drag_hint.draw_line(Vector2(cx + span, cy), Vector2(cx + span - 14.0, cy - 10.0), accent, 3.0)
	_drag_hint.draw_line(Vector2(cx + span, cy), Vector2(cx + span - 14.0, cy + 10.0), accent, 3.0)

	# Oscillating touch thumb indicator
	var px: float = cx + sin(_anim_time * 2.8) * (span - 22.0)
	_drag_hint.draw_circle(Vector2(px, cy), 14.0, Color(accent.r, accent.g, accent.b, 0.35))
	_drag_hint.draw_circle(Vector2(px, cy), 8.0, accent)
