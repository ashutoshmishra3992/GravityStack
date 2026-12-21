class_name HUDController
extends Control

signal pause_requested()
signal mute_toggled()
signal shake_requested()
signal swap_requested()

var _score_label: Label
var _best_label: Label
var _combo_label: Label
var _next_preview: NextOrbPreview
var _mute_btn: Button
var _pause_btn: Button
var _shake_btn: Button
var _swap_btn: Button
var _toast_label: Label
var _top_bar: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	GameState.score_changed.connect(_on_score_changed)
	GameState.combo_changed.connect(_on_combo_changed)
	GameState.save_updated.connect(refresh)
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	AdManager.rewarded_availability_changed.connect(func(_ok: bool): refresh())
	_apply_theme()
	refresh()


func _build_ui() -> void:
	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_vbox)

	# Top bar card
	_top_bar = PanelContainer.new()
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	root_vbox.add_child(_top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 12)
	top_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_bar.add_child(top_hbox)

	# Score & Best column
	var score_col := VBoxContainer.new()
	score_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(score_col)

	_score_label = Label.new()
	_score_label.text = "0"
	_score_label.add_theme_font_size_override("font_size", 38)
	score_col.add_child(_score_label)

	var best_row := HBoxContainer.new()
	best_row.add_theme_constant_override("separation", 10)
	score_col.add_child(best_row)

	_best_label = Label.new()
	_best_label.text = "BEST 0"
	_best_label.add_theme_font_size_override("font_size", 16)
	best_row.add_child(_best_label)

	_combo_label = Label.new()
	_combo_label.text = ""
	_combo_label.add_theme_font_size_override("font_size", 16)
	best_row.add_child(_combo_label)

	# Next Orb Preview
	var next_col := VBoxContainer.new()
	next_col.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hbox.add_child(next_col)

	var next_title := Label.new()
	next_title.text = "NEXT"
	next_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_title.add_theme_font_size_override("font_size", 12)
	next_col.add_child(next_title)

	_next_preview = NextOrbPreview.new()
	next_col.add_child(_next_preview)

	# Controls (Mute + Pause)
	var btn_col := VBoxContainer.new()
	btn_col.add_theme_constant_override("separation", 6)
	top_hbox.add_child(btn_col)

	_pause_btn = Button.new()
	_pause_btn.text = "II"
	_pause_btn.custom_minimum_size = Vector2(54, 40)
	_pause_btn.pressed.connect(func(): pause_requested.emit())
	btn_col.add_child(_pause_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "SFX"
	_mute_btn.custom_minimum_size = Vector2(54, 34)
	_mute_btn.add_theme_font_size_override("font_size", 13)
	_mute_btn.pressed.connect(func(): mute_toggled.emit())
	btn_col.add_child(_mute_btn)

	# Toast message
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 18)
	_toast_label.modulate.a = 0.0
	root_vbox.add_child(_toast_label)

	# Expandable playfield spacer
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(spacer)

	# Bottom one-handed action bar
	var bottom_hbox := HBoxContainer.new()
	bottom_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_hbox.add_theme_constant_override("separation", 18)
	bottom_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vbox.add_child(bottom_hbox)

	_shake_btn = Button.new()
	_shake_btn.custom_minimum_size = Vector2(210, 62)
	_shake_btn.add_theme_font_size_override("font_size", 20)
	_shake_btn.pressed.connect(func(): shake_requested.emit())
	bottom_hbox.add_child(_shake_btn)

	_swap_btn = Button.new()
	_swap_btn.custom_minimum_size = Vector2(210, 62)
	_swap_btn.add_theme_font_size_override("font_size", 20)
	_swap_btn.pressed.connect(func(): swap_requested.emit())
	bottom_hbox.add_child(_swap_btn)


func set_next_orb(tier: int, hazard_type: int) -> void:
	if _next_preview != null:
		_next_preview.set_next(tier, hazard_type)


func refresh() -> void:
	_score_label.text = str(GameState.score)
	_best_label.text = "BEST %d" % GameState.high_score
	_mute_btn.text = "MUTE" if GameState.audio_muted else "SFX"

	var ad_ok: bool = AdManager.is_rewarded_ready()
	if GameState.free_shake_available:
		_shake_btn.text = "SHAKE  [FREE]"
		_shake_btn.disabled = false
	else:
		_shake_btn.text = "SHAKE  [AD]" if ad_ok else "SHAKE  [OFFLINE]"
		_shake_btn.disabled = not ad_ok

	_swap_btn.text = "SWAP  [AD]" if ad_ok else "SWAP  [OFFLINE]"
	_swap_btn.disabled = not ad_ok


func show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_label.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.45).set_delay(1.1)


func _on_score_changed(new_score: int, new_best: int) -> void:
	_score_label.text = str(new_score)
	_best_label.text = "BEST %d" % new_best
	var tw: Tween = create_tween()
	_score_label.scale = Vector2(1.12, 1.12)
	tw.tween_property(_score_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)


func _on_combo_changed(combo_count: int) -> void:
	_combo_label.text = "COMBO x%d" % combo_count if combo_count >= 2 else ""


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	var card_bg: Color = t["card_bg"]
	card_bg.a = 0.88
	_top_bar.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(card_bg, t["card_border"], 18, 2))
	_score_label.add_theme_color_override("font_color", t["text_primary"])
	_best_label.add_theme_color_override("font_color", t["text_muted"])
	_combo_label.add_theme_color_override("font_color", t["accent_secondary"])
	_toast_label.add_theme_color_override("font_color", t["accent"])

	UIThemeHelper.style_button(_pause_btn, t["card_border"], t["text_primary"], t["accent"], 12)
	UIThemeHelper.style_button(_mute_btn, t["card_border"], t["text_primary"], t["card_border"], 10)
	UIThemeHelper.style_button(_shake_btn, t["card_bg"], t["text_primary"], t["accent"], 16)
	UIThemeHelper.style_button(_swap_btn, t["card_bg"], t["text_primary"], t["accent_secondary"], 16)
