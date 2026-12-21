class_name TiltingContainer
extends Node2D

signal tilt_changed(angle_rad: float, angle_deg: float)

const INNER_WIDTH: float = 520.0
const INNER_HEIGHT: float = 590.0
const WALL_THICKNESS: float = 36.0
const MAX_TILT_DEG: float = 18.0
const MAX_TILT_RAD: float = deg_to_rad(18.0)

# Tuned against bucket inertia (1,200,000) so:
# - Single T4 orb at edge tilts ~6 deg
# - Heavy asymmetric stacks reach the 18 deg hard clamp smoothly
# - Restoring spring-damper returns an empty bucket gently without jitter
const SPRING_K: float = 10000000.0
const DAMP_C: float = 5000000.0

var _bucket_fill: Color = Color("#334155")
var _bucket_stroke: Color = Color("#CBD5E1")
var _bucket_inner: Color = Color("#0F172A")
var _fulcrum_color: Color = Color("#94A3B8")
var _accent_color: Color = Color("#38BDF8")
var _danger_color: Color = Color("#F43F5E")
var _last_emitted_deg: float = 0.0

@onready var fulcrum_anchor: StaticBody2D = $FulcrumAnchor
@onready var bucket_body: RigidBody2D = $BucketBody
@onready var pin_joint: PinJoint2D = $PinJoint2D
@onready var bucket_visual: Node2D = $BucketBody/BucketVisual
@onready var base_visual: Node2D = $BaseVisual


func _ready() -> void:
	ThemeManager.theme_changed.connect(_on_theme_changed)
	_apply_theme_colors(ThemeManager.get_theme_data())
	bucket_body.can_sleep = false
	bucket_body.gravity_scale = 0.0
	bucket_body.mass = 200.0
	bucket_body.inertia = 1200000.0
	bucket_body.angular_damp = 0.15
	bucket_body.linear_damp = 0.0
	if bucket_visual != null:
		bucket_visual.draw.connect(_draw_bucket)
	if base_visual != null:
		base_visual.draw.connect(_draw_base)
	_redraw_all()


func _physics_process(_delta: float) -> void:
	var deg: float = get_tilt_degrees()
	if absf(deg - _last_emitted_deg) >= 0.05:
		_last_emitted_deg = deg
		tilt_changed.emit(bucket_body.rotation, deg)
	if base_visual != null:
		base_visual.queue_redraw()


func apply_bucket_forces(state: PhysicsDirectBodyState2D) -> void:
	var angle: float = state.transform.get_rotation()
	var ang_vel: float = state.angular_velocity

	# Spring restoring torque + damping toward 0 deg
	var torque: float = (-SPRING_K * angle) - (DAMP_C * ang_vel)
	state.apply_torque(torque)

	# Keep fulcrum pinned accurately and hard-clamp tilt within [-18, +18] deg
	var anchor_pos: Vector2 = fulcrum_anchor.global_position
	var clamped_angle: float = clampf(angle, -MAX_TILT_RAD, MAX_TILT_RAD)
	var needs_pos_snap: bool = state.transform.origin.distance_squared_to(anchor_pos) > 0.25

	if clamped_angle != angle or needs_pos_snap:
		state.transform = Transform2D(clamped_angle, anchor_pos)
		state.linear_velocity = Vector2.ZERO
		if angle > MAX_TILT_RAD and state.angular_velocity > 0.0:
			state.angular_velocity = 0.0
		elif angle < -MAX_TILT_RAD and state.angular_velocity < 0.0:
			state.angular_velocity = 0.0


func get_tilt_degrees() -> float:
	return rad_to_deg(bucket_body.rotation)


func get_tilt_radians() -> float:
	return bucket_body.rotation


func get_rim_world_y() -> float:
	return global_position.y - INNER_HEIGHT - 24.0


func get_drop_x_bounds(orb_radius: float) -> Vector2:
	var half_inner: float = (INNER_WIDTH * 0.5) - orb_radius - 10.0
	var tilt_shrink: float = absf(sin(bucket_body.rotation)) * 52.0
	var usable_half: float = maxf(40.0, half_inner - tilt_shrink)
	return Vector2(global_position.x - usable_half, global_position.x + usable_half)


func reset_tilt() -> void:
	var anchor_pos: Vector2 = fulcrum_anchor.global_position
	bucket_body.angular_velocity = 0.0
	bucket_body.linear_velocity = Vector2.ZERO
	PhysicsServer2D.body_set_state(
		bucket_body.get_rid(),
		PhysicsServer2D.BODY_STATE_TRANSFORM,
		Transform2D(0.0, anchor_pos)
	)
	PhysicsServer2D.body_set_state(
		bucket_body.get_rid(),
		PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY,
		0.0
	)
	PhysicsServer2D.body_set_state(
		bucket_body.get_rid(),
		PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY,
		Vector2.ZERO
	)
	bucket_body.rotation = 0.0
	_last_emitted_deg = 0.0
	tilt_changed.emit(0.0, 0.0)
	_redraw_all()


func apply_shake_rebalance() -> void:
	# Nudge angular velocity firmly back toward 0 deg
	var target_vel: float = -bucket_body.rotation * 3.8
	bucket_body.angular_velocity = target_vel


func _on_theme_changed(_theme_id: String, theme_data: Dictionary) -> void:
	_apply_theme_colors(theme_data)
	_redraw_all()


