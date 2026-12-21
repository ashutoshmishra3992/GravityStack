extends Node

signal purchase_succeeded(sku: String)
signal purchase_failed(sku: String, reason: String)
signal purchases_restored(skus: Array[String])

const SKU_REMOVE_ADS: String = "remove_ads"
const SKU_THEME_NEON: String = "theme_neon"
const SKU_THEME_ZEN: String = "theme_zen"
const SKU_THEME_CANDY: String = "theme_candy"
const SKU_THEME_BUNDLE: String = "theme_bundle"

const CATALOG: Dictionary = {
	"remove_ads": {"title": "Remove Ads", "price": "$2.99", "type": "non_consumable"},
	"theme_neon": {"title": "Neon Synthwave", "price": "$0.99", "type": "non_consumable"},
	"theme_zen": {"title": "Zen Ink", "price": "$0.99", "type": "non_consumable"},
	"theme_candy": {"title": "Candy Glass", "price": "$0.99", "type": "non_consumable"},
	"theme_bundle": {"title": "All Themes Bundle", "price": "$2.49", "type": "non_consumable"},
}

var _billing_plugin: Object = null
var _is_native_available: bool = false
var _connected: bool = false


func _ready() -> void:
	if Engine.has_singleton("GodotGooglePlayBilling"):
		_billing_plugin = Engine.get_singleton("GodotGooglePlayBilling")
		_is_native_available = true
		_connected = false
	else:
		_is_native_available = false
		_connected = OS.is_debug_build()


func is_store_available() -> bool:
	return _connected


func get_price_label(sku: String) -> String:
	if CATALOG.has(sku):
		return String(CATALOG[sku]["price"])
	return ""


func purchase(sku: String) -> void:
	if not CATALOG.has(sku):
		purchase_failed.emit(sku, "Unknown SKU")
		return

	if _is_native_available:
		if not _connected:
			purchase_failed.emit(sku, "Store unavailable offline")
			return
		# Native GodotGooglePlayBilling.purchase(sku) binds here with acknowledgment callback.
		return

	if OS.is_debug_build():
		print("[BillingManager][Mock] Purchase succeeded: ", sku)
		_grant_entitlement(sku)
		AnalyticsManager.log_iap_purchased(sku)
		purchase_succeeded.emit(sku)
	else:
		purchase_failed.emit(sku, "Store unavailable offline")


func restore_purchases() -> void:
	if _is_native_available and _connected:
		# Native queryPurchases("inapp") binds here.
		return
	var restored: Array[String] = []
	if GameState.ads_removed:
		restored.append(SKU_REMOVE_ADS)
	for theme_id in GameState.unlocked_themes:
		if theme_id != "default":
			restored.append("theme_" + theme_id)
	purchases_restored.emit(restored)


func _grant_entitlement(sku: String) -> void:
	match sku:
		SKU_REMOVE_ADS:
			GameState.set_ads_removed(true)
		SKU_THEME_NEON:
			GameState.unlock_theme("neon")
		SKU_THEME_ZEN:
			GameState.unlock_theme("zen")
		SKU_THEME_CANDY:
			GameState.unlock_theme("candy")
		SKU_THEME_BUNDLE:
			GameState.unlock_theme("neon")
			GameState.unlock_theme("zen")
			GameState.unlock_theme("candy")
