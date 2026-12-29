extends RefCounted
class_name MintZombie

const EliteRules := preload("res://scripts/battle/elite_rules.gd")

const PLANT_DAMAGE := ["pea", "corn", "watermelon", "popcorn", "plant", "squash", "cherry_bomb",
	"potato_mine", "jalapeno", "melon_meteor", "spikeweed", "spore", "spore_air", "fume"]

var id: String
var row: int
var x: float
var width := 46.0
var height := 72.0
var life: float
var max_life: float
var speed: float
var bite: float
var bite_interval: float
var coin: int
var reward_multiplier := 1.0
var bounty := false
var boss := false
var worker := false
var lethal_source := ""
var last_bite := 0.0
# The renderer observes a real bite, never a cooldown reset.
# Renderer observation only; not part of the combat/save state.
var visual_bite_at := -INF
var visual_bite_count := 0
var hit_until := 0.0
var freeze_until := 0.0
var cold_freeze_until := 0.0
var butter_until := 0.0
var stun_until := 0.0
var slow_until := 0.0
var slow := 0.0
var burn_until := 0.0
var burn_tick := 0.0
var burn_source: MintPlant
var burn_source_until := 0.0
var corrosion_until := 0.0
var corrosion_bonus := 0.0
var hypnotized := false
var airdrop_until := -1.0
var from_airdrop := false
var mining := ""
var mining_until := 0.0
var action_at := -1.0
var action_end := 0.0
var action_col := -1
var action_row := -1
var jump_origin := 0.0
var jump_target := 0.0
# Interrupted jump keeps its short landing path across save/reload.
var jump_barred := false
var jump_pause_at := -1.0
var jumps_left := 1
var blocked: MintPlant
var attacking := false
var released_until := 0.0
# Unlike a stack release, forced retreat suspends contact specials too.
var hourglass_until := 0.0
var stack_exempt := false
var upgraded := false
var row_edited := false
var next_write_col := -2
var writer_erased := false
var followers := {}
var resummons := {}
# A migration keeps its ground location continuous while the logical lane
# changes at the halfway boundary. Store progress in active battle seconds.
var migration_threshold_cursor := 0
var migration_pending := false
var migration_from_row := -1
var migration_to_row := -1
var migration_progress := 0.0

func _init(kind: String, lane: int, run: MintRun) -> void:
	id = kind.trim_prefix("worker_")
	worker = id != kind
	row = lane
	var t := run.catalog.tuning
	x = t.ZOMBIE_SPAWN_X
	var z_scale := 1.0 + (run.level - 1) * 0.08
	var b_scale := 1.0 + (run.level - 1) * 0.05
	var s_scale := minf(1.35, 1.0 + (run.level - 1) * 0.012)
	max_life = t.ZOMBIE_MAX_HEALTH
	speed = t.ZOMBIE_SPEED
	bite = t.ZOMBIE_ATTACK_DAMAGE
	bite_interval = worker_bite_interval(t) if worker else float(t.ZOMBIE_ATTACK_INTERVAL)
	coin = 1
	boss = id in t.BOSS_TYPES
	var source_id := EliteRules.dog_source(run.level) if id == EliteRules.DOG else id
	if run.catalog.enemies.has(source_id):
		var profile: Dictionary = run.catalog.enemies[source_id]
		max_life = profile.health
		coin = profile.coin
		speed *= float(profile.get("speed", 1.0))
		if profile.has("body"):
			width = profile.body[0]
			height = profile.body[1]
	match id:
		"gargantuar":
			max_life = float(t.GARGANTUAR_HEALTH_PER_LEVEL) * run.level
			speed *= float(t.GARGANTUAR_SPEED_MULTIPLIER)
		"imp":
			bite_interval = imp_bite_interval(t)
		"dancer":
			max_life = float(t.DANCER_HEALTH_PER_LEVEL) * run.level
			speed *= float(t.DANCER_SPEED_MULTIPLIER)
			bite *= {10: 3, 20: 4, 30: 5}.get(run.level, 3)
		"winged":
			max_life = float(t.WINGED_HEALTH_PER_LEVEL) * run.level
			bite = float(t.WINGED_DAMAGE_PER_LEVEL) * run.level
		"miner":
			max_life = float(t.MINER_HEALTH_PER_LEVEL) * run.level
			bite *= b_scale * float(t.MINER_DAMAGE_MULTIPLIER)
			speed *= s_scale * float(t.MINER_SPEED_MULTIPLIER)
			width = 58
		"writer":
			max_life = float(t.WRITER_HEALTH_PER_LEVEL) * run.level
			bite *= b_scale
			speed *= s_scale
	if boss:
		coin = floori(run.level / 10.0) * int(t.BOSS_COIN_PER_TEN_LEVELS)
	elif id != "backup_dancer":
		max_life = int(max_life * z_scale)
		bite *= b_scale
		speed *= s_scale
		if not run.in_endless:
			var stage: int = t.BOSS_LEVELS.find(run.level) + 2
			match run.boss_for_level():
				"gargantuar": max_life = int(max_life * stage)
				"dancer":
					speed *= 1.5
					bite *= stage
		if run.has_passive("bounty_mark") and run.rng.randf() < t.BOUNTY_SPAWN_CHANCE:
			bounty = true
			max_life = int(max_life * float(t.BOUNTY_HEALTH_MULTIPLIER))
			reward_multiplier = run.passive_value("bounty_mark")
	if id == EliteRules.DOG:
		# Use the source type's already scaled stats and rewards, but a single
		# grounded dog silhouette with no armor/worker transition hooks.
		max_life *= 0.5
		speed *= EliteRules.DOG_SPEED_FACTOR
		bite_interval *= 0.5
		width = 56.0
		height = 43.0
	life = max_life
	if worker or id == "miner":
		mining = "burrowing"

