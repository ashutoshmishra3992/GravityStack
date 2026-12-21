class_name NextOrbPreview
extends Control

var preview_tier: int = 1
var preview_hazard: int = OrbConfig.HazardType.NONE
var _anim_time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(60, 60)
	ThemeManager.theme_changed.connect(func(_id: String, _data: Dictionary): queue_redraw())


func set_next(tier: int, hazard_type: int) -> void:
	preview_tier = tier
	preview_hazard = hazard_type
	queue_redraw()


func _process(delta: float) -> void:
	if preview_hazard != OrbConfig.HazardType.NONE:
		_anim_time += delta
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var orb_r: float = clampf(12.0 + float(preview_tier - 1) * 3.0, 12.0, 23.0)
	var col: Color = ThemeManager.get_orb_color(preview_tier)
	if preview_hazard == OrbConfig.HazardType.BOMB:
		col = Color("#334155")

	# Soft ring backdrop
	draw_circle(center, orb_r + 2.0, Color(0.0, 0.0, 0.0, 0.25))
	draw_circle(center, orb_r, col)
	draw_circle(center + Vector2(-orb_r * 0.3, -orb_r * 0.3), orb_r * 0.28, Color(1.0, 1.0, 1.0, 0.38))
	draw_arc(center, orb_r, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.45), 2.0, true)

	match preview_hazard:
		OrbConfig.HazardType.MAGNET:
			var pulse: float = 0.5 + 0.5 * sin(_anim_time * 7.0)
			draw_arc(center, orb_r + 4.0 + pulse * 3.0, 0.0, TAU, 24, Color("#F472B6"), 2.2, true)
			draw_arc(center + Vector2(0, -orb_r * 0.15), 6.0, PI, TAU, 10, Color("#F43F5E"), 2.5, true)
		OrbConfig.HazardType.ICE:
			draw_arc(center, orb_r + 2.5, 0.0, TAU, 6, Color("#BAE6FD"), 2.5, true)
			draw_circle(center, orb_r * 0.45, Color(0.86, 0.97, 1.0, 0.45))
		OrbConfig.HazardType.BOMB:
			var spark: float = 0.5 + 0.5 * sin(_anim_time * 16.0)
			draw_arc(center, orb_r + 4.0, 0.0, TAU, 20, Color("#FF4D57"), 2.2, true)
			draw_circle(center + Vector2(0, -orb_r - 3.0), 3.0 + spark * 1.5, Color("#FACC15"))
			draw_line(center + Vector2(0, -orb_r * 0.35), center + Vector2(0, orb_r * 0.15), Color("#FACC15"), 2.6)
			draw_circle(center + Vector2(0, orb_r * 0.34), 2.0, Color("#FACC15"))
