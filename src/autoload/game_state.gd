extends Node

enum State {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER,
	THEME_SHOP,
}

signal state_changed(old_state: int, new_state: int)
signal score_changed(score: int, high_score: int)
signal save_updated()
signal combo_changed(combo_count: int)

const SAVE_PATH: String = "user://save.json"
const SAVE_TEMP_PATH: String = "user://save.json.tmp"
const SAVE_VERSION: int = 1
const COMBO_WINDOW_SEC: float = 1.6

var current_state: int = State.MENU
var previous_state: int = State.MENU

# Persisted data
var high_score: int = 0
var unlocked_themes: Array[String] = ["default"]
var active_theme: String = "default"
var ads_removed: bool = false
var audio_muted: bool = false
var haptics_enabled: bool = true
var total_runs_completed: int = 0
var last_interstitial_unix: int = 0
var tutorial_completed: bool = false
var seen_hazards: Array[String] = []

# Current run telemetry
var score: int = 0
var is_new_best: bool = false
var max_tier_reached: int = 1
var drops_count: int = 0
var run_start_time_sec: float = 0.0
var free_shake_available: bool = true
var second_chance_used: bool = false
var combo_count: int = 0
var combo_timer: float = 0.0


func _ready() -> void:
	load_save()


func _process(delta: float) -> void:
	if current_state == State.PLAYING and combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer == 0.0 and combo_count > 0:
			combo_count = 0
			combo_changed.emit(combo_count)


func set_state(new_state: int) -> void:
	if new_state == current_state:
		return
	var old_state: int = current_state
	previous_state = old_state
	current_state = new_state
	state_changed.emit(old_state, new_state)


func start_new_run() -> void:
	score = 0
	is_new_best = false
	max_tier_reached = 1
	drops_count = 0
	run_start_time_sec = Time.get_ticks_msec() / 1000.0
	free_shake_available = true
	second_chance_used = false
	combo_count = 0
	combo_timer = 0.0
	score_changed.emit(score, high_score)
	combo_changed.emit(combo_count)
	set_state(State.PLAYING)
	AnalyticsManager.log_game_start(active_theme, total_runs_completed + 1)


func resume_after_second_chance() -> void:
	second_chance_used = true
	combo_count = 0
	combo_timer = 0.0
	set_state(State.PLAYING)


func add_score(points: int) -> void:
	if points <= 0:
		return
	score += points
	if score > high_score:
		high_score = score
		is_new_best = true
	score_changed.emit(score, high_score)


func register_merge(resulting_tier: int) -> Dictionary:
	combo_count += 1
	combo_timer = COMBO_WINDOW_SEC
	var is_combo: bool = combo_count >= 2
	if resulting_tier > max_tier_reached:
		max_tier_reached = resulting_tier
	var base_points: int = OrbConfig.get_score(resulting_tier)
	var combo_bonus: int = 0
	if is_combo:
		combo_bonus = int(round(base_points * 0.25 * minf(float(combo_count - 1), 6.0)))
	add_score(base_points + combo_bonus)
	combo_changed.emit(combo_count)
	AnalyticsManager.log_merge_tier(resulting_tier, is_combo)
	return {
		"points": base_points + combo_bonus,
		"combo_count": combo_count,
		"is_combo": is_combo,
	}


func get_run_duration_sec() -> float:
	return maxf(0.0, (Time.get_ticks_msec() / 1000.0) - run_start_time_sec)


func finish_run(tilt_angle_deg: float) -> void:
	total_runs_completed += 1
	if score > high_score:
		high_score = score
		is_new_best = true
	save_game()
	set_state(State.GAME_OVER)
	AnalyticsManager.log_game_over(score, max_tier_reached, tilt_angle_deg, get_run_duration_sec())


func is_theme_unlocked(theme_id: String) -> bool:
	return theme_id == "default" or unlocked_themes.has(theme_id)


