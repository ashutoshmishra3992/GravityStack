class_name DangerZone
extends Area2D

signal overflow_triggered()
signal warning_updated(max_ratio: float, offending_pos: Vector2)

const DWELL_LIMIT_SEC: float = 2.5
const LINE_HALF_WIDTH: float = 290.0

var _orb_dwell: Dictionary = {}
var _active_monitoring: bool = true
var _danger_color: Color = Color("#F43F5E")
var _max_ratio: float = 0.0
var _offending_orb: Orb = null
var _beep_accum: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = false
	ThemeManager.theme_changed.connect(_on_theme_changed)
	_danger_color = ThemeManager.get_theme_data()["danger_color"]


func set_active(active: bool) -> void:
	_active_monitoring = active
	if not active:
		reset_timers()


func reset_timers() -> void:
	_orb_dwell.clear()
	_max_ratio = 0.0
	_offending_orb = null
	_beep_accum = 0.0
	_triggered = false
	warning_updated.emit(0.0, Vector2.ZERO)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if not _active_monitoring or _triggered:
		return

	var present_ids: Dictionary = {}
	var highest_ratio: float = 0.0
	var worst_orb: Orb = null

	for body in get_overlapping_bodies():
		if not (body is Orb):
			continue
		var orb: Orb = body as Orb
		# Ignore preview orbs, merging orbs, and freshly dropped orbs still falling in
		if orb.is_preview or orb.is_merging or not orb.has_made_first_contact:
			continue
		var oid: int = orb.get_instance_id()
		present_ids[oid] = true
		var dwell: float = float(_orb_dwell.get(oid, 0.0)) + delta
		_orb_dwell[oid] = dwell
		var ratio: float = clampf(dwell / DWELL_LIMIT_SEC, 0.0, 1.0)
		if ratio > highest_ratio:
			highest_ratio = ratio
			worst_orb = orb

	# Clear dwell timers for orbs that left the danger zone
	var to_remove: Array = []
	for oid in _orb_dwell.keys():
		if not present_ids.has(oid):
			to_remove.append(oid)
	for oid in to_remove:
		_orb_dwell.erase(oid)

	_max_ratio = highest_ratio
	_offending_orb = worst_orb

	if _offending_orb != null:
		warning_updated.emit(_max_ratio, _offending_orb.global_position)
		if _max_ratio >= 0.22:
			_beep_accum += delta
			var interval: float = lerpf(0.45, 0.14, _max_ratio)
			if _beep_accum >= interval:
				_beep_accum = 0.0
				AudioManager.play_danger_beep(_max_ratio)
	else:
		_beep_accum = 0.0
		warning_updated.emit(0.0, Vector2.ZERO)

	queue_redraw()

	if _max_ratio >= 1.0:
		_triggered = true
		overflow_triggered.emit()


func _on_theme_changed(_theme_id: String, theme_data: Dictionary) -> void:
	_danger_color = theme_data["danger_color"]
	queue_redraw()


func _draw() -> void:
	var dash_len: float = 16.0
	var gap_len: float = 12.0
	var alpha: float = lerpf(0.55, 1.0, _max_ratio)
	var line_col: Color = _danger_color
	line_col.a = alpha
	var width: float = lerpf(3.0, 5.0, _max_ratio)

	var x: float = -LINE_HALF_WIDTH
	while x < LINE_HALF_WIDTH:
		var seg_end: float = minf(x + dash_len, LINE_HALF_WIDTH)
		draw_line(Vector2(x, 0.0), Vector2(seg_end, 0.0), line_col, width)
		x += dash_len + gap_len

	# Draw radial countdown ring around the offending orb in world space (converted to local)
	if _offending_orb != null and is_instance_valid(_offending_orb) and _max_ratio > 0.02:
		var local_pos: Vector2 = to_local(_offending_orb.global_position)
		var ring_r: float = _offending_orb.radius + 12.0
		var bg_ring := Color(_danger_color.r, _danger_color.g, _danger_color.b, 0.24)
		draw_arc(local_pos, ring_r, 0.0, TAU, 32, bg_ring, 5.0, true)
		draw_arc(local_pos, ring_r, -PI * 0.5, -PI * 0.5 + TAU * _max_ratio, 32, _danger_color, 5.5, true)
