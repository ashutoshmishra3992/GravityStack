extends SceneTree

# Headless verification suite for Gravity Stack.
# Run with:
#   godot_console.exe --headless --path C:\Projects\GravityStack --script res://tests/test_runner.gd

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Gravity Stack Headless Test Suite ===")
	call_deferred("_run_all")


func _run_all() -> void:
	_test_orb_config_invariants()
	_test_save_round_trip()
	_test_ad_interstitial_rules()
	_test_theme_manager()
	_test_scene_instantiation()
	await _test_deterministic_merge_and_hazards()
	await _test_container_tilt_clamp()
	await _test_main_gameplay_flow()
	await _test_tutorial_system()
	await process_frame
	await process_frame

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] ", label)
	else:
		_failed += 1
		printerr("[FAIL] ", label)


func _test_orb_config_invariants() -> void:
	var expected_scores: Array[int] = [2, 4, 8, 16, 32, 64, 128, 256]
	var prev_r: float = 0.0
	var prev_m: float = 0.0
	var weight_sum: float = 0.0
	for tier in range(1, 9):
		var r: float = OrbConfig.get_radius(tier)
		var m: float = OrbConfig.get_mass(tier)
		var s: int = OrbConfig.get_score(tier)
		var w: float = float(OrbConfig.get_tier_data(tier)["drop_weight"])
		_assert(r > prev_r, "Tier %d radius strictly increases (%.1f > %.1f)" % [tier, r, prev_r])
		_assert(m > prev_m, "Tier %d mass strictly increases (%.2f > %.2f)" % [tier, m, prev_m])
		if tier >= 2:
			_assert((m / prev_m) > (r / prev_r), "Tier %d mass grows steeper than radius" % tier)
		_assert(s == expected_scores[tier - 1], "Tier %d score == %d" % [tier, expected_scores[tier - 1]])
		if tier <= OrbConfig.MAX_SPAWN_TIER:
			weight_sum += w
		else:
			_assert(w == 0.0, "Tier %d is merge-only (drop_weight == 0)" % tier)
		prev_r = r
		prev_m = m
	_assert(absf(weight_sum - 1.0) < 0.001, "Drop weights sum to 1.0 (got %.3f)" % weight_sum)


func _test_save_round_trip() -> void:
	var gs: Node = root.get_node("GameState")
	var test_path: String = "user://test_save_verify.json"
	gs.high_score = 1234
	var themes: Array[String] = ["default", "neon"]
	gs.unlocked_themes = themes
	gs.active_theme = "neon"
	gs.ads_removed = true
	gs.audio_muted = true
	gs.haptics_enabled = false
	gs.total_runs_completed = 7
	gs.last_interstitial_unix = 55555
	gs.tutorial_completed = true
	var hazards: Array[String] = ["magnet", "ice"]
	gs.seen_hazards = hazards
	_assert(gs.save_game(test_path), "save_game writes test json cleanly")

	# Reset & reload
	gs.apply_save_dict({})
	_assert(gs.high_score == 0 and not gs.ads_removed and not gs.tutorial_completed, "apply_save_dict resets defaults")

	gs.load_save(test_path)
	_assert(gs.high_score == 1234, "Save round-trip preserves high_score")
	_assert(gs.active_theme == "neon", "Save round-trip preserves active_theme")
	_assert(gs.is_theme_unlocked("neon") and not gs.is_theme_unlocked("zen"), "Save round-trip preserves unlocked_themes")
	_assert(gs.ads_removed == true, "Save round-trip preserves ads_removed")
	_assert(gs.audio_muted == true and gs.haptics_enabled == false, "Save round-trip preserves audio/haptics toggles")
	_assert(gs.total_runs_completed == 7, "Save round-trip preserves total_runs_completed")
	_assert(gs.tutorial_completed == true, "Save round-trip preserves tutorial_completed")
	_assert(gs.seen_hazards.has("magnet") and gs.seen_hazards.has("ice"), "Save round-trip preserves seen_hazards")

	# Clean up test file and restore defaults
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	gs.apply_save_dict({})


func _test_ad_interstitial_rules() -> void:
	var ad: Node = root.get_node("AdManager")
	var now_t: int = 10000
	_assert(not ad.should_show_interstitial(false, 0, 0, now_t), "Interstitial blocked on run 0")
	_assert(not ad.should_show_interstitial(false, 1, 0, now_t), "Interstitial blocked on run 1")
	_assert(ad.should_show_interstitial(false, 2, 0, now_t), "Interstitial allowed on run 2+ when never shown")
	_assert(not ad.should_show_interstitial(false, 5, now_t - 100, now_t), "Interstitial blocked inside 150s cooldown")
	_assert(ad.should_show_interstitial(false, 5, now_t - 150, now_t), "Interstitial allowed at exact 150s cooldown")
	_assert(not ad.should_show_interstitial(true, 10, 0, now_t), "Interstitial permanently blocked when ads_removed=true")


