class_name TutorialIllustration
extends Control

var page_index: int = 0
var _anim_time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(420, 210)
	ThemeManager.theme_changed.connect(func(_id: String, _d: Dictionary): queue_redraw())


func set_page(idx: int) -> void:
	page_index = clampi(idx, 0, 3)
	queue_redraw()


func _process(delta: float) -> void:
	_anim_time += delta
	queue_redraw()


func _draw() -> void:
	var t: Dictionary = ThemeManager.get_theme_data()
	var bg: Color = t["bg_bottom"]
	draw_rect(Rect2(Vector2.ZERO, size), bg, true)
	draw_rect(Rect2(Vector2.ZERO, size), t["card_border"], false, 2.0)

	match page_index:
		0:
			_draw_merge_page(t)
		1:
			_draw_tilt_page(t)
		2:
			_draw_hazards_page(t)
		_:
			_draw_overflow_page(t)


func _draw_merge_page(t: Dictionary) -> void:
	var cy: float = size.y * 0.56
	var c1: Color = ThemeManager.get_orb_color(1)
	var c2: Color = ThemeManager.get_orb_color(2)
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 3.0)
	var offset: float = lerpf(42.0, 22.0, pulse)

	# Dashed drop guide above left orb
	var drop_x: float = size.x * 0.30
	var line_col: Color = t["accent"]
	line_col.a = 0.55
	var y: float = 20.0
	while y < cy - 28.0:
		draw_line(Vector2(drop_x, y), Vector2(drop_x, y + 8.0), line_col, 2.5)
		y += 16.0

	# Two Tier-1 orbs sliding together
	var left_c := Vector2(size.x * 0.30, cy)
	draw_circle(left_c - Vector2(offset * 0.65, 0.0), 22.0, c1)
	draw_circle(left_c + Vector2(offset * 0.65, 0.0), 22.0, c1)
	draw_arc(left_c - Vector2(offset * 0.65, 0.0), 22.0, 0.0, TAU, 24, Color(1, 1, 1, 0.4), 2.0)
	draw_arc(left_c + Vector2(offset * 0.65, 0.0), 22.0, 0.0, TAU, 24, Color(1, 1, 1, 0.4), 2.0)

	# Arrow
	var ax1: float = size.x * 0.48
	var ax2: float = size.x * 0.58
	draw_line(Vector2(ax1, cy), Vector2(ax2, cy), t["accent"], 4.0)
	draw_line(Vector2(ax2, cy), Vector2(ax2 - 12.0, cy - 10.0), t["accent"], 3.5)
	draw_line(Vector2(ax2, cy), Vector2(ax2 - 12.0, cy + 10.0), t["accent"], 3.5)

	# Resulting Tier-2 orb with pulse ring
	var right_c := Vector2(size.x * 0.72, cy)
	var glow_r: float = 36.0 + pulse * 8.0
	var glow_col := Color(c2.r, c2.g, c2.b, 0.30)
	draw_arc(right_c, glow_r, 0.0, TAU, 28, glow_col, 4.0)
	draw_circle(right_c, 32.0, c2)
	draw_circle(right_c + Vector2(-9.0, -9.0), 8.0, Color(1, 1, 1, 0.38))
	draw_arc(right_c, 32.0, 0.0, TAU, 28, Color(1, 1, 1, 0.45), 2.5)
	draw_string(ThemeDB.fallback_font, right_c + Vector2(-14, -44), "+4", HORIZONTAL_ALIGNMENT_CENTER, -1, 18, t["accent_secondary"])


func _draw_tilt_page(t: Dictionary) -> void:
	var pivot := Vector2(size.x * 0.5, size.y * 0.76)
	var tilt: float = sin(_anim_time * 1.6) * deg_to_rad(15.0)

	# Pedestal triangle
	var ped := PackedVector2Array([pivot, pivot + Vector2(-24, 30), pivot + Vector2(24, 30)])
	draw_colored_polygon(ped, t["fulcrum_color"])

	# Gauge arc (-18° to +18°)
	var arc_col: Color = t["text_muted"]
	arc_col.a = 0.45
	draw_arc(pivot, 42.0, PI * 0.5 - deg_to_rad(18.0), PI * 0.5 + deg_to_rad(18.0), 16, arc_col, 3.0)

	# Tilted U bucket
	draw_set_transform(pivot, tilt, Vector2.ONE)
	var hw: float = 112.0
	var h: float = 96.0
	var pts := PackedVector2Array([
		Vector2(-hw, -h),
		Vector2(-hw, -6),
		Vector2(hw, -6),
		Vector2(hw, -h),
	])
	draw_polyline(pts, t["bucket_stroke"], 10.0, true)
	# Heavy orb vs small orb
	draw_circle(Vector2(66, -38), 28.0, ThemeManager.get_orb_color(4))
	draw_circle(Vector2(-70, -24), 16.0, ThemeManager.get_orb_color(1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 38, 28), "-18°   +18°", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, t["text_muted"])


