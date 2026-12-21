class_name Orb
extends RigidBody2D

signal merge_requested(orb_a: Orb, orb_b: Orb, tier: int, midpoint: Vector2)
signal bomb_detonated(world_pos: Vector2, blast_radius: float, impulse: float)
signal ice_thawed(orb: Orb)
signal first_contact_made(orb: Orb)

@export var tier: int = 1
@export var hazard_type: int = OrbConfig.HazardType.NONE

var radius: float = 26.0
var is_merging: bool = false
var is_preview: bool = false
var has_made_first_contact: bool = false

# Hazard state
var magnet_active: bool = false
var magnet_time_left: float = 0.0
var ice_hits_remaining: int = 0
var _ice_hit_cooldown: float = 0.0
var _ice_recent_colliders: Dictionary = {}
var bomb_armed: bool = false
var bomb_fuse_left: float = 0.0
var _bomb_beep_accum: float = 0.0
var _bomb_detonated_flag: bool = false

# Visual juice
var _punch_scale: float = 1.0
var _shader_mat: ShaderMaterial = null
var _theme_data: Dictionary = {}
var _base_color: Color = Color("#38BDF8")
var _anim_time: float = 0.0

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visual: Node2D = $Visual
@onready var surface_rect: ColorRect = $Visual/SurfaceRect


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	body_entered.connect(_on_body_entered)
	ThemeManager.theme_changed.connect(_on_theme_changed)

	if surface_rect != null and surface_rect.material is ShaderMaterial:
		_shader_mat = surface_rect.material.duplicate() as ShaderMaterial
		surface_rect.material = _shader_mat
	if visual != null:
		visual.draw.connect(_draw_orb_details)

	configure(tier, hazard_type)


func configure(new_tier: int, new_hazard: int = OrbConfig.HazardType.NONE) -> void:
	tier = clampi(new_tier, OrbConfig.MIN_TIER, OrbConfig.MAX_TIER)
	hazard_type = new_hazard
	radius = OrbConfig.get_radius(tier)
	mass = OrbConfig.get_mass(tier)
	is_merging = false
	_bomb_detonated_flag = false

	# Update collision shape
	if collision_shape != null:
		var circle := CircleShape2D.new()
		circle.radius = radius
		collision_shape.shape = circle

	# Configure hazard-specific physics material
	var mat := PhysicsMaterial.new()
	if hazard_type == OrbConfig.HazardType.ICE:
		mat.friction = OrbConfig.ICE_FRICTION
		mat.bounce = OrbConfig.ICE_BOUNCE
		ice_hits_remaining = OrbConfig.ICE_HITS_TO_THAW
	else:
		mat.friction = OrbConfig.DEFAULT_FRICTION
		mat.bounce = OrbConfig.DEFAULT_BOUNCE
		ice_hits_remaining = 0
	physics_material_override = mat

	magnet_active = false
	magnet_time_left = 0.0
	bomb_armed = false
	bomb_fuse_left = 0.0
	_ice_hit_cooldown = 0.0
	_ice_recent_colliders.clear()

	# Scale surface shader quad
	if surface_rect != null:
		surface_rect.position = Vector2(-radius, -radius)
		surface_rect.size = Vector2(radius * 2.0, radius * 2.0)

	_apply_theme(ThemeManager.get_theme_data())


func set_preview_mode(enabled: bool) -> void:
	is_preview = enabled
	freeze = enabled
	if collision_shape != null:
		collision_shape.set_deferred("disabled", enabled)
	if enabled:
		gravity_scale = 0.0
	else:
		gravity_scale = 1.0