func _test_theme_manager() -> void:
	var tm: Node = root.get_node("ThemeManager")
	for id in ["default", "neon", "zen", "candy"]:
		var data: Dictionary = tm.get_theme_data(id)
		var colors: Array = data["orb_colors"]
		_assert(colors.size() == 8, "Theme '%s' defines all 8 tier colors" % id)
		_assert(float(data["sfx_pitch_scale"]) > 0.5, "Theme '%s' defines valid SFX pitch scale" % id)


func _test_scene_instantiation() -> void:
	var scene_paths: Array[String] = [
		"res://scenes/Container.tscn",
		"res://scenes/Orb.tscn",
		"res://scenes/DangerZone.tscn",
		"res://scenes/ui/HUD.tscn",
		"res://scenes/ui/MenuOverlay.tscn",
		"res://scenes/ui/PauseOverlay.tscn",
		"res://scenes/ui/GameOverOverlay.tscn",
		"res://scenes/ui/ThemeShopOverlay.tscn",
		"res://scenes/ui/HowToPlayOverlay.tscn",
		"res://scenes/Main.tscn",
	]
	for path in scene_paths:
		var packed: PackedScene = load(path) as PackedScene
		_assert(packed != null, "Scene loads: " + path)
		if packed != null:
			var inst: Node = packed.instantiate()
			_assert(inst != null, "Scene instantiates: " + path)
			inst.free()


func _test_deterministic_merge_and_hazards() -> void:
	var orb_scene: PackedScene = load("res://scenes/Orb.tscn") as PackedScene
	var holder := Node2D.new()
	root.add_child(holder)

	var orb_a = orb_scene.instantiate()
	var orb_b = orb_scene.instantiate()
	var orb_c = orb_scene.instantiate()
	holder.add_child(orb_a)
	holder.add_child(orb_b)
	holder.add_child(orb_c)
	orb_a.configure(2, OrbConfig.HazardType.NONE)
	orb_b.configure(2, OrbConfig.HazardType.NONE)
	orb_c.configure(2, OrbConfig.HazardType.NONE)

	var merge_events: Array[int] = []
	var on_merge := func(_a, _b, tier: int, _mid: Vector2):
		merge_events.append(tier)
	orb_a.merge_requested.connect(on_merge)
	orb_b.merge_requested.connect(on_merge)
	orb_c.merge_requested.connect(on_merge)

	# Simulate simultaneous symmetric collision between A & B, plus a 3rd orb C colliding with both
	orb_a.try_merge_with(orb_b)
	orb_b.try_merge_with(orb_a)
	orb_a.try_merge_with(orb_c)
	orb_c.try_merge_with(orb_b)
	_assert(merge_events.size() == 1, "Simultaneous 3-orb same-tick collision emits exactly 1 merge (got %d)" % merge_events.size())

	# Test Ice orb blocking merge until thawed
	var ice_orb = orb_scene.instantiate()
	holder.add_child(ice_orb)
	ice_orb.configure(1, OrbConfig.HazardType.ICE)
	_assert(not ice_orb.can_merge(), "Frozen Ice orb cannot merge initially")
	ice_orb._register_ice_collision(1001)
	_assert(ice_orb.is_frozen_ice() and ice_orb.ice_hits_remaining == 1, "Ice orb survives 1st collision")
	ice_orb._ice_hit_cooldown = 0.0
	ice_orb._register_ice_collision(1002)
	_assert(not ice_orb.is_frozen_ice() and ice_orb.can_merge(), "Ice orb thaws after 2 distinct collisions")

	holder.queue_free()
	await process_frame


func _test_container_tilt_clamp() -> void:
	var cont_scene: PackedScene = load("res://scenes/Container.tscn") as PackedScene
	var cont = cont_scene.instantiate()
	cont.position = Vector2(360, 1020)
	root.add_child(cont)

	# Force extreme rotation beyond +18 deg and step physics to verify clamping
	PhysicsServer2D.body_set_state(
		cont.bucket_body.get_rid(),
		PhysicsServer2D.BODY_STATE_TRANSFORM,
		Transform2D(deg_to_rad(45.0), cont.global_position)
	)
	for i in range(6):
		await physics_frame

	var clamped_deg: float = cont.get_tilt_degrees()
	_assert(clamped_deg <= 18.1 and clamped_deg >= -18.1, "Container clamps rotation within +/-18 deg (got %.2f)" % clamped_deg)

	# Step more frames with no orbs to verify spring pulls bucket back toward 0 deg
	for i in range(30):
		await physics_frame
	var settled_deg: float = cont.get_tilt_degrees()
	_assert(absf(settled_deg) < absf(clamped_deg), "Restoring spring pulls empty bucket toward 0 deg (%.2f -> %.2f)" % [clamped_deg, settled_deg])

	cont.queue_free()
	await process_frame