func _draw_hazards_page(t: Dictionary) -> void:
	var cy: float = size.y * 0.46
	var xs: Array[float] = [size.x * 0.20, size.x * 0.50, size.x * 0.80]
	var font: Font = ThemeDB.fallback_font
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 5.0)

	# 1. Magnet
	var m_pos := Vector2(xs[0], cy)
	draw_arc(m_pos, 32.0 + pulse * 6.0, 0.0, TAU, 24, Color("#F472B6"), 2.5)
	draw_circle(m_pos, 26.0, ThemeManager.get_orb_color(2))
	draw_arc(m_pos + Vector2(0, -4), 9.0, PI, TAU, 12, Color("#F43F5E"), 4.0)
	draw_line(m_pos + Vector2(-9, -4), m_pos + Vector2(-9, 6), Color.WHITE, 4.0)
	draw_line(m_pos + Vector2(9, -4), m_pos + Vector2(9, 6), Color("#38BDF8"), 4.0)
	draw_string(font, Vector2(xs[0] - 45, size.y - 42), "MAGNET", HORIZONTAL_ALIGNMENT_CENTER, 90, 14, t["text_primary"])
	draw_string(font, Vector2(xs[0] - 54, size.y - 22), "Pulls same tier", HORIZONTAL_ALIGNMENT_CENTER, 108, 12, t["text_muted"])

	# 2. Ice
	var i_pos := Vector2(xs[1], cy)
	draw_circle(i_pos, 26.0, Color("#7DD3FC"))
	draw_arc(i_pos, 29.0, 0.0, TAU, 6, Color("#E0F2FE"), 3.0)
	draw_line(i_pos + Vector2(-10, -8), i_pos + Vector2(2, 2), Color.WHITE, 2.5)
	draw_line(i_pos + Vector2(2, 2), i_pos + Vector2(12, 11), Color.WHITE, 2.5)
	draw_string(font, Vector2(xs[1] - 45, size.y - 42), "ICE", HORIZONTAL_ALIGNMENT_CENTER, 90, 14, t["text_primary"])
	draw_string(font, Vector2(xs[1] - 58, size.y - 22), "Crack x2 to merge", HORIZONTAL_ALIGNMENT_CENTER, 116, 12, t["text_muted"])

	# 3. Bomb
	var b_pos := Vector2(xs[2], cy)
	draw_arc(b_pos, 32.0 + pulse * 5.0, 0.0, TAU, 24, Color("#FB923C"), 2.5)
	draw_circle(b_pos, 26.0, Color("#334155"))
	draw_circle(b_pos + Vector2(0, -32), 4.0 + pulse * 2.0, Color("#FACC15"))
	draw_line(b_pos + Vector2(0, -10), b_pos + Vector2(0, 6), Color("#FACC15"), 4.0)
	draw_circle(b_pos + Vector2(0, 13), 3.0, Color("#FACC15"))
	draw_string(font, Vector2(xs[2] - 45, size.y - 42), "BOMB", HORIZONTAL_ALIGNMENT_CENTER, 90, 14, t["text_primary"])
	draw_string(font, Vector2(xs[2] - 58, size.y - 22), "Clears T1–2 orbs", HORIZONTAL_ALIGNMENT_CENTER, 116, 12, t["text_muted"])


func _draw_overflow_page(t: Dictionary) -> void:
	var font: Font = ThemeDB.fallback_font
	var line_y: float = size.y * 0.44
	var x: float = 32.0
	while x < size.x - 32.0:
		draw_line(Vector2(x, line_y), Vector2(minf(x + 14.0, size.x - 32.0), line_y), t["danger_color"], 4.0)
		x += 24.0

	var orb_c := Vector2(size.x * 0.5, line_y - 2.0)
	var ratio: float = fmod(_anim_time * 0.42, 1.0)
	draw_circle(orb_c, 26.0, ThemeManager.get_orb_color(3))
	draw_arc(orb_c, 36.0, 0.0, TAU, 28, Color(t["danger_color"].r, t["danger_color"].g, t["danger_color"].b, 0.25), 4.0)
	draw_arc(orb_c, 36.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 28, t["danger_color"], 5.0)
	draw_string(font, orb_c + Vector2(44, -6), "2.5s", HORIZONTAL_ALIGNMENT_LEFT, 60, 18, t["danger_color"])

	# Shake & Swap pill badges below line
	var badge_y: float = size.y - 54.0
	draw_rect(Rect2(size.x * 0.5 - 150, badge_y, 136, 36), t["card_bg"], true)
	draw_rect(Rect2(size.x * 0.5 - 150, badge_y, 136, 36), t["accent"], false, 2.0)
	draw_string(font, Vector2(size.x * 0.5 - 150, badge_y + 23), "SHAKE", HORIZONTAL_ALIGNMENT_CENTER, 136, 14, t["text_primary"])

	draw_rect(Rect2(size.x * 0.5 + 14, badge_y, 136, 36), t["card_bg"], true)
	draw_rect(Rect2(size.x * 0.5 + 14, badge_y, 136, 36), t["accent_secondary"], false, 2.0)
	draw_string(font, Vector2(size.x * 0.5 + 14, badge_y + 23), "SWAP", HORIZONTAL_ALIGNMENT_CENTER, 136, 14, t["text_primary"])
