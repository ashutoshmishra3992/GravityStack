extends Node

signal theme_changed(theme_id: String, theme_data: Dictionary)

const THEME_ORDER: Array[String] = ["default", "neon", "zen", "candy"]

const THEMES: Dictionary = {
	"default": {
		"id": "default",
		"name": "Slate Studio",
		"sku": "",
		"price": "FREE",
		"bg_top": Color("#1B2238"),
		"bg_bottom": Color("#0D1221"),
		"bg_accent": Color("#38BDF8"),
		"pattern_mode": 0,
		"pattern_alpha": 0.08,
		"bucket_fill": Color("#334155"),
		"bucket_stroke": Color("#CBD5E1"),
		"bucket_inner": Color("#0F172A"),
		"fulcrum_color": Color("#94A3B8"),
		"danger_color": Color("#F43F5E"),
		"text_primary": Color("#F8FAFC"),
		"text_muted": Color("#94A3B8"),
		"card_bg": Color("#1E293B"),
		"card_border": Color("#334155"),
		"accent": Color("#38BDF8"),
		"accent_secondary": Color("#FACC15"),
		"orb_gloss": 0.42,
		"orb_rim": 0.25,
		"orb_glow": 0.08,
		"sfx_pitch_scale": 1.0,
		"orb_colors": [
			Color("#38BDF8"), # T1 Sky
			Color("#4ADE80"), # T2 Mint
			Color("#FACC15"), # T3 Sun
			Color("#FB923C"), # T4 Tangerine
			Color("#F472B6"), # T5 Rose
			Color("#A78BFA"), # T6 Violet
			Color("#2DD4BF"), # T7 Teal
			Color("#F8FAFC"), # T8 Supernova
		],
	},
	"neon": {
		"id": "neon",
		"name": "Neon Synthwave",
		"sku": "theme_neon",
		"price": "$0.99",
		"bg_top": Color("#1B0B3B"),
		"bg_bottom": Color("#070312"),
		"bg_accent": Color("#FF2BD6"),
		"pattern_mode": 1,
		"pattern_alpha": 0.16,
		"bucket_fill": Color("#2E1065"),
		"bucket_stroke": Color("#00F5FF"),
		"bucket_inner": Color("#090418"),
		"fulcrum_color": Color("#FF2BD6"),
		"danger_color": Color("#FF2975"),
		"text_primary": Color("#F5F3FF"),
		"text_muted": Color("#C4B5FD"),
		"card_bg": Color("#1A0B33"),
		"card_border": Color("#7E22CE"),
		"accent": Color("#00F5FF"),
		"accent_secondary": Color("#FF2BD6"),
		"orb_gloss": 0.50,
		"orb_rim": 0.55,
		"orb_glow": 0.35,
		"sfx_pitch_scale": 1.12,
		"orb_colors": [
			Color("#00F5FF"),
			Color("#39FF14"),
			Color("#FFE600"),
			Color("#FF6B00"),
			Color("#FF2BD6"),
			Color("#B026FF"),
			Color("#00FFB3"),
			Color("#FFFFFF"),
		],
	},
	"zen": {
		"id": "zen",
		"name": "Zen Ink",
		"sku": "theme_zen",
		"price": "$0.99",
		"bg_top": Color("#EFE9DC"),
		"bg_bottom": Color("#D8CEB8"),
		"bg_accent": Color("#5C5346"),
		"pattern_mode": 2,
		"pattern_alpha": 0.10,
		"bucket_fill": Color("#3D372E"),
		"bucket_stroke": Color("#1F1C18"),
		"bucket_inner": Color("#E5DEC9"),
		"fulcrum_color": Color("#8C4A32"),
		"danger_color": Color("#C0392B"),
		"text_primary": Color("#1F1C18"),
		"text_muted": Color("#5C5346"),
		"card_bg": Color("#E8E0CD"),
		"card_border": Color("#B8AB92"),
		"accent": Color("#C0392B"),
		"accent_secondary": Color("#2E6F5E"),
		"orb_gloss": 0.12,
		"orb_rim": 0.10,
		"orb_glow": 0.0,
		"sfx_pitch_scale": 0.86,
		"orb_colors": [
			Color("#4E7989"), # Slate indigo
			Color("#5B8C6E"), # Moss jade
			Color("#C9A24B"), # Ochre gold
			Color("#C86D44"), # Terracotta
			Color("#A63F4B"), # Vermilion plum
			Color("#6D5D7E"), # Mulberry ink
			Color("#2B5C5A"), # Deep pine
			Color("#1F1C18"), # Sumi master
		],
	},
	"candy": {
		"id": "candy",
		"name": "Candy Glass",
		"sku": "theme_candy",
		"price": "$0.99",
		"bg_top": Color("#FFE5EC"),
		"bg_bottom": Color("#D6F0FF"),
		"bg_accent": Color("#FF8FAB"),
		"pattern_mode": 3,
		"pattern_alpha": 0.14,
		"bucket_fill": Color("#FDE2E4"),
		"bucket_stroke": Color("#FF8FAB"),
		"bucket_inner": Color("#FFF8FA"),
		"fulcrum_color": Color("#64B5F6"),
		"danger_color": Color("#E11D48"),
		"text_primary": Color("#3B1D38"),
		"text_muted": Color("#7A5272"),
		"card_bg": Color("#FFF5F8"),
		"card_border": Color("#F9C6D4"),
		"accent": Color("#EC4899"),
		"accent_secondary": Color("#38BDF8"),
		"orb_gloss": 0.72,
		"orb_rim": 0.40,
		"orb_glow": 0.16,
		"sfx_pitch_scale": 1.20,
		"orb_colors": [
			Color("#67E8F9"), # Cotton cyan
			Color("#86EFAC"), # Mint drop
			Color("#FDE047"), # Lemon fizz
			Color("#FDBA74"), # Peach jelly
			Color("#F9A8D4"), # Bubblegum
			Color("#C4B5FD"), # Lavender macaron
			Color("#5EEAD4"), # Melon soda
			Color("#FF6B9D"), # Royal berry
		],
	},
}

var current_theme_id: String = "default"


func _ready() -> void:
	apply_theme(GameState.active_theme)


func get_theme_data(theme_id: String = "") -> Dictionary:
	var id: String = theme_id if not theme_id.is_empty() else current_theme_id
	if THEMES.has(id):
		return THEMES[id]
	return THEMES["default"]


func apply_theme(theme_id: String) -> void:
	var resolved: String = theme_id if THEMES.has(theme_id) else "default"
	current_theme_id = resolved
	theme_changed.emit(resolved, get_theme_data(resolved))


func get_orb_color(tier: int, theme_id: String = "") -> Color:
	var data: Dictionary = get_theme_data(theme_id)
	var colors: Array = data["orb_colors"]
	var idx: int = clampi(tier - 1, 0, colors.size() - 1)
	return colors[idx]


func get_sfx_pitch_scale() -> float:
	return float(get_theme_data()["sfx_pitch_scale"])
