extends RefCounted
## Pure, level-specific tuning for elite battle modifiers.

const CHAOS := "chaos"
const DOG_PACK := "dog_pack"
const OVERCAST := "overcast"
const FATE := "fate"
const DOG := "wild_dog"
const SUN_STEP := 25
const DOG_SPEED_FACTOR := 2.0
const MIGRATION := "migration"
const VAULT_PARTY := "vault_party"
const VAULT_PARTY_SPAWN_RATE := 1.5
const MODIFIERS := [CHAOS, DOG_PACK, OVERCAST, FATE, MIGRATION, VAULT_PARTY]
# Each surviving threshold is a single migration opportunity.
const MIGRATION_THRESHOLDS := {5: [0.5], 15: [0.75, 0.5], 25: [0.75, 0.5, 0.25]}
const MIGRATION_MOVE_SECONDS := 1.35
const FATE_COOLDOWN := 8000.0
const FATE_PRICES := {
	5: [0, 0, 25, 25, 50, 50, 75, 75, 100, 100],
	15: [0, 25, 50, 50, 75, 75, 100, 100, 125, 125],
	25: [50, 50, 75, 75, 100, 100, 125, 125, 150, 150],
}
const SOURCE_BY_LEVEL := {5: "normal", 15: "conehead", 25: "buckethead"}

static func is_allowed(level: int, modifier: String) -> bool:
	return SOURCE_BY_LEVEL.has(level) and modifier in MODIFIERS

# At a given stage the lower bound is a multiple of 25. A discounted
# price need not be, so take whole multiples up to (never above) its cap.
# If a very cheap card gives an inverted band, use the stage minimum.
# x is the minimum, y is the number of 25-sun steps above it.
static func chaos_band(level: int, discounted_cost: int) -> Vector2i:
	var tier := clampi((level - 5) / 10, 0, 2)
	var minimum := SUN_STEP * tier
	var cap := 2 * discounted_cost + SUN_STEP * (tier - 1)
	var steps := maxi(0, floori(float(cap - minimum) / SUN_STEP))
	return Vector2i(minimum, steps)

static func fate_slot_price(level: int, slot: int) -> int:
	var row: Array = FATE_PRICES.get(level, [])
	return int(row[slot]) if slot >= 0 and slot < row.size() else -1

static func dog_source(level: int) -> String:
	if SOURCE_BY_LEVEL.has(level): return SOURCE_BY_LEVEL[level]
	if level >= 25: return "buckethead"
	if level >= 15: return "conehead"
	return "normal"

static func natural_sun_penalty(level: int) -> float:
	return 0.5 if level == 5 else (1.0 if level >= 15 else 0.0)

static func sunflower_rate(level: int) -> float:
	return 0.5 if level >= 25 else 1.0

static func vault_party_jumps(level: int) -> int:
	return clampi((level - 5) / 10 + 1, 1, 3)