func _test_main_gameplay_flow() -> void:
	var gs: Node = root.get_node("GameState")
	var an: Node = root.get_node("AnalyticsManager")
	var bm: Node = root.get_node("BillingManager")
	an.clear_recent_events()

	var main_scene: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame

	main._start_run()
	await process_frame
	_assert(gs.current_state == gs.State.PLAYING, "Main._start_run enters PLAYING state")
	_assert(main._held_orb != null, "Main spawns active held orb on run start")

	# Verify drop works and starts cooldown
	main._drop_held_orb()
	_assert(main._held_orb == null and main._drop_cooldown > 0.0, "Dropping orb triggers cooldown")

	# Verify bundle purchase unlocks all paid themes
	bm.purchase(bm.SKU_THEME_BUNDLE)
	_assert(gs.is_theme_unlocked("neon") and gs.is_theme_unlocked("zen") and gs.is_theme_unlocked("candy"), "Bundle SKU unlocks all 3 paid themes")

	# Verify analytics logged game_start and iap_purchased
	var event_names: Array[String] = []
	for entry in an.get_recent_events():
		event_names.append(String(entry["event"]))
	_assert(event_names.has("game_start"), "Analytics recorded game_start")
	_assert(event_names.has("iap_purchased"), "Analytics recorded iap_purchased")

	main.queue_free()
	await process_frame


func _test_tutorial_system() -> void:
	var gs: Node = root.get_node("GameState")
	gs.apply_save_dict({})

	# Hazard seen deduplication
	_assert(gs.mark_hazard_seen("bomb"), "mark_hazard_seen returns true on first bomb sighting")
	_assert(not gs.mark_hazard_seen("bomb"), "mark_hazard_seen returns false on duplicate bomb sighting")
	_assert(not gs.mark_hazard_seen("none"), "mark_hazard_seen ignores 'none'")

	# Legacy save JSON migration (no tutorial keys)
	gs.apply_save_dict({"high_score": 42})
	_assert(not gs.tutorial_completed and gs.seen_hazards.is_empty(), "Legacy save migrates tutorial fields cleanly")

	# HowToPlayOverlay cycles all 4 pages
	var htp_scene: PackedScene = load("res://scenes/ui/HowToPlayOverlay.tscn") as PackedScene
	var htp = htp_scene.instantiate()
	root.add_child(htp)
	htp.open_guide()
	_assert(htp.current_page == 0 and htp.visible, "HowToPlayOverlay opens on page 0")
	for expected_page in [1, 2, 3]:
		htp._on_next_pressed()
		_assert(htp.current_page == expected_page, "HowToPlayOverlay advances to page %d" % expected_page)
	htp._on_next_pressed()
	_assert(not htp.visible, "HowToPlayOverlay closes after DONE on final page")
	htp.queue_free()

	# First-run assisted Tier 1 pair + interactive coaching progression
	var main_scene: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	var main = main_scene.instantiate()
	root.add_child(main)
	await process_frame

	main._start_run()
	await process_frame
	var coach = main.tutorial_coach
	_assert(coach.visible and coach.current_step == coach.Step.DROP, "First run begins coaching at Step.DROP")
	_assert(main._held_orb != null and main._held_orb.tier == 1 and main._next_tier == 1, "First run seeds matching Tier 1 pair")

	coach.on_orb_dropped(1)
	_assert(coach.current_step == coach.Step.MERGE, "Dropping first orb advances to Step.MERGE")
	coach.on_merge_completed()
	_assert(coach.current_step == coach.Step.TILT, "First merge advances to Step.TILT")
	coach.update_tilt(5.0)
	_assert(coach.current_step == coach.Step.OVERFLOW, "Bucket tilt >= 3 deg advances to Step.OVERFLOW")
	coach._on_action_pressed()
	_assert(not coach.visible and gs.tutorial_completed, "GOT IT completes tutorial and persists flag")

	# Verify Skip also completes cleanly
	gs.reset_tutorial()
	coach.begin()
	coach.skip()
	_assert(not coach.visible and gs.tutorial_completed, "SKIP hides coach and marks tutorial completed")

	# Restore clean state
	gs.apply_save_dict({})
	main.queue_free()
	await process_frame
