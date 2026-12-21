class_name GameOverOverlay
extends Control

signal second_chance_requested()
signal play_again_requested()
signal menu_requested()

var _card: PanelContainer
var _title_label: Label
var _new_best_badge: Label
var _score_label: Label
var _best_label: Label
var _second_chance_btn: Button
var _play_again_btn: Button
var _menu_btn: Button
var _status_label: Label


func _ready() -> void:
	_build_ui()
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	_apply_theme()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.62)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(500, 0)
	center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_card.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "GAME OVER"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 38)
	vbox.add_child(_title_label)

	_new_best_badge = Label.new()
	_new_best_badge.text = "NEW BEST!"
	_new_best_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_best_badge.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_new_best_badge)

	_score_label = Label.new()
	_score_label.text = "0"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.add_theme_font_size_override("font_size", 54)
	vbox.add_child(_score_label)

	_best_label = Label.new()
	_best_label.text = "BEST  0"
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_best_label)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_status_label)

	_second_chance_btn = Button.new()
	_second_chance_btn.text = "SECOND CHANCE  [WATCH AD]"
	_second_chance_btn.custom_minimum_size = Vector2(0, 62)
	_second_chance_btn.add_theme_font_size_override("font_size", 20)
	_second_chance_btn.pressed.connect(func(): second_chance_requested.emit())
	vbox.add_child(_second_chance_btn)

	_play_again_btn = Button.new()
	_play_again_btn.text = "PLAY AGAIN"
	_play_again_btn.custom_minimum_size = Vector2(0, 56)
	_play_again_btn.add_theme_font_size_override("font_size", 22)
	_play_again_btn.pressed.connect(func(): play_again_requested.emit())
	vbox.add_child(_play_again_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "MAIN MENU"
	_menu_btn.custom_minimum_size = Vector2(0, 46)
	_menu_btn.add_theme_font_size_override("font_size", 18)
	_menu_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		menu_requested.emit()
	)
	vbox.add_child(_menu_btn)


func populate() -> void:
	_score_label.text = str(GameState.score)
	_best_label.text = "BEST  %d" % GameState.high_score
	_new_best_badge.visible = GameState.is_new_best
	_status_label.text = ""

	var can_revive: bool = (not GameState.second_chance_used) and AdManager.is_rewarded_ready()
	_second_chance_btn.visible = not GameState.second_chance_used
	_second_chance_btn.disabled = not can_revive
	if not AdManager.is_rewarded_ready() and not GameState.second_chance_used:
		_status_label.text = "Offline — ads unavailable"


func show_status(msg: String) -> void:
	_status_label.text = msg


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(t["card_bg"], t["danger_color"], 24, 3))
	_title_label.add_theme_color_override("font_color", t["danger_color"])
	_new_best_badge.add_theme_color_override("font_color", t["accent_secondary"])
	_score_label.add_theme_color_override("font_color", t["text_primary"])
	_best_label.add_theme_color_override("font_color", t["text_muted"])
	_status_label.add_theme_color_override("font_color", t["accent"])
	UIThemeHelper.style_button(_second_chance_btn, t["accent"], Color("#0B1020"), t["accent"].lightened(0.2), 16)
	UIThemeHelper.style_button(_play_again_btn, t["card_bg"], t["text_primary"], t["card_border"], 14)
	UIThemeHelper.style_button(_menu_btn, t["card_bg"], t["text_muted"], t["card_border"], 14)
