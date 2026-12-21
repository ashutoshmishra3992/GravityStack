class_name MenuOverlay
extends Control

signal play_requested()
signal shop_requested()
signal how_to_play_requested()
signal remove_ads_requested()

var _card: PanelContainer
var _title_label: Label
var _subtitle_label: Label
var _best_label: Label
var _play_btn: Button
var _shop_btn: Button
var _how_to_play_btn: Button
var _remove_ads_btn: Button


func _ready() -> void:
	_build_ui()
	GameState.save_updated.connect(refresh)
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	_apply_theme()
	refresh()


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(520, 0)
	center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "GRAVITY STACK"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 46)
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Tilt. Merge. Defy Gravity."
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_subtitle_label)

	_best_label = Label.new()
	_best_label.text = "BEST  0"
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_label.add_theme_font_size_override("font_size", 22)
	vbox.add_child(_best_label)

	_play_btn = Button.new()
	_play_btn.text = "PLAY"
	_play_btn.custom_minimum_size = Vector2(0, 68)
	_play_btn.add_theme_font_size_override("font_size", 28)
	_play_btn.pressed.connect(func(): play_requested.emit())
	vbox.add_child(_play_btn)

	_shop_btn = Button.new()
	_shop_btn.text = "THEMES"
	_shop_btn.custom_minimum_size = Vector2(0, 56)
	_shop_btn.add_theme_font_size_override("font_size", 22)
	_shop_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		shop_requested.emit()
	)
	vbox.add_child(_shop_btn)

	_how_to_play_btn = Button.new()
	_how_to_play_btn.text = "HOW TO PLAY"
	_how_to_play_btn.custom_minimum_size = Vector2(0, 52)
	_how_to_play_btn.add_theme_font_size_override("font_size", 20)
	_how_to_play_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		how_to_play_requested.emit()
	)
	vbox.add_child(_how_to_play_btn)

	_remove_ads_btn = Button.new()
	_remove_ads_btn.text = "REMOVE ADS  $2.99"
	_remove_ads_btn.custom_minimum_size = Vector2(0, 48)
	_remove_ads_btn.add_theme_font_size_override("font_size", 18)
	_remove_ads_btn.pressed.connect(func(): remove_ads_requested.emit())
	vbox.add_child(_remove_ads_btn)


func refresh() -> void:
	_best_label.text = "BEST  %d" % GameState.high_score
	_remove_ads_btn.visible = not GameState.ads_removed


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	var card_bg: Color = t["card_bg"]
	card_bg.a = 0.94
	_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(card_bg, t["accent"], 26, 3))
	_title_label.add_theme_color_override("font_color", t["text_primary"])
	_subtitle_label.add_theme_color_override("font_color", t["text_muted"])
	_best_label.add_theme_color_override("font_color", t["accent_secondary"])
	UIThemeHelper.style_button(_play_btn, t["accent"], Color("#0B1020"), t["accent"].lightened(0.25), 18)
	UIThemeHelper.style_button(_shop_btn, t["card_bg"], t["text_primary"], t["card_border"], 16)
	UIThemeHelper.style_button(_how_to_play_btn, t["card_bg"], t["text_primary"], t["accent"], 16)
	UIThemeHelper.style_button(_remove_ads_btn, t["card_bg"], t["accent_secondary"], t["accent_secondary"], 14)