func trigger_scale_punch(peak: float = 1.22, duration: float = 0.14) -> void:
	_punch_scale = peak
	if visual != null:
		visual.scale = Vector2.ONE * peak
		var tw: Tween = create_tween()
		tw.tween_property(visual, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func can_merge() -> bool:
	if is_preview or is_merging:
		return false
	if hazard_type == OrbConfig.HazardType.ICE and ice_hits_remaining > 0:
		return false
	if hazard_type == OrbConfig.HazardType.BOMB:
		return false
	return true


func is_frozen_ice() -> bool:
	return hazard_type == OrbConfig.HazardType.ICE and ice_hits_remaining > 0


func thaw_ice(emit_fx: bool = true) -> bool:
	if not is_frozen_ice():
		return false
	ice_hits_remaining = 0
	hazard_type = OrbConfig.HazardType.NONE
	var mat := PhysicsMaterial.new()
	mat.friction = OrbConfig.DEFAULT_FRICTION
	mat.bounce = OrbConfig.DEFAULT_BOUNCE
	physics_material_override = mat
	_update_shader_uniforms()
	if visual != null:
		visual.queue_redraw()
	if emit_fx:
		AudioManager.play_ice_crack(true)
		AnalyticsManager.log_hazard_used("ice")
		ice_thawed.emit(self)
	return true


func _physics_process(delta: float) -> void:
	if is_preview:
		_anim_time += delta
		if visual != null:
			visual.queue_redraw()
		return

	_anim_time += delta

	if _ice_hit_cooldown > 0.0:
		_ice_hit_cooldown = maxf(0.0, _ice_hit_cooldown - delta)

	# Magnet radial pull to nearby same-tier orbs
	if magnet_active:
		magnet_time_left -= delta
		_apply_magnet_pull()
		if magnet_time_left <= 0.0:
			magnet_active = false
			hazard_type = OrbConfig.HazardType.NONE
			AnalyticsManager.log_hazard_used("magnet")
		if visual != null:
			visual.queue_redraw()

	# Bomb fuse countdown
	if bomb_armed and not _bomb_detonated_flag:
		bomb_fuse_left -= delta
		var progress: float = 1.0 - clampf(bomb_fuse_left / OrbConfig.BOMB_FUSE_DURATION, 0.0, 1.0)
		_bomb_beep_accum += delta
		var beep_interval: float = lerpf(0.32, 0.10, progress)
		if _bomb_beep_accum >= beep_interval and bomb_fuse_left > 0.0:
			_bomb_beep_accum = 0.0
			AudioManager.play_bomb_beep(progress)
		_update_shader_uniforms()
		if visual != null:
			visual.queue_redraw()
		if bomb_fuse_left <= 0.0:
			_bomb_detonated_flag = true
			bomb_armed = false
			AnalyticsManager.log_hazard_used("bomb")
			bomb_detonated.emit(global_position, OrbConfig.BOMB_BLAST_RADIUS, OrbConfig.BOMB_BLAST_IMPULSE)


func _apply_magnet_pull() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var r_sq: float = OrbConfig.MAGNET_RADIUS * OrbConfig.MAGNET_RADIUS
	for sibling in parent_node.get_children():
		if sibling == self or not (sibling is Orb):
			continue
		var other: Orb = sibling as Orb
		if other.is_preview or other.is_merging or other.tier != tier:
			continue
		var offset: Vector2 = global_position - other.global_position
		var dist_sq: float = offset.length_squared()
		if dist_sq > 1.0 and dist_sq <= r_sq:
			var dist: float = sqrt(dist_sq)
			var falloff: float = 1.0 - (dist / OrbConfig.MAGNET_RADIUS)
			var pull_vec: Vector2 = (offset / dist) * OrbConfig.MAGNET_PULL_FORCE * (0.4 + 0.6 * falloff) * other.mass
			other.apply_central_force(pull_vec)


func _on_body_entered(other: Node) -> void:
	if is_preview or is_merging:
		return

	if not has_made_first_contact:
		has_made_first_contact = true
		first_contact_made.emit(self)
		_activate_hazard_on_first_contact()

	# Track distinct collisions for Ice thawing
	if is_frozen_ice():
		_register_ice_collision(other.get_instance_id())

	if not (other is Orb):
		return

	var other_orb: Orb = other as Orb
	try_merge_with(other_orb)


func _activate_hazard_on_first_contact() -> void:
	match hazard_type:
		OrbConfig.HazardType.MAGNET:
			magnet_active = true
			magnet_time_left = OrbConfig.MAGNET_DURATION
			AudioManager.play_magnet()
		OrbConfig.HazardType.BOMB:
			bomb_armed = true
			bomb_fuse_left = OrbConfig.BOMB_FUSE_DURATION
			_bomb_beep_accum = 0.25


func _register_ice_collision(collider_id: int) -> void:
	if _ice_hit_cooldown > 0.0:
		return
	if _ice_recent_colliders.has(collider_id):
		return
	_ice_recent_colliders[collider_id] = true
	_ice_hit_cooldown = OrbConfig.ICE_HIT_COOLDOWN
	ice_hits_remaining -= 1
	if ice_hits_remaining <= 0:
		thaw_ice(true)
	else:
		AudioManager.play_ice_crack(false)
		if visual != null:
			visual.queue_redraw()


# Deterministic merge rule: only lower instance ID emits merge_requested; both marked is_merging immediately.
func try_merge_with(other_orb: Orb) -> bool:
	if is_merging or other_orb.is_merging:
		return false
	if not can_merge() or not other_orb.can_merge():
		return false
	if tier != other_orb.tier:
		return false
	if get_instance_id() < other_orb.get_instance_id():
		is_merging = true
		other_orb.is_merging = true
		var midpoint: Vector2 = (global_position + other_orb.global_position) * 0.5
		merge_requested.emit(self, other_orb, tier, midpoint)
		return true
	return false


func _on_theme_changed(_theme_id: String, theme_data: Dictionary) -> void:
	_apply_theme(theme_data)


func _apply_theme(theme_data: Dictionary) -> void:
	_theme_data = theme_data
	_base_color = ThemeManager.get_orb_color(tier, String(theme_data.get("id", "default")))
	_update_shader_uniforms()
	if visual != null:
		visual.queue_redraw()


func _update_shader_uniforms() -> void:
	if _shader_mat == null:
		return
	var col: Color = _base_color
	if hazard_type == OrbConfig.HazardType.BOMB:
		col = Color("#334155")
	_shader_mat.set_shader_parameter("base_color", col)
	_shader_mat.set_shader_parameter("gloss_strength", float(_theme_data.get("orb_gloss", 0.42)))
	_shader_mat.set_shader_parameter("rim_strength", float(_theme_data.get("orb_rim", 0.25)))
	_shader_mat.set_shader_parameter("glow_strength", float(_theme_data.get("orb_glow", 0.08)))
	var ice_amt: float = 0.0
	if is_frozen_ice():
		ice_amt = 1.0 if ice_hits_remaining >= 2 else 0.62
	_shader_mat.set_shader_parameter("ice_amount", ice_amt)
	var pulse: float = 0.0
	if bomb_armed:
		var prog: float = 1.0 - clampf(bomb_fuse_left / OrbConfig.BOMB_FUSE_DURATION, 0.0, 1.0)
		pulse = (0.5 + 0.5 * sin(_anim_time * lerpf(10.0, 32.0, prog))) * (0.4 + 0.6 * prog)
	_shader_mat.set_shader_parameter("pulse_amount", pulse)


func _draw_orb_details() -> void:
	# Subtle crisp outline so touching same-tier orbs stay readable
	var is_zen: bool = String(_theme_data.get("id", "default")) == "zen"
	var outline_col: Color = Color(0.08, 0.08, 0.1, 0.65) if is_zen else Color(1.0, 1.0, 1.0, 0.30)
	visual.draw_arc(Vector2.ZERO, radius - 1.5, 0.0, TAU, 36, outline_col, 2.5, true)

	# Draw hazard telegraphs OR inner tier glyph/expression
	match hazard_type:
		OrbConfig.HazardType.BOMB:
			_draw_bomb_overlay()
		OrbConfig.HazardType.MAGNET:
			_draw_tier_glyph()
			_draw_magnet_overlay()
		OrbConfig.HazardType.ICE:
			_draw_tier_glyph()
			_draw_ice_overlay()
		_:
			_draw_tier_glyph()


func _draw_tier_glyph() -> void:
	var glyph: String = OrbConfig.get_glyph(tier)
	var col: Color = Color(1.0, 1.0, 1.0, 0.78)
	if _base_color.get_luminance() > 0.72:
		col = Color(0.12, 0.16, 0.24, 0.72)
	var r: float = radius * 0.34

	match glyph:
		"dot":
			# Cute tiny eyes + dot smile
			visual.draw_circle(Vector2(-r * 0.65, -r * 0.15), maxf(2.2, radius * 0.08), col)
			visual.draw_circle(Vector2(r * 0.65, -r * 0.15), maxf(2.2, radius * 0.08), col)
			visual.draw_arc(Vector2(0.0, r * 0.15), r * 0.45, 0.2, PI - 0.2, 10, col, 2.0, true)
		"triangle":
			var pts := PackedVector2Array([
				Vector2(0.0, -r),
				Vector2(r * 0.9, r * 0.75),
				Vector2(-r * 0.9, r * 0.75),
				Vector2(0.0, -r),
			])
			visual.draw_polyline(pts, col, 2.5, true)
		"diamond":
			var pts := PackedVector2Array([
				Vector2(0.0, -r),
				Vector2(r, 0.0),
				Vector2(0.0, r),
				Vector2(-r, 0.0),
				Vector2(0.0, -r),
			])
			visual.draw_polyline(pts, col, 2.6, true)
		"hex":
			_draw_polygon_outline(6, r, col, 2.8)
		"star4":
			_draw_star_outline(4, r * 1.15, r * 0.45, col, 2.8)
		"star6":
			_draw_star_outline(6, r * 1.15, r * 0.52, col, 3.0)
		"rings":
			visual.draw_arc(Vector2.ZERO, r * 1.05, 0.0, TAU, 28, col, 3.0, true)
			visual.draw_arc(Vector2.ZERO, r * 0.55, 0.0, TAU, 24, col, 2.8, true)
		"crown":
			_draw_star_outline(8, r * 1.25, r * 0.65, col, 3.2)
			visual.draw_circle(Vector2.ZERO, r * 0.28, col)


func _draw_magnet_overlay() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_anim_time * 7.0)
	var ring_col := Color(0.98, 0.42, 0.92, 0.75 if magnet_active else 0.55)
	var outer_r: float = radius + 6.0 + pulse * (14.0 if magnet_active else 5.0)
	visual.draw_arc(Vector2.ZERO, outer_r, 0.0, TAU, 28, ring_col, 2.6, true)
	if magnet_active:
		var inner_r: float = lerpf(OrbConfig.MAGNET_RADIUS * 0.45, radius + 4.0, fmod(_anim_time * 1.8, 1.0))
		var fade_col := Color(0.98, 0.42, 0.92, 0.30)
		visual.draw_arc(Vector2.ZERO, inner_r, 0.0, TAU, 36, fade_col, 2.0, true)
	# Horseshoe U emblem at top
	visual.draw_arc(Vector2(0.0, -radius * 0.55), 8.0, PI, TAU, 12, Color("#F43F5E"), 3.2, true)
	visual.draw_line(Vector2(-8.0, -radius * 0.55), Vector2(-8.0, -radius * 0.55 + 7.0), Color("#E2E8F0"), 3.2)
	visual.draw_line(Vector2(8.0, -radius * 0.55), Vector2(8.0, -radius * 0.55 + 7.0), Color("#38BDF8"), 3.2)


