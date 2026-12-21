class_name HowToPlayOverlay
extends Control

signal closed()
signal replay_requested()

const PAGES: Array[Dictionary] = [
	{
		"title": "AIM & MERGE",
		"body": "Drag left or right to aim, release to drop. Touch two matching orbs to merge into a bigger, heavier tier up to Tier 8!",
	},
	{
		"title": "BALANCE THE TILT",
		"body": "The bucket pivots on a center fulcrum. Big orbs weigh more — spread stacks evenly to keep tilt within ±18°.",
	},
	{
		"title": "HAZARD ORBS",
		"body": "Special orbs drop every 6–8 moves: Magnet pulls same-tier orbs, Ice cracks twice to merge, and Bomb clears T1–2 orbs.",
	},
	{
		"title": "OVERFLOW & TOOLS",
		"body": "Don't let settled orbs sit above the red line for 2.5 seconds. Use Shake (1 free/run) or Swap to rescue tight stacks!",
	},
]

var current_page: int = 0

var _card: PanelContainer
var _header_label: Label
var _illustration: TutorialIllustration
var _page_title: Label
var _page_body: Label
var _dots: Array[ColorRect] = []
var _back_btn: Button
var _next_btn: Button
var _replay_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	_render_page()


func open_guide() -> void:
	current_page = 0
	visible = true
	_render_page()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.65)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(560, 0)
	center.add_child(_card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_card.add_child(vbox)

	_header_label = Label.new()
	_header_label.text = "HOW TO PLAY"
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_size_override("font_size", 32)
	vbox.add_child(_header_label)

	_illustration = TutorialIllustration.new()
	vbox.add_child(_illustration)

	_page_title = Label.new()
	_page_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(_page_title)

	_page_body = Label.new()
	_page_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page_body.custom_minimum_size = Vector2(0, 66)
	_page_body.add_theme_font_size_override("font_size", 17)
	vbox.add_child(_page_body)

	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 10)
	vbox.add_child(dots_row)
	for i in range(PAGES.size()):
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dots_row.add_child(dot)
		_dots.append(dot)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 12)
	vbox.add_child(nav_row)

	_back_btn = Button.new()
	_back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back_btn.custom_minimum_size = Vector2(0, 52)
	_back_btn.add_theme_font_size_override("font_size", 18)
	_back_btn.pressed.connect(_on_back_pressed)
	nav_row.add_child(_back_btn)

	_next_btn = Button.new()
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.custom_minimum_size = Vector2(0, 52)
	_next_btn.add_theme_font_size_override("font_size", 18)
	_next_btn.pressed.connect(_on_next_pressed)
	nav_row.add_child(_next_btn)

	_replay_btn = Button.new()
	_replay_btn.text = "REPLAY IN-GAME TIPS"
	_replay_btn.custom_minimum_size = Vector2(0, 42)
	_replay_btn.add_theme_font_size_override("font_size", 14)
	_replay_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		GameState.reset_tutorial()
		visible = false
		replay_requested.emit()
	)
	vbox.add_child(_replay_btn)


func _on_back_pressed() -> void:
	AudioManager.play_ui_tap()
	if current_page <= 0:
		visible = false
		closed.emit()
	else:
		current_page -= 1
		_render_page()


func _on_next_pressed() -> void:
	AudioManager.play_ui_tap()
	if current_page >= PAGES.size() - 1:
		visible = false
		closed.emit()
	else:
		current_page += 1
		_render_page()


func _render_page() -> void:
	var page: Dictionary = PAGES[current_page]
	_page_title.text = String(page["title"])
	_page_body.text = String(page["body"])
	_illustration.set_page(current_page)
	_back_btn.text = "CLOSE" if current_page == 0 else "BACK"
	_next_btn.text = "DONE" if current_page == PAGES.size() - 1 else "NEXT"
	_replay_btn.visible = GameState.tutorial_completed
	_apply_theme()


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(t["card_bg"], t["accent"], 24, 3))
	_header_label.add_theme_color_override("font_color", t["text_primary"])
	_page_title.add_theme_color_override("font_color", t["accent"])
	_page_body.add_theme_color_override("font_color", t["text_primary"])
	UIThemeHelper.style_button(_back_btn, t["card_bg"], t["text_primary"], t["card_border"], 14)
	UIThemeHelper.style_button(_next_btn, t["accent"], Color("#0B1020"), t["accent"], 14)
	UIThemeHelper.style_button(_replay_btn, t["card_bg"], t["text_muted"], t["card_border"], 12)
	for i in range(_dots.size()):
		if i == current_page:
			_dots[i].color = t["accent"]
		else:
			var dim: Color = t["text_muted"]
			dim.a = 0.4
			_dots[i].color = dim
