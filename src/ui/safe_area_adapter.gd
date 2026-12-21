class_name SafeAreaAdapter
extends MarginContainer

@export var min_top_padding: int = 16
@export var min_bottom_padding: int = 16
@export var min_side_padding: int = 16


func _ready() -> void:
	get_tree().root.size_changed.connect(apply_safe_area)
	apply_safe_area()


func apply_safe_area() -> void:
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var window_size: Vector2i = DisplayServer.window_get_size()
	var viewport_size: Vector2 = get_viewport_rect().size

	var left_pad: int = min_side_padding
	var top_pad: int = min_top_padding
	var right_pad: int = min_side_padding
	var bottom_pad: int = min_bottom_padding

	if window_size.x > 0 and window_size.y > 0 and safe_area.size.x > 0 and safe_area.size.y > 0:
		var scale_x: float = viewport_size.x / float(window_size.x)
		var scale_y: float = viewport_size.y / float(window_size.y)

		var inset_left: float = maxf(0.0, float(safe_area.position.x)) * scale_x
		var inset_top: float = maxf(0.0, float(safe_area.position.y)) * scale_y
		var inset_right: float = maxf(0.0, float(window_size.x - (safe_area.position.x + safe_area.size.x))) * scale_x
		var inset_bottom: float = maxf(0.0, float(window_size.y - (safe_area.position.y + safe_area.size.y))) * scale_y

		left_pad = maxi(min_side_padding, int(ceil(inset_left)))
		top_pad = maxi(min_top_padding, int(ceil(inset_top)))
		right_pad = maxi(min_side_padding, int(ceil(inset_right)))
		bottom_pad = maxi(min_bottom_padding, int(ceil(inset_bottom)))

	add_theme_constant_override("margin_left", left_pad)
	add_theme_constant_override("margin_top", top_pad)
	add_theme_constant_override("margin_right", right_pad)
	add_theme_constant_override("margin_bottom", bottom_pad)