static func imp_bite_interval(tuning: Dictionary) -> float:
	return float(tuning.get("IMP_ATTACK_INTERVAL", float(tuning.ZOMBIE_ATTACK_INTERVAL) * 0.75))

func restore_imp_cadence(tuning: Dictionary, now: float) -> void:
	var interval := imp_bite_interval(tuning)
	if is_equal_approx(bite_interval, interval): return
	# Preserve how far a mid-bite checkpoint had progressed. Keep an attack
	# that was already due ready; do not hand out a free hit on resume.
	var progress := clampf((now - last_bite) / maxf(1.0, bite_interval), 0.0, 1.0)
	bite_interval = interval
	last_bite = now - progress * interval

static func worker_bite_interval(tuning: Dictionary) -> float:
	return 2.0 * float(tuning.ZOMBIE_ATTACK_INTERVAL)

func center_x() -> float:
	return floorf(x) + floorf(width * 0.5)

func bounds(lawn: MintLawn) -> Rect2:
	var bottom := lawn.origin.y + (ground_lane() + 1.0) * lawn.tile_size.y - 22.0
	return Rect2(floorf(x), bottom - height, width, height)

func ground_lane() -> float:
	if migration_to_row < 0: return float(row)
	return lerpf(float(migration_from_row), float(migration_to_row), smoothstep(0.0, 1.0, migration_progress))

func direction() -> int:
	return 1 if mining == "surface" or hypnotized else -1

func targetable(source := "") -> bool:
	var exposed := mining in ["", "surface"] or (mining == "burrowing" and source == "potato_mine")
	return not hypnotized and life > 0.0 and airdrop_until < 0.0 and exposed and not (
		id == "writer" and action_at >= 0.0)

func debuff_count(now: float) -> int:
	var count := 0
	if now < burn_until: count += 1
	if now < cold_freeze_until or now < slow_until: count += 1
	if now < butter_until: count += 1
	if now < stun_until: count += 1
	if now < corrosion_until: count += 1
	return count

func damage(amount: float, source: String, now: float, run: MintRun, overtime: bool) -> bool:
	if not targetable(source) or (id == "winged" and not source.begins_with("pea") and source != "spore_air"):
		return false
	# The resistance flag also covers the dancer's entourage. Only the five
	# actual Boss identities are eligible for Boss Hunter's damage bonus.
	if id in run.catalog.tuning.BOSS_TYPES and source in PLANT_DAMAGE:
		amount *= 1.0 + float(run.passive_value("boss_hunter"))
	if overtime and source != "thorn_burst":
		amount *= 1.0 + float(run.passive_value("overtime_refusal"))
	if now < corrosion_until and corrosion_bonus > 0.0:
		amount *= 1.0 + corrosion_bonus
	var terror_rate := float(run.passive_value("endless_terror"))
	if terror_rate > 0.0:
		var stacks := debuff_count(now)
		if stacks > 0:
			amount *= 1.0 + float(stacks) * terror_rate
	life -= amount
	if life <= 0.0: lethal_source = source
	hit_until = now + float(run.catalog.tuning.HIT_FLASH_DURATION)
	return true

func portrait() -> String:
	match id:
		"normal": return "zombie"
		"dancer": return "dancing"
		"writer": return "writer_writing" if action_at >= 0.0 else "writer"
		"newspaper": return "newspaper_angry" if upgraded else ("newspaper_surprised" if action_at >= 0.0 else id)
		"football": return "football_damaged" if life <= max_life * 0.5 else id
		"conehead":
			if life <= max_life * 0.5: return "zombie"
			if life <= max_life * 0.75: return "conehead_damaged"
		"buckethead":
			if life <= max_life * 0.25: return "zombie"
			if life <= max_life * 0.5: return "buckethead_damaged"
		"pole_vault": return "pole_vault_no_pole" if upgraded else id
	return id

