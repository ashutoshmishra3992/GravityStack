class_name ThemeShopOverlay
extends Control

signal closed()

var _card: PanelContainer
var _title_label: Label
var _status_label: Label
var _list_vbox: VBoxContainer
var _bundle_btn: Button
var _restore_btn: Button
var _close_btn: Button


func _ready() -> void:
	_build_ui()
	BillingManager.purchase_succeeded.connect(_on_purchase_succeeded)
	BillingManager.purchase_failed.connect(_on_purchase_failed)
	BillingManager.purchases_restored.connect(_on_purchases_restored)
	GameState.save_updated.connect(refresh)
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): _apply_theme())
	_apply_theme()
	refresh()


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
	vbox.add_theme_constant_override("separation", 12)
	_card.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "THEME SHOP"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 32)
	vbox.add_child(_title_label)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_status_label)

	_list_vbox = VBoxContainer.new()
	_list_vbox.add_theme_constant_override("separation", 10)
	vbox.add_child(_list_vbox)

	_bundle_btn = Button.new()
	_bundle_btn.text = "ALL THEMES BUNDLE  $2.49"
	_bundle_btn.custom_minimum_size = Vector2(0, 52)
	_bundle_btn.add_theme_font_size_override("font_size", 18)
	_bundle_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		BillingManager.purchase(BillingManager.SKU_THEME_BUNDLE)
	)
	vbox.add_child(_bundle_btn)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_restore_btn = Button.new()
	_restore_btn.text = "RESTORE"
	_restore_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_restore_btn.custom_minimum_size = Vector2(0, 48)
	_restore_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		BillingManager.restore_purchases()
	)
	footer.add_child(_restore_btn)

	_close_btn = Button.new()
	_close_btn.text = "BACK"
	_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_btn.custom_minimum_size = Vector2(0, 48)
	_close_btn.pressed.connect(func():
		AudioManager.play_ui_tap()
		closed.emit()
	)
	footer.add_child(_close_btn)


func refresh() -> void:
	for child in _list_vbox.get_children():
		child.queue_free()

	var t: Dictionary = ThemeManager.get_theme_data()
	var all_owned: bool = true

	for theme_id in ThemeManager.THEME_ORDER:
		var data: Dictionary = ThemeManager.get_theme_data(theme_id)
		var unlocked: bool = GameState.is_theme_unlocked(theme_id)
		var equipped: bool = GameState.active_theme == theme_id
		if not unlocked:
			all_owned = false

		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(
			data["bg_top"], data["accent"] if equipped else data["card_border"], 14, 2
		))
		_list_vbox.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row_panel.add_child(hbox)

		# Swatch dots showing theme orb palette
		var swatch_box := HBoxContainer.new()
		swatch_box.add_theme_constant_override("separation", 4)
		hbox.add_child(swatch_box)
		var colors: Array = data["orb_colors"]
		for i in range(4):
			var dot := ColorRect.new()
			dot.custom_minimum_size = Vector2(18, 18)
			dot.color = colors[i * 2]
			swatch_box.add_child(dot)

		var name_lbl := Label.new()
		name_lbl.text = String(data["name"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_color_override("font_color", data["text_primary"])
		name_lbl.add_theme_font_size_override("font_size", 20)
		hbox.add_child(name_lbl)

		var action_btn := Button.new()
		action_btn.custom_minimum_size = Vector2(126, 44)
		var captured_id: String = theme_id
		var captured_sku: String = String(data["sku"])
		if equipped:
			action_btn.text = "EQUIPPED"
			action_btn.disabled = true
			UIThemeHelper.style_button(action_btn, data["accent"], Color("#0B1020"), data["accent"], 10)
		elif unlocked:
			action_btn.text = "EQUIP"
			UIThemeHelper.style_button(action_btn, data["card_bg"], data["text_primary"], data["accent"], 10)
			action_btn.pressed.connect(func():
				AudioManager.play_ui_tap()
				GameState.set_active_theme(captured_id)
			)
		else:
			action_btn.text = String(data["price"])
			action_btn.disabled = not BillingManager.is_store_available()
			UIThemeHelper.style_button(action_btn, data["accent_secondary"], Color("#0B1020"), data["accent_secondary"], 10)
			action_btn.pressed.connect(func():
				AudioManager.play_ui_tap()
				BillingManager.purchase(captured_sku)
			)
		hbox.add_child(action_btn)

	_bundle_btn.visible = not all_owned
	_bundle_btn.disabled = not BillingManager.is_store_available()
	if not BillingManager.is_store_available():
		_status_label.text = "Offline — purchased themes remain available"
	else:
		_status_label.text = ""

	_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(t["card_bg"], t["accent"], 24, 3))


func _on_purchase_succeeded(sku: String) -> void:
	_status_label.text = "Unlocked: %s" % sku
	refresh()


func _on_purchase_failed(_sku: String, reason: String) -> void:
	_status_label.text = reason


func _on_purchases_restored(skus: Array[String]) -> void:
	_status_label.text = "Restored %d item(s)" % skus.size()
	refresh()


func _apply_theme() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	_card.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style(t["card_bg"], t["accent"], 24, 3))
	_title_label.add_theme_color_override("font_color", t["text_primary"])
	_status_label.add_theme_color_override("font_color", t["accent"])
	UIThemeHelper.style_button(_bundle_btn, t["accent_secondary"], Color("#0B1020"), t["accent_secondary"], 14)
	UIThemeHelper.style_button(_restore_btn, t["card_bg"], t["text_primary"], t["card_border"], 12)
	UIThemeHelper.style_button(_close_btn, t["card_bg"], t["text_primary"], t["accent"], 12)
