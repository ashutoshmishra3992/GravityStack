class_name MainController
extends Node2D

const ORB_SCENE: PackedScene = preload("res://scenes/Orb.tscn")
const DROP_SPAWN_Y: float = 268.0
const NEIGHBOR_THAW_RADIUS: float = 115.0

var _rng := RandomNumberGenerator.new()
var _held_orb: Orb = null
var _aim_x: float = 360.0
var _is_dragging: bool = false
var _drop_cooldown: float = 0.0
var _drops_until_hazard: int = 6

var _next_tier: int = 1
var _next_hazard: int = OrbConfig.HazardType.NONE

var _shake_intensity: float = 0.0
var _base_cam_offset: Vector2 = Vector2.ZERO
var _bg_mat: ShaderMaterial = null
var _touch_active_id: int = -1

@onready var bg_rect: ColorRect = $BackgroundLayer/BackgroundRect
@onready var world: Node2D = $World
@onready var container: TiltingContainer = $World/Container
@onready var danger_zone: DangerZone = $World/DangerZone
@onready var drop_guide: DropGuide = $World/DropGuide
@onready var orbs_parent: Node2D = $World/Orbs
@onready var fx_pool: FXPool = $World/FXPool
@onready var camera: Camera2D = $Camera2D

@onready var hud: HUDController = $UILayer/SafeArea/HUD
@onready var menu_overlay: MenuOverlay = $UILayer/SafeArea/MenuOverlay
@onready var pause_overlay: PauseOverlay = $UILayer/SafeArea/PauseOverlay
@onready var game_over_overlay: GameOverOverlay = $UILayer/SafeArea/GameOverOverlay
@onready var theme_shop_overlay: ThemeShopOverlay = $UILayer/SafeArea/ThemeShopOverlay
@onready var tutorial_coach: TutorialCoach = $UILayer/SafeArea/TutorialCoach
@onready var how_to_play_overlay: HowToPlayOverlay = $UILayer/SafeArea/HowToPlayOverlay

var _guide_return_state: int = GameState.State.MENU


func _ready() -> void:
	_rng.randomize()
	if bg_rect != null and bg_rect.material is ShaderMaterial:
		_bg_mat = bg_rect.material as ShaderMaterial
	if camera != null:
		_base_cam_offset = camera.offset

	# Wire container & danger zone
	danger_zone.position = Vector2(container.global_position.x, container.get_rim_world_y())
	danger_zone.overflow_triggered.connect(_on_overflow_triggered)
	drop_guide.max_end_y = container.global_position.y - 24.0

	# Wire global signals
	GameState.state_changed.connect(_on_state_changed)
	ThemeManager.theme_changed.connect(_on_theme_changed)

	# Wire HUD & overlays
	hud.pause_requested.connect(_on_pause_pressed)
	hud.mute_toggled.connect(_on_mute_toggled)
	hud.shake_requested.connect(_on_shake_pressed)
	hud.swap_requested.connect(_on_swap_pressed)

	menu_overlay.play_requested.connect(_start_run)
	menu_overlay.shop_requested.connect(func(): GameState.set_state(GameState.State.THEME_SHOP))
	menu_overlay.how_to_play_requested.connect(func(): _open_how_to_play(GameState.State.MENU))
	menu_overlay.remove_ads_requested.connect(_on_buy_remove_ads)

	pause_overlay.resume_requested.connect(func(): GameState.set_state(GameState.State.PLAYING))
	pause_overlay.restart_requested.connect(_start_run)
	pause_overlay.how_to_play_requested.connect(func(): _open_how_to_play(GameState.State.PAUSED))
	pause_overlay.menu_requested.connect(func(): GameState.set_state(GameState.State.MENU))

	game_over_overlay.second_chance_requested.connect(_on_second_chance_pressed)
	game_over_overlay.play_again_requested.connect(_start_run)
	game_over_overlay.menu_requested.connect(func(): GameState.set_state(GameState.State.MENU))

	theme_shop_overlay.closed.connect(_on_shop_closed)
	how_to_play_overlay.closed.connect(_on_how_to_play_closed)
	how_to_play_overlay.replay_requested.connect(_on_tutorial_replay_requested)

	_apply_bg_theme(ThemeManager.get_theme_data())
	_update_overlay_visibility(GameState.current_state)
	danger_zone.set_active(false)
	drop_guide.update_guide(_aim_x, DROP_SPAWN_Y, 26.0, false)