func _apply_theme_colors(theme_data: Dictionary) -> void:
	_bucket_fill = theme_data["bucket_fill"]
	_bucket_stroke = theme_data["bucket_stroke"]
	_bucket_inner = theme_data["bucket_inner"]
	_fulcrum_color = theme_data["fulcrum_color"]
	_accent_color = theme_data["accent"]
	_danger_color = theme_data["danger_color"]


func _redraw_all() -> void:
	if bucket_visual != null:
		bucket_visual.queue_redraw()
	if base_visual != null:
		base_visual.queue_redraw()


func _draw_bucket() -> void:
	var half_w: float = INNER_WIDTH * 0.5
	var top_y: float = -INNER_HEIGHT - 24.0
	var floor_y: float = -24.0

	# Translucent interior cavity backdrop so orbs pop visually
	var interior_poly := PackedVector2Array([
		Vector2(-half_w, top_y),
		Vector2(half_w, top_y),
		Vector2(half_w, floor_y),
		Vector2(-half_w, floor_y),
	])
	var cavity_col: Color = _bucket_inner
	cavity_col.a = 0.42
	bucket_visual.draw_colored_polygon(interior_poly, cavity_col)

	# Draw crisp slightly recessed visual frame flush with inner collision faces
	var visual_t: float = 18.0
	var wall_rect_l := Rect2(-half_w - visual_t, top_y, visual_t, floor_y - top_y + visual_t)
	var wall_rect_r := Rect2(half_w, top_y, visual_t, floor_y - top_y + visual_t)
	var floor_rect := Rect2(-half_w - visual_t, floor_y, INNER_WIDTH + visual_t * 2.0, visual_t)

	bucket_visual.draw_rect(wall_rect_l, _bucket_fill, true)
	bucket_visual.draw_rect(wall_rect_r, _bucket_fill, true)
	bucket_visual.draw_rect(floor_rect, _bucket_fill, true)

	# Crisp U-outline stroke
	var outline_pts := PackedVector2Array([
		Vector2(-half_w - visual_t, top_y),
		Vector2(-half_w, top_y),
		Vector2(-half_w, floor_y),
		Vector2(half_w, floor_y),
		Vector2(half_w, top_y),
		Vector2(half_w + visual_t, top_y),
		Vector2(half_w + visual_t, floor_y + visual_t),
		Vector2(-half_w - visual_t, floor_y + visual_t),
		Vector2(-half_w - visual_t, top_y),
	])
	bucket_visual.draw_polyline(outline_pts, _bucket_stroke, 3.0, true)

	# Center balance tick mark on bucket floor
	bucket_visual.draw_line(Vector2(0.0, floor_y + 2.0), Vector2(0.0, floor_y + visual_t - 2.0), _accent_color, 3.0)

	# Rim cap highlights
	bucket_visual.draw_circle(Vector2(-half_w - visual_t * 0.5, top_y), visual_t * 0.5, _bucket_stroke)
	bucket_visual.draw_circle(Vector2(half_w + visual_t * 0.5, top_y), visual_t * 0.5, _bucket_stroke)

	# Fulcrum collar attached to bottom-center
	bucket_visual.draw_circle(Vector2.ZERO, 15.0, _bucket_fill)
	bucket_visual.draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 24, _bucket_stroke, 3.0, true)


func _draw_base() -> void:
	# Triangle pedestal under fulcrum
	var ped := PackedVector2Array([
		Vector2(0.0, 2.0),
		Vector2(-38.0, 56.0),
		Vector2(38.0, 56.0),
	])
	base_visual.draw_colored_polygon(ped, _fulcrum_color.darkened(0.25))
	base_visual.draw_polyline(PackedVector2Array([ped[0], ped[1], ped[2], ped[0]]), _bucket_stroke, 2.5, true)

	# Wide stabilizer foot
	base_visual.draw_rect(Rect2(-64.0, 54.0, 128.0, 10.0), _fulcrum_color, true)

	# Center pivot pin
	base_visual.draw_circle(Vector2.ZERO, 7.0, _accent_color)

	# Subtle tilt angle gauge arc (-18° to +18°)
	var arc_r: float = 84.0
	var start_a: float = PI * 0.5 - MAX_TILT_RAD
	var end_a: float = PI * 0.5 + MAX_TILT_RAD
	var track_col: Color = _fulcrum_color
	track_col.a = 0.45
	base_visual.draw_arc(Vector2.ZERO, arc_r, start_a, end_a, 24, track_col, 4.0, true)

	# Zero tick
	base_visual.draw_line(Vector2(0.0, arc_r - 7.0), Vector2(0.0, arc_r + 7.0), _bucket_stroke, 2.0)

	# Active indicator dot on arc
	var tilt_rad: float = bucket_body.rotation if bucket_body != null else 0.0
	var tilt_ratio: float = clampf(absf(tilt_rad) / MAX_TILT_RAD, 0.0, 1.0)
	var ind_angle: float = PI * 0.5 + tilt_rad
	var ind_pos := Vector2(cos(ind_angle) * arc_r, sin(ind_angle) * arc_r)
	var ind_col: Color = _accent_color.lerp(_danger_color, pow(tilt_ratio, 1.8))
	base_visual.draw_circle(ind_pos, 6.0, ind_col)