func unlock_theme(theme_id: String) -> void:
	if not unlocked_themes.has(theme_id):
		unlocked_themes.append(theme_id)
	save_game()
	save_updated.emit()


func set_active_theme(theme_id: String) -> bool:
	if not is_theme_unlocked(theme_id):
		return false
	active_theme = theme_id
	ThemeManager.apply_theme(theme_id)
	save_game()
	save_updated.emit()
	return true


func set_ads_removed(removed: bool) -> void:
	ads_removed = removed
	save_game()
	save_updated.emit()


func set_audio_muted(muted: bool) -> void:
	audio_muted = muted
	AudioManager.set_muted(muted)
	save_game()
	save_updated.emit()


func set_haptics_enabled(enabled: bool) -> void:
	haptics_enabled = enabled
	save_game()
	save_updated.emit()


func record_interstitial_shown() -> void:
	last_interstitial_unix = int(Time.get_unix_time_from_system())
	save_game()


func mark_tutorial_completed() -> void:
	if tutorial_completed:
		return
	tutorial_completed = true
	save_game()
	save_updated.emit()


func reset_tutorial() -> void:
	tutorial_completed = false
	seen_hazards.clear()
	save_game()
	save_updated.emit()


func mark_hazard_seen(hazard_name: String) -> bool:
	if hazard_name.is_empty() or hazard_name == "none" or seen_hazards.has(hazard_name):
		return false
	seen_hazards.append(hazard_name)
	save_game()
	return true


func to_save_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"high_score": high_score,
		"unlocked_themes": unlocked_themes.duplicate(),
		"active_theme": active_theme,
		"ads_removed": ads_removed,
		"audio_muted": audio_muted,
		"haptics_enabled": haptics_enabled,
		"total_runs_completed": total_runs_completed,
		"last_interstitial_unix": last_interstitial_unix,
		"tutorial_completed": tutorial_completed,
		"seen_hazards": seen_hazards.duplicate(),
	}


func apply_save_dict(data: Dictionary) -> void:
	high_score = int(data.get("high_score", 0))
	var raw_themes = data.get("unlocked_themes", ["default"])
	unlocked_themes = ["default"]
	if raw_themes is Array:
		for t in raw_themes:
			var id: String = String(t)
			if not unlocked_themes.has(id):
				unlocked_themes.append(id)
	var candidate_theme: String = String(data.get("active_theme", "default"))
	active_theme = candidate_theme if unlocked_themes.has(candidate_theme) else "default"
	ads_removed = bool(data.get("ads_removed", false))
	audio_muted = bool(data.get("audio_muted", false))
	haptics_enabled = bool(data.get("haptics_enabled", true))
	total_runs_completed = int(data.get("total_runs_completed", 0))
	last_interstitial_unix = int(data.get("last_interstitial_unix", 0))
	tutorial_completed = bool(data.get("tutorial_completed", false))
	seen_hazards = []
	var raw_hazards = data.get("seen_hazards", [])
	if raw_hazards is Array:
		for h in raw_hazards:
			var h_name: String = String(h)
			if not h_name.is_empty() and not seen_hazards.has(h_name):
				seen_hazards.append(h_name)


func save_game(path: String = SAVE_PATH) -> bool:
	var json_str: String = JSON.stringify(to_save_dict(), "\t")
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("GameState: Failed to open temp save file: " + tmp_path)
		return false
	file.store_string(json_str)
	file.flush()
	file.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_dst)
	var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if err != OK:
		# Fallback direct write if rename isn't supported on platform sandbox
		var direct: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if direct == null:
			return false
		direct.store_string(json_str)
		direct.flush()
		direct.close()
	return true


func load_save(path: String = SAVE_PATH) -> void:
	if not FileAccess.file_exists(path):
		apply_save_dict({})
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		apply_save_dict({})
		return
	var raw: String = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		apply_save_dict(parsed)
	else:
		apply_save_dict({})
	if is_inside_tree():
		ThemeManager.apply_theme(active_theme)
		AudioManager.set_muted(audio_muted)