func _process(delta: float) -> void:
	# Update screen shake
	if _shake_intensity > 0.05:
		_shake_intensity = maxf(0.0, _shake_intensity - delta * 28.0)
		camera.offset = _base_cam_offset + Vector2(
			_rng.randf_range(-_shake_intensity, _shake_intensity),
			_rng.randf_range(-_shake_intensity, _shake_intensity)
		)
	elif camera.offset != _base_cam_offset:
		camera.offset = _base_cam_offset

	if GameState.current_state != GameState.State.PLAYING:
		return

	if _drop_cooldown > 0.0:
		_drop_cooldown = maxf(0.0, _drop_cooldown - delta)
		if _drop_cooldown == 0.0 and _held_orb == null:
			_spawn_held_orb()

	if _held_orb != null:
		var bounds: Vector2 = container.get_drop_x_bounds(_held_orb.radius)
		_aim_x = clampf(_aim_x, bounds.x, bounds.y)
		_held_orb.global_position = Vector2(_aim_x, DROP_SPAWN_Y)
		drop_guide.update_guide(_aim_x, DROP_SPAWN_Y, _held_orb.radius, true)
	else:
		drop_guide.update_guide(_aim_x, DROP_SPAWN_Y, 26.0, false)

	if tutorial_coach.current_step == TutorialCoach.Step.TILT:
		tutorial_coach.update_tilt(absf(container.get_tilt_degrees()))


