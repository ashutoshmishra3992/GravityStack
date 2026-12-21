class_name DropGuide
extends Node2D

var aim_x: float = 360.0
var start_y: float = 268.0
var orb_radius: float = 26.0
var guide_visible: bool = false
var guide_color: Color = Color(1.0, 1.0, 1.0, 0.55)
var max_end_y: float = 996.0


func _ready() -> void:
	ThemeManager.theme_changed.connect(_on_theme_changed)
	_apply_theme(ThemeManager.get_theme_data())


func update_guide(new_aim_x: float, new_start_y: float, new_radius: float, is_active: bool) -> void:
	aim_x = new_aim_x
	start_y = new_start_y
	orb_radius = new_radius
	guide_visible = is_active
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if guide_visible:
		queue_redraw()


func _on_theme_changed(_theme_id: String, theme_data: Dictionary) -> void:
	_apply_theme(theme_data)


func _apply_theme(theme_data: Dictionary) -> void:
	guide_color = theme_data["accent"]
	guide_color.a = 0.65
	queue_redraw()


func _draw() -> void:
	if not guide_visible:
		return

	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var origin := Vector2(aim_x, start_y + orb_radius + 4.0)
	var target := Vector2(aim_x, max_end_y + 120.0)
	var end_y: float = max_end_y

	var query := PhysicsRayQueryParameters2D.create(origin, target, 3) # Bucket | Orbs
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector2 = hit["position"]
		end_y = hit_pos.y

	var local_origin: Vector2 = to_local(origin)
	var local_end: Vector2 = to_local(Vector2(aim_x, maxf(origin.y + 8.0, end_y)))

	var y: float = local_origin.y
	var dash: float = 10.0
	var gap: float = 10.0
	while y < local_end.y:
		var seg_end: float = minf(y + dash, local_end.y)
		draw_line(Vector2(local_origin.x, y), Vector2(local_origin.x, seg_end), guide_color, 2.5)
		y += dash + gap

	# Landing preview ring
	var ring_col: Color = guide_color
	ring_col.a = 0.35
	draw_arc(Vector2(local_origin.x, local_end.y - orb_radius), orb_radius, 0.0, TAU, 28, ring_col, 2.0, true)
