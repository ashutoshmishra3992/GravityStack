class_name UIThemeHelper
extends RefCounted


static func make_panel_style(bg: Color, border: Color, radius: int = 18, border_width: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


static func make_button_style(bg: Color, border: Color, radius: int = 14, border_width: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func style_button(btn: Button, bg: Color, text_col: Color, border: Color = Color.TRANSPARENT, radius: int = 14) -> void:
	var normal := make_button_style(bg, border if border.a > 0.0 else bg.lightened(0.2), radius, 2)
	var hover := make_button_style(bg.lightened(0.1), border if border.a > 0.0 else bg.lightened(0.35), radius, 2)
	var pressed := make_button_style(bg.darkened(0.14), border if border.a > 0.0 else bg, radius, 2)
	var disabled_bg := bg
	disabled_bg.a = 0.42
	var disabled := make_button_style(disabled_bg, border, radius, 1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	var dis_txt := text_col
	dis_txt.a = 0.55
	btn.add_theme_color_override("font_disabled_color", dis_txt)
