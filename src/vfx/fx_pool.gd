class_name FXPool
extends Node2D

# Hard-capped pools keep particle bursts and score popups stable at 60 FPS on mid-range Android.
const MAX_BURSTS: int = 12
const MAX_POPUPS: int = 16

var _bursts: Array[Dictionary] = []
var _popups: Array[Label] = []
var _popup_idx: int = 0


func _ready() -> void:
	z_index = 15
	for i in range(MAX_POPUPS):
		var lbl := Label.new()
		lbl.visible = false
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 28)
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 0.9))
		lbl.add_theme_constant_override("outline_size", 5)
		add_child(lbl)
		_popups.append(lbl)


func spawn_burst(world_pos: Vector2, color: Color, count: int = 14, radius_scale: float = 1.0) -> void:
	if _bursts.size() >= MAX_BURSTS:
		_bursts.pop_front()
	var particles: Array[Dictionary] = []
	for i in range(count):
		var angle: float = randf() * TAU
		var speed: float = randf_range(95.0, 280.0) * radius_scale
		particles.append({
			"pos": to_local(world_pos),
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"r": randf_range(4.0, 9.0) * clampf(radius_scale, 0.8, 1.8),
		})
	_bursts.append({
		"color": color,
		"life": 0.48,
		"max_life": 0.48,
		"particles": particles,
	})


func spawn_score_popup(world_pos: Vector2, text: String, color: Color) -> void:
	var lbl: Label = _popups[_popup_idx]
	_popup_idx = (_popup_idx + 1) % MAX_POPUPS
	lbl.text = text
	lbl.modulate = color
	lbl.modulate.a = 1.0
	lbl.visible = true
	lbl.scale = Vector2(0.7, 0.7)
	lbl.position = to_local(world_pos) - Vector2(60.0, 20.0)
	lbl.size = Vector2(120.0, 40.0)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 68.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65).set_delay(0.15)
	tw.chain().tween_callback(func(): lbl.visible = false)


func clear_all() -> void:
	_bursts.clear()
	for lbl in _popups:
		lbl.visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if _bursts.is_empty():
		return
	var kept: Array[Dictionary] = []
	for burst in _bursts:
		var life: float = float(burst["life"]) - delta
		if life <= 0.0:
			continue
		burst["life"] = life
		for p in burst["particles"]:
			var vel: Vector2 = p["vel"]
			vel.y += 420.0 * delta
			p["vel"] = vel
			p["pos"] = Vector2(p["pos"]) + vel * delta
		kept.append(burst)
	_bursts = kept
	queue_redraw()


func _draw() -> void:
	for burst in _bursts:
		var ratio: float = clampf(float(burst["life"]) / float(burst["max_life"]), 0.0, 1.0)
		var col: Color = burst["color"]
		col.a = ratio
		for p in burst["particles"]:
			draw_circle(p["pos"], float(p["r"]) * (0.4 + 0.6 * ratio), col)
