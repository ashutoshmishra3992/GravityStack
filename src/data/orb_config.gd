class_name OrbConfig
extends RefCounted

enum HazardType {
	NONE = 0,
	MAGNET = 1,
	ICE = 2,
	BOMB = 3,
}

const MIN_TIER: int = 1
const MAX_TIER: int = 8
const MAX_SPAWN_TIER: int = 4

const DROP_COOLDOWN: float = 0.45
const HAZARD_INTERVAL_MIN: int = 6
const HAZARD_INTERVAL_MAX: int = 8

const DEFAULT_BOUNCE: float = 0.2
const DEFAULT_FRICTION: float = 0.5

const ICE_BOUNCE: float = 0.65
const ICE_FRICTION: float = 0.05
const ICE_HITS_TO_THAW: int = 2
const ICE_HIT_COOLDOWN: float = 0.18

const MAGNET_RADIUS: float = 225.0
const MAGNET_DURATION: float = 2.0
const MAGNET_PULL_FORCE: float = 540.0

const BOMB_FUSE_DURATION: float = 1.2
const BOMB_BLAST_RADIUS: float = 195.0
const BOMB_BLAST_IMPULSE: float = 760.0
const BOMB_DESTROY_MAX_TIER: int = 2

const TIER_8_CLEAR_BONUS: int = 512

# Radius grows steadily; mass grows steeper than radius^2 so big orbs feel weighty on the tilting bucket.
const TIERS: Array[Dictionary] = [
	{
		"tier": 1,
		"name": "Pebble",
		"radius": 26.0,
		"mass": 1.0,
		"score": 2,
		"drop_weight": 0.42,
		"glyph": "dot",
	},
	{
		"tier": 2,
		"name": "Spark",
		"radius": 34.0,
		"mass": 1.85,
		"score": 4,
		"drop_weight": 0.33,
		"glyph": "triangle",
	},
	{
		"tier": 3,
		"name": "Prism",
		"radius": 43.0,
		"mass": 3.2,
		"score": 8,
		"drop_weight": 0.17,
		"glyph": "diamond",
	},
	{
		"tier": 4,
		"name": "Pulse",
		"radius": 53.0,
		"mass": 5.4,
		"score": 16,
		"drop_weight": 0.08,
		"glyph": "hex",
	},
	{
		"tier": 5,
		"name": "Core",
		"radius": 64.0,
		"mass": 8.8,
		"score": 32,
		"drop_weight": 0.0,
		"glyph": "star4",
	},
	{
		"tier": 6,
		"name": "Nova",
		"radius": 76.0,
		"mass": 13.8,
		"score": 64,
		"drop_weight": 0.0,
		"glyph": "star6",
	},
	{
		"tier": 7,
		"name": "Titan",
		"radius": 89.0,
		"mass": 21.5,
		"score": 128,
		"drop_weight": 0.0,
		"glyph": "rings",
	},
	{
		"tier": 8,
		"name": "Singularity",
		"radius": 103.0,
		"mass": 33.0,
		"score": 256,
		"drop_weight": 0.0,
		"glyph": "crown",
	},
]


static func get_tier_data(tier: int) -> Dictionary:
	var idx: int = clampi(tier - 1, 0, TIERS.size() - 1)
	return TIERS[idx]


static func get_radius(tier: int) -> float:
	return float(get_tier_data(tier)["radius"])


static func get_mass(tier: int) -> float:
	return float(get_tier_data(tier)["mass"])


static func get_score(tier: int) -> int:
	return int(get_tier_data(tier)["score"])


static func get_glyph(tier: int) -> String:
	return String(get_tier_data(tier)["glyph"])


static func roll_spawn_tier(rng: RandomNumberGenerator = null) -> int:
	var roll: float = rng.randf() if rng != null else randf()
	var cumulative: float = 0.0
	for i in range(MAX_SPAWN_TIER):
		cumulative += float(TIERS[i]["drop_weight"])
		if roll <= cumulative:
			return int(TIERS[i]["tier"])
	return MIN_TIER


static func roll_hazard_type(rng: RandomNumberGenerator = null) -> int:
	var idx: int = rng.randi_range(1, 3) if rng != null else randi_range(1, 3)
	return idx


static func hazard_to_string(hazard_type: int) -> String:
	match hazard_type:
		HazardType.MAGNET:
			return "magnet"
		HazardType.ICE:
			return "ice"
		HazardType.BOMB:
			return "bomb"
		_:
			return "none"