func _unhandled_input(event: InputEvent) -> void:
	if GameState.current_state != GameState.State.PLAYING:
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			if _touch_active_id == -1:
				_touch_active_id = te.index
				_begin_aim(te.position)
		elif te.index == _touch_active_id:
			_touch_active_id = -1
			_release_drop(te.position)
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _touch_active_id:
			_update_aim(de.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_aim(mb.position)
			else:
				_release_drop(mb.position)
	elif event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		_update_aim(mm.position)


func _begin_aim(screen_pos: Vector2) -> void:
	var world_pos: Vector2 = _screen_to_world(screen_pos)
	# Ignore taps in the top HUD zone or bottom button zone
	if world_pos.y < 145.0 or world_pos.y > 1090.0:
		return
	_is_dragging = true
	tutorial_coach.on_drag_started()
	_update_aim(screen_pos)


func _update_aim(screen_pos: Vector2) -> void:
	var world_pos: Vector2 = _screen_to_world(screen_pos)
	var r: float = _held_orb.radius if _held_orb != null else 26.0
	var bounds: Vector2 = container.get_drop_x_bounds(r)
	_aim_x = clampf(world_pos.x, bounds.x, bounds.y)


func _release_drop(screen_pos: Vector2) -> void:
	if not _is_dragging:
		return
	_update_aim(screen_pos)
	_is_dragging = false
	if _held_orb == null or _drop_cooldown > 0.0:
		return
	_drop_held_orb()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


func _start_run() -> void:
	AudioManager.play_ui_tap()
	_clear_all_orbs()
	fx_pool.clear_all()
	container.reset_tilt()
	danger_zone.reset_timers()
	_aim_x = container.global_position.x
	_is_dragging = false
	_touch_active_id = -1
	_drop_cooldown = 0.0
	_drops_until_hazard = _rng.randi_range(OrbConfig.HAZARD_INTERVAL_MIN, OrbConfig.HAZARD_INTERVAL_MAX)

	var should_guide: bool = not GameState.tutorial_completed
	_roll_next_orb(false)
	if should_guide:
		# Seed a matching Tier 1 pair on first-time runs so players learn merging immediately.
		_next_tier = 1
		_next_hazard = OrbConfig.HazardType.NONE
	GameState.start_new_run()
	_spawn_held_orb()
	if should_guide:
		_next_tier = 1
		_next_hazard = OrbConfig.HazardType.NONE
		hud.set_next_orb(_next_tier, _next_hazard)
		tutorial_coach.begin()
	else:
		tutorial_coach.stop_inactive()
	hud.refresh()


func _clear_all_orbs() -> void:
	if _held_orb != null and is_instance_valid(_held_orb):
		_held_orb.queue_free()
		_held_orb = null
	for child in orbs_parent.get_children():
		child.queue_free()


func _roll_next_orb(allow_hazard: bool = true) -> void:
	_next_tier = OrbConfig.roll_spawn_tier(_rng)
	_next_hazard = OrbConfig.HazardType.NONE
	if allow_hazard and _drops_until_hazard <= 0:
		_next_hazard = OrbConfig.roll_hazard_type(_rng)
		_drops_until_hazard = _rng.randi_range(OrbConfig.HAZARD_INTERVAL_MIN, OrbConfig.HAZARD_INTERVAL_MAX)
		_maybe_show_hazard_tip(_next_hazard)
	hud.set_next_orb(_next_tier, _next_hazard)


func _maybe_show_hazard_tip(hazard_type: int) -> void:
	var h_name: String = OrbConfig.hazard_to_string(hazard_type)
	if not GameState.mark_hazard_seen(h_name):
		return
	match hazard_type:
		OrbConfig.HazardType.MAGNET:
			hud.show_toast("MAGNET: Pulls same-tier orbs for 2s!")
		OrbConfig.HazardType.ICE:
			hud.show_toast("ICE: Slippery! Crack twice to merge.")
		OrbConfig.HazardType.BOMB:
			hud.show_toast("BOMB: Blasts T1–2 orbs after 1.2s!")


func _spawn_held_orb() -> void:
	if _held_orb != null and is_instance_valid(_held_orb):
		return
	var orb: Orb = ORB_SCENE.instantiate() as Orb
	orbs_parent.add_child(orb)
	orb.configure(_next_tier, _next_hazard)
	orb.set_preview_mode(true)
	orb.merge_requested.connect(_on_orb_merge_requested)
	orb.bomb_detonated.connect(_on_bomb_detonated)
	orb.ice_thawed.connect(_on_ice_thawed)

	var bounds: Vector2 = container.get_drop_x_bounds(orb.radius)
	_aim_x = clampf(_aim_x, bounds.x, bounds.y)
	orb.global_position = Vector2(_aim_x, DROP_SPAWN_Y)
	_held_orb = orb

	_roll_next_orb(true)


func _drop_held_orb() -> void:
	var orb: Orb = _held_orb
	_held_orb = null
	orb.set_preview_mode(false)
	orb.linear_velocity = Vector2(0.0, 60.0)
	_drop_cooldown = OrbConfig.DROP_COOLDOWN
	GameState.drops_count += 1
	_drops_until_hazard -= 1
	tutorial_coach.on_orb_dropped(GameState.drops_count)
	AudioManager.play_drop()
	AudioManager.vibrate_light()


func _on_orb_merge_requested(orb_a: Orb, orb_b: Orb, tier: int, midpoint: Vector2) -> void:
	call_deferred("_resolve_merge", orb_a, orb_b, tier, midpoint)


func _resolve_merge(orb_a: Orb, orb_b: Orb, tier: int, midpoint: Vector2) -> void:
	if not is_instance_valid(orb_a) or not is_instance_valid(orb_b):
		return
	orb_a.queue_free()
	orb_b.queue_free()

	# Thaw any nearby frozen Ice orbs from neighbor merge shockwave
	_thaw_nearby_ice_orbs(midpoint, NEIGHBOR_THAW_RADIUS)

	if tier >= OrbConfig.MAX_TIER:
		# Merging two Tier 8 orbs clears both with a massive score bonus
		var result: Dictionary = GameState.register_merge(tier)
		GameState.add_score(OrbConfig.TIER_8_CLEAR_BONUS)
		var total_pts: int = int(result["points"]) + OrbConfig.TIER_8_CLEAR_BONUS
		fx_pool.spawn_burst(midpoint, ThemeManager.get_orb_color(tier), 28, 1.7)
		fx_pool.spawn_score_popup(midpoint, "+%d!" % total_pts, Color("#FACC15"))
		_add_screen_shake(12.0)
		AudioManager.play_tier8_clear()
		AudioManager.vibrate_medium()
		return

	var next_tier: int = tier + 1
	var merged: Orb = ORB_SCENE.instantiate() as Orb
	orbs_parent.add_child(merged)
	merged.configure(next_tier, OrbConfig.HazardType.NONE)
	merged.has_made_first_contact = true
	merged.global_position = midpoint
	merged.trigger_scale_punch(1.26, 0.14)
	merged.merge_requested.connect(_on_orb_merge_requested)
	merged.bomb_detonated.connect(_on_bomb_detonated)
	merged.ice_thawed.connect(_on_ice_thawed)

	var merge_res: Dictionary = GameState.register_merge(next_tier)
	var pts: int = int(merge_res["points"])
	var combo: int = int(merge_res["combo_count"])
	var col: Color = ThemeManager.get_orb_color(next_tier)

	fx_pool.spawn_burst(midpoint, col, 14 if next_tier < 4 else 22, 0.9 + float(next_tier) * 0.12)
	var label_txt: String = "+%d" % pts if combo < 2 else "+%d x%d" % [pts, combo]
	fx_pool.spawn_score_popup(midpoint, label_txt, col.lightened(0.25))

	AudioManager.play_merge(next_tier, combo)
	tutorial_coach.on_merge_completed()
	if next_tier >= 4:
		_add_screen_shake(minf(10.0, 3.0 + float(next_tier - 3) * 1.4))
		AudioManager.vibrate_medium()


func _on_bomb_detonated(world_pos: Vector2, blast_radius: float, impulse: float) -> void:
	call_deferred("_resolve_bomb_explosion", world_pos, blast_radius, impulse)


func _resolve_bomb_explosion(world_pos: Vector2, blast_radius: float, impulse: float) -> void:
	var r_sq: float = blast_radius * blast_radius
	var to_destroy: Array[Orb] = []

	for child in orbs_parent.get_children():
		if not (child is Orb):
			continue
		var orb: Orb = child as Orb
		if orb.is_preview or orb.is_merging:
			continue
		var offset: Vector2 = orb.global_position - world_pos
		var dist_sq: float = offset.length_squared()
		if dist_sq <= r_sq:
			if orb.is_frozen_ice():
				orb.thaw_ice(true)
			if orb.tier <= OrbConfig.BOMB_DESTROY_MAX_TIER or orb.hazard_type == OrbConfig.HazardType.BOMB:
				to_destroy.append(orb)
			else:
				var dist: float = maxf(12.0, sqrt(dist_sq))
				var falloff: float = 1.0 - (dist / blast_radius)
				orb.apply_central_impulse((offset / dist) * impulse * (0.45 + 0.55 * falloff) * orb.mass * 0.38)

	for orb in to_destroy:
		if is_instance_valid(orb):
			orb.is_merging = true
			fx_pool.spawn_burst(orb.global_position, ThemeManager.get_orb_color(orb.tier), 10, 0.85)
			orb.queue_free()

	fx_pool.spawn_burst(world_pos, Color("#FB923C"), 26, 1.55)
	_add_screen_shake(11.0)
	AudioManager.play_bomb_explode()
	AudioManager.vibrate_medium()


func _thaw_nearby_ice_orbs(origin: Vector2, radius: float) -> void:
	var r_sq: float = radius * radius
	for child in orbs_parent.get_children():
		if not (child is Orb):
			continue
		var orb: Orb = child as Orb
		if orb.is_frozen_ice() and orb.global_position.distance_squared_to(origin) <= r_sq:
			orb.thaw_ice(true)


func _on_ice_thawed(orb: Orb) -> void:
	if is_instance_valid(orb):
		fx_pool.spawn_burst(orb.global_position, Color("#BAE6FD"), 12, 0.85)


func _on_overflow_triggered() -> void:
	if GameState.current_state != GameState.State.PLAYING:
		return
	AudioManager.play_game_over()
	AudioManager.vibrate_medium()
	GameState.finish_run(container.get_tilt_degrees())
	AdManager.maybe_show_interstitial_on_game_over()
	game_over_overlay.populate()


func _on_second_chance_pressed() -> void:
	AdManager.show_rewarded("second_chance", _execute_second_chance, func(_reason: String):
		game_over_overlay.show_status("Ad unavailable offline")
	)


func _execute_second_chance() -> void:
	# Clear top 25% of settled orbs (lowest Y = highest position)
	var active_orbs: Array[Orb] = []
	for child in orbs_parent.get_children():
		if child is Orb:
			var orb: Orb = child as Orb
			if not orb.is_preview and not orb.is_merging:
				active_orbs.append(orb)

	active_orbs.sort_custom(func(a: Orb, b: Orb) -> bool:
		return a.global_position.y < b.global_position.y
	)
	var clear_count: int = maxi(1, int(ceil(float(active_orbs.size()) * 0.25)))
	for i in range(mini(clear_count, active_orbs.size())):
		var orb: Orb = active_orbs[i]
		fx_pool.spawn_burst(orb.global_position, ThemeManager.get_orb_color(orb.tier), 12, 1.0)
		orb.queue_free()

	container.reset_tilt()
	danger_zone.reset_timers()
	GameState.resume_after_second_chance()
	hud.refresh()


func _on_shake_pressed() -> void:
	if GameState.current_state != GameState.State.PLAYING:
		return
	if GameState.free_shake_available:
		GameState.free_shake_available = false
		_execute_shake()
		hud.refresh()
	else:
		AdManager.show_rewarded("shake", _execute_shake, func(_reason: String):
			hud.show_toast("Ad unavailable offline")
		)


func _execute_shake() -> void:
	container.apply_shake_rebalance()
	for child in orbs_parent.get_children():
		if child is Orb:
			var orb: Orb = child as Orb
			if not orb.is_preview and not orb.is_merging:
				var nudge := Vector2(_rng.randf_range(-90.0, 90.0), -180.0) * orb.mass * 0.65
				orb.apply_central_impulse(nudge)
	AudioManager.play_shake()
	AudioManager.vibrate_light()
	_add_screen_shake(6.5)


func _on_swap_pressed() -> void:
	if GameState.current_state != GameState.State.PLAYING or _held_orb == null:
		return
	AdManager.show_rewarded("swap", _execute_swap, func(_reason: String):
		hud.show_toast("Ad unavailable offline")
	)


func _execute_swap() -> void:
	if _held_orb == null:
		return
	var cur_tier: int = _held_orb.tier
	var cur_hazard: int = _held_orb.hazard_type
	_held_orb.configure(_next_tier, _next_hazard)
	_next_tier = cur_tier
	_next_hazard = cur_hazard
	hud.set_next_orb(_next_tier, _next_hazard)
	AudioManager.play_ui_tap()


func _on_pause_pressed() -> void:
	if GameState.current_state == GameState.State.PLAYING:
		AudioManager.play_ui_tap()
		GameState.set_state(GameState.State.PAUSED)


func _on_mute_toggled() -> void:
	GameState.set_audio_muted(not GameState.audio_muted)
	hud.refresh()


func _on_buy_remove_ads() -> void:
	AudioManager.play_ui_tap()
	BillingManager.purchase(BillingManager.SKU_REMOVE_ADS)


func _on_shop_closed() -> void:
	if GameState.previous_state == GameState.State.PLAYING or GameState.previous_state == GameState.State.PAUSED:
		GameState.set_state(GameState.previous_state)
	else:
		GameState.set_state(GameState.State.MENU)


func _open_how_to_play(return_state: int) -> void:
	_guide_return_state = return_state
	menu_overlay.visible = false
	pause_overlay.visible = false
	how_to_play_overlay.open_guide()


func _on_how_to_play_closed() -> void:
	_update_overlay_visibility(_guide_return_state)


func _on_tutorial_replay_requested() -> void:
	if _guide_return_state == GameState.State.PAUSED:
		GameState.set_state(GameState.State.PLAYING)
		tutorial_coach.begin()
	else:
		_start_run()


func _on_state_changed(_old_state: int, new_state: int) -> void:
	_update_overlay_visibility(new_state)
	var is_playing: bool = new_state == GameState.State.PLAYING
	get_tree().paused = new_state == GameState.State.PAUSED
	danger_zone.set_active(is_playing)
	if not is_playing:
		drop_guide.update_guide(_aim_x, DROP_SPAWN_Y, 26.0, false)


func _update_overlay_visibility(state: int) -> void:
	hud.visible = (state == GameState.State.PLAYING or state == GameState.State.PAUSED)
	menu_overlay.visible = (state == GameState.State.MENU)
	pause_overlay.visible = (state == GameState.State.PAUSED)
	game_over_overlay.visible = (state == GameState.State.GAME_OVER)
	theme_shop_overlay.visible = (state == GameState.State.THEME_SHOP)
	tutorial_coach.visible = (state == GameState.State.PLAYING and tutorial_coach.current_step != TutorialCoach.Step.INACTIVE)
	how_to_play_overlay.visible = false
	if state == GameState.State.MENU:
		menu_overlay.refresh()
	elif state == GameState.State.PAUSED:
		pause_overlay.refresh()
	elif state == GameState.State.THEME_SHOP:
		theme_shop_overlay.refresh()


func _on_theme_changed(_theme_id: String, theme_data: Dictionary) -> void:
	_apply_bg_theme(theme_data)


func _apply_bg_theme(theme_data: Dictionary) -> void:
	if _bg_mat == null:
		return
	_bg_mat.set_shader_parameter("color_top", theme_data["bg_top"])
	_bg_mat.set_shader_parameter("color_bottom", theme_data["bg_bottom"])
	_bg_mat.set_shader_parameter("accent_color", theme_data["bg_accent"])
	_bg_mat.set_shader_parameter("pattern_mode", int(theme_data["pattern_mode"]))
	_bg_mat.set_shader_parameter("pattern_alpha", float(theme_data["pattern_alpha"]))


func _add_screen_shake(amount: float) -> void:
	_shake_intensity = maxf(_shake_intensity, amount)
