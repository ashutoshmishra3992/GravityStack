extends Node

# Firebase Analytics wrapper (auto-detects native Android plugin when bundled)
var _firebase_plugin: Object = null
var _event_history: Array[Dictionary] = []


func _ready() -> void:
	if Engine.has_singleton("FirebaseAnalytics"):
		_firebase_plugin = Engine.get_singleton("FirebaseAnalytics")
	elif Engine.has_singleton("GodotFirebaseAnalytics"):
		_firebase_plugin = Engine.get_singleton("GodotFirebaseAnalytics")


func log_game_start(active_theme: String, run_number: int) -> void:
	_emit_event("game_start", {
		"active_theme": active_theme,
		"run_number": run_number,
	})


func log_merge_tier(tier_reached: int, is_combo: bool) -> void:
	_emit_event("merge_tier", {
		"tier_reached": tier_reached,
		"is_combo": is_combo,
	})


func log_hazard_used(hazard_type: String) -> void:
	_emit_event("hazard_used", {
		"type": hazard_type,
	})


func log_game_over(final_score: int, max_tier: int, tilt_angle: float, run_duration: float) -> void:
	_emit_event("game_over", {
		"final_score": final_score,
		"max_tier": max_tier,
		"tilt_angle": snappedf(tilt_angle, 0.1),
		"run_duration": snappedf(run_duration, 0.1),
	})


func log_rewarded_ad_watched(placement: String) -> void:
	_emit_event("rewarded_ad_watched", {
		"placement": placement,
	})


func log_interstitial_shown() -> void:
	_emit_event("interstitial_shown", {})


func log_iap_purchased(sku: String) -> void:
	_emit_event("iap_purchased", {
		"sku": sku,
	})


func get_recent_events() -> Array[Dictionary]:
	return _event_history.duplicate()


func clear_recent_events() -> void:
	_event_history.clear()


func _emit_event(event_name: String, params: Dictionary) -> void:
	var entry := {
		"event": event_name,
		"params": params,
		"ts": Time.get_unix_time_from_system(),
	}
	_event_history.append(entry)
	if _event_history.size() > 64:
		_event_history.pop_front()

	if _firebase_plugin != null and _firebase_plugin.has_method("logEvent"):
		_firebase_plugin.call("logEvent", event_name, params)
	elif OS.is_debug_build():
		print("[Analytics] ", JSON.stringify(entry))
