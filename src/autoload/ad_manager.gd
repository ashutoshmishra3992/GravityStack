extends Node

signal rewarded_availability_changed(available: bool)

# AdMob configuration placeholders (replace with live IDs before release)
const INTERSTITIAL_COOLDOWN_SEC: int = 150 # 2.5 minutes minimum
const MIN_RUNS_BEFORE_INTERSTITIAL: int = 2

const ADMOB_ANDROID_INTERSTITIAL_TEST_ID: String = "ca-app-pub-3940256099942544/1033173712"
const ADMOB_ANDROID_REWARDED_TEST_ID: String = "ca-app-pub-3940256099942544/5224354917"

var _admob_plugin: Object = null
var _is_native_available: bool = false
var _mock_online: bool = true
var _rewarded_loaded: bool = true


func _ready() -> void:
	if Engine.has_singleton("PoingGodotAdMob"):
		_admob_plugin = Engine.get_singleton("PoingGodotAdMob")
		_is_native_available = true
		_rewarded_loaded = false
		# Native AdMob initialization & preload hooks bind here once the AAR plugin is added.
	else:
		_is_native_available = false
		_rewarded_loaded = OS.is_debug_build()


func set_mock_online(online: bool) -> void:
	_mock_online = online
	_rewarded_loaded = online
	rewarded_availability_changed.emit(is_rewarded_ready())


func is_rewarded_ready() -> bool:
	if _is_native_available:
		return _rewarded_loaded
	return OS.is_debug_build() and _mock_online


func should_show_interstitial(
	ads_removed: bool,
	total_runs_completed: int,
	last_interstitial_unix: int,
	now_unix: int = -1
) -> bool:
	if ads_removed:
		return false
	if total_runs_completed < MIN_RUNS_BEFORE_INTERSTITIAL:
		return false
	var current_time: int = now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	if last_interstitial_unix > 0 and (current_time - last_interstitial_unix) < INTERSTITIAL_COOLDOWN_SEC:
		return false
	return true


func maybe_show_interstitial_on_game_over() -> bool:
	if not should_show_interstitial(
		GameState.ads_removed,
		GameState.total_runs_completed,
		GameState.last_interstitial_unix
	):
		return false

	if _is_native_available:
		# Replace with PoingGodotAdMob InterstitialAdLoader / show() callback.
		GameState.record_interstitial_shown()
		AnalyticsManager.log_interstitial_shown()
		return true

	if OS.is_debug_build() and _mock_online:
		print("[AdManager][Mock] Showing interstitial ad (Game Over transition)")
		GameState.record_interstitial_shown()
		AnalyticsManager.log_interstitial_shown()
		return true

	return false


func show_rewarded(placement: String, on_reward: Callable, on_fail: Callable = Callable()) -> void:
	if not is_rewarded_ready():
		if on_fail.is_valid():
			on_fail.call("Ad unavailable offline")
		return

	if _is_native_available:
		# Replace with PoingGodotAdMob RewardedAd show() callback that calls on_reward on earned reward.
		AnalyticsManager.log_rewarded_ad_watched(placement)
		if on_reward.is_valid():
			on_reward.call()
		return

	# Debug/editor mock simulates instant rewarded completion for testing flows
	print("[AdManager][Mock] Rewarded ad watched for placement: ", placement)
	AnalyticsManager.log_rewarded_ad_watched(placement)
	if on_reward.is_valid():
		on_reward.call()