func _draw_ice_overlay() -> void:
	if ice_hits_remaining <= 0:
		return
	var frost := Color(0.86, 0.97, 1.0, 0.88)
	_draw_polygon_outline(6, radius * 0.88, frost, 2.8)
	# Show crack lines after surviving 1 collision
	if ice_hits_remaining == 1:
		visual.draw_line(Vector2(-radius * 0.55, -radius * 0.4), Vector2(0.0, 0.0), Color.WHITE, 2.5)
		visual.draw_line(Vector2(0.0, 0.0), Vector2(radius * 0.45, radius * 0.55), Color.WHITE, 2.5)
		visual.draw_line(Vector2(0.0, 0.0), Vector2(radius * 0.5, -radius * 0.2), Color.WHITE, 2.0)


func _draw_bomb_overlay() -> void:
	# Fuse cap and spark
	visual.draw_rect(Rect2(-6.0, -radius - 6.0, 12.0, 9.0), Color("#94A3B8"), true)
	var spark_pos := Vector2(sin(_anim_time * 18.0) * 2.0, -radius - 11.0)
	visual.draw_circle(spark_pos, 5.0, Color("#FACC15"))
	visual.draw_circle(spark_pos, 2.6, Color.WHITE)

	# Danger exclamation or countdown arc
	if bomb_armed:
		var ratio: float = clampf(bomb_fuse_left / OrbConfig.BOMB_FUSE_DURATION, 0.0, 1.0)
		visual.draw_arc(Vector2.ZERO, radius + 7.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 28, Color("#FF3B47"), 4.5, true)
	else:
		visual.draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 18, Color(1.0, 0.45, 0.35, 0.55), 2.5, true)
	visual.draw_line(Vector2(0.0, -radius * 0.3), Vector2(0.0, radius * 0.14), Color("#FACC15"), 4.0)
	visual.draw_circle(Vector2(0.0, radius * 0.32), 3.0, Color("#FACC15"))


func _draw_polygon_outline(sides: int, r: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in range(sides + 1):
		var a: float = -PI * 0.5 + float(i % sides) * TAU / float(sides)
		pts.append(Vector2(cos(a) * r, sin(a) * r))
	visual.draw_polyline(pts, col, width, true)


func _draw_star_outline(points: int, outer_r: float, inner_r: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var total: int = points * 2
	for i in range(total + 1):
		var idx: int = i % total
		var rad: float = outer_r if idx % 2 == 0 else inner_r
		var a: float = -PI * 0.5 + float(idx) * TAU / float(total)
		pts.append(Vector2(cos(a) * rad, sin(a) * rad))
	visual.draw_polyline(pts, col, width, true)
