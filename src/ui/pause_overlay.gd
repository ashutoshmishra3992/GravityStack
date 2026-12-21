class_name PauseOverlay
extends Control

signal resume_requested()
signal restart_requested()
signal how_to_play_requested()
signal menu_requested()

var _card: PanelContainer
var _title_label: Label
var _resume_btn: Button
var _restart_btn: Button
var _how_to_play_btn: Button
var _sfx_btn: Button
var _haptics_btn: Button
var _menu_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	_apply_theme()
	refresh()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.55)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(460, 0)
	center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_card.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "PAUSED"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 36)
	vbox.add_child(_title_label)

	_resume_btn = Button.new()
	_resume_btn.text = "RESUME"
	_resume_btn.custom_minimum_size = Vector2(0, 58)
	_resume_btn.add_theme_font_size_override("font_size", 22)
	_resume_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		resume_requested.emit()
	)
	vbox.add_child(_resume_btn)

	_restart_btn = Button.new()
	_restart_btn.text = "RESTART"
	_restart_btn.custom_minimum_size = Vector2(0, 52)
	_restart_btn.add_theme_font_size_override("font_size", 20)
	_restart_btn.pressed.connect(func(): restart_requested.emit())
	vbox.add_child(_restart_btn)

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 12)
	vbox.add_child(toggles)

	_sfx_btn = Button.new()
	_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_btn.custom_minimum_size = Vector2(0, 48)
	_sfx_btn.pressed.connect(func():
		GameState.set_audio_muted(not GameState.audio_muted)
		refresh()
	)
	toggles.add_child(_sfx_btn)

	_haptics_btn = Button.new()
	_haptics_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_haptics_btn.custom_minimum_size = Vector2(0, 48)
	_haptics_btn.pressed.connect(func():
		GameState.set_haptics_enabled(not GameState.haptics_enabled)
		refresh()
	)
	toggles.add_child(_haptics_btn)

	_how_to_play_btn = Button.new()
	_how_to_play_btn.text = "HOW TO PLAY"
	_how_to_play_btn.custom_minimum_size = Vector2(0, 48)
	_how_to_play_btn.add_theme_font_size_override("font_size", 18)
	_how_to_play_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		how_to_play_requested.emit()
	)
	vbox.add_child(_how_to_play_btn)

	_menu_btn = Button.new()
	_menu_btn.text = "MAIN MENU"
	_menu_btn.custom_minimum_size = Vector2(0, 50)
	_menu_btn.add_theme_font_size_override("font_size", 18)
	_menu_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		menu_requested.emit()
	)
	vbox.add_child(_menu_btn)


func refresh() -> void:
	_sfx_btn.text = "SOUND: OFF" if GameState.audio_muted else "SOUND: ON"
	_haptics_btn.text = "HAPTICS: ON" if GameState.haptics_enabled else "HAPTICS: OFF"


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(t["card_bg"], t["card_border"], 24, 3))
	_title_label.add_theme_color_override("font_color", t["text_primary"])
	UIThemeHelper.style_button(_resume_btn, t["accent"], Color("#0B1020"), t["accent"], 16)
	UIThemeHelper.style_button(_restart_btn, t["card_bg"], t["text_primary"], t["card_border"], 14)
	UIThemeHelper.style_button(_sfx_btn, t["card_bg"], t["text_primary"], t["card_border"], 12)
	UIThemeHelper.style_button(_haptics_btn, t["card_bg"], t["text_primary"], t["card_border"], 12)
	UIThemeHelper.style_button(_how_to_play_btn, t["card_bg"], t["text_primary"], t["accent"], 14)
	UIThemeHelper.style_button(_menu_btn, t["card_bg"], t["text_muted"], t["card_border"], 14)
