extends RefCounted
class_name MintPlant

signal thorn_threshold(plant: MintPlant, cumulative_loss: float)

# This marker is independent from ordinary ground collision. Its initial
# provider is a developer-only plant, not a campaign seed or reward.
const AIR_BARRIER_KIND := "tallnut"

# Original seed identity decides whether a plant may be resurrected. A buff
# that makes a disposable plant reusable does not change this classification.
const SELF_CONSUMING_KINDS := ["squash", "cherry_bomb", "potato_mine", "jalapeno", "spikeweed"]
const FRUIT_PLANTS := ["starfruit", "watermelon"]
var immortality_used := false
var enemy_death := false
var thorn_health_lost := 0.0
var _battle_ref: WeakRef
# Front retains the original state and ready_at; the rear has its own clock.
# Only the front mouth can eat a plant. Its meal persists through the gulp.
var front_ate_plant := false
var rear_chomp_state := ""
var rear_chomp_ready_at := 0.0
var front_chomp_bite_at := -1.0
var rear_chomp_bite_at := -1.0
var front_chomp_pressure := false
var rear_chomp_pressure := false
# Long-neck action clocks and selected enemy instance IDs, independently per
# mouth. Checkpoints serialize the IDs as stable zombie indices.
var front_chomp_sweep: Dictionary = {}
var rear_chomp_sweep: Dictionary = {}

var id: String
var cell: Vector2i
var bounds: Rect2
var health: float
var max_health: float
# Maximum before conditional bonuses and their common flat-value base.
var base_health: float
var health_base_amount: float
var damage_multiplier := 1.0
var born: float
# Actual net sun spent on this instance; -1 for unpurchased plants and older saves.
var paid_sun := -1
var hit_until := 0.0
var mint_until := 0.0
var fertilizer_until := 0.0
var regen_at := 0.0
var armor_until := 0.0
var bite_hits := 0
var emergency_used := false
var shield := 0.0
var shield_max := 0.0
var has_pumpkin_shell := false
var pumpkin_max := 0.0
# Lifetime grant budget, not the remaining shield. Only a new plant starts at zero.
var sacrifice_shield_gained := 0.0
var latte_heal_fx_at := -INF
var shroom_stage := 1
var shroom_scared := false
var shroom_age := 0.0
var shroom_sun_ms := 0.0  # Production carries across evolution, unlike stage age.
var shroom_kills := 0
var blocks := true
# Campaign tall walnuts share ordinary ground collision but stop special jumps.
var tall_wallnut := false
var kill_attack_speed := 0.0
var last_shot := -1100.0
var last_rear := -1100.0
var ready_at := 0.0
var state := ""
var second_blast_damage := -1.0
var state_at := -1.0
var attack_x := 0.0
var absent_since := -1.0
var charged := false
var element_index := 0
var art: String
var expiry := 0.0
# Instance-only passive overrides (e.g. from silent random level events); never alter global run passives or seed rack art.
var bonus_passives: Array[String] = []

func bind_battle(battle) -> void:
	_battle_ref = weakref(battle) if battle != null else null

func has_bonus(passive_id: String, run: MintRun) -> bool:
	return passive_id in bonus_passives or run.has_passive(passive_id)

func _init(kind: String, at: Vector2i, lawn: MintLawn, now: float, base_hp: float) -> void:
	id = kind
	art = id
	cell = at
	born = now
	var tile := lawn.cell_rect(cell)
	bounds = Rect2(floorf(tile.get_center().x) - 26.0, tile.end.y - 89.0, 52.0, 66.0)
	base_health = base_hp
	health_base_amount = base_hp
	max_health = base_hp
	health = base_hp

func projectile_attack_rate(other_speed_bonus: float = 0.0) -> float:
	# All increases modify the same base rate, including stacks earned by this plant.
	return 1.0 + other_speed_bonus + kill_attack_speed

func direct_damage(base: float, flat_bonus: float = 0.0, independent_multiplier: float = 1.0) -> float:
	var bonus_mult := 1.0
	var battle = _battle_ref.get_ref() if _battle_ref != null else null
	if battle != null:
		bonus_mult = battle.plant_bonus_damage_multiplier(self)
	return (base + flat_bonus) * damage_multiplier * independent_multiplier * bonus_mult

func add_projectile_kill_speed(per_kill: float) -> void:
	kill_attack_speed = minf(5.0, kill_attack_speed + per_kill)

func blocks_vault() -> bool:
	return id == "wallnut" and tall_wallnut and blocks and health > 0.0

func blocks_flight() -> bool:
	return blocks_vault() or (id == AIR_BARRIER_KIND and blocks and health > 0.0)

func is_live_plant() -> bool:
	# The delayed cherry echo occupies its cell, but is only a timer.
	return health > 0.0 and state != "second_blast"

func enemy_targetable() -> bool:
	return is_live_plant()

func destroy_by_enemy(now: float) -> bool:
	if not enemy_targetable() or now < mint_until:
		return false
	var start_hp := health
	health = 0.0
	_record_thorn_loss(start_hp)
	enemy_death = true
	return true

func damage(amount: float, now: float, run: MintRun) -> float:
	if health <= 0.0 or now < mint_until or id == "spikeweed":
		return 0.0
	var start_hp := health
	hit_until = now + float(run.catalog.tuning.HIT_FLASH_DURATION)
	var absorbed := 0.0
	if shield > 0:
		absorbed = minf(amount, shield)
		amount -= absorbed
		shield -= absorbed
		if shield <= 0.0:
			has_pumpkin_shell = false
			pumpkin_max = 0.0
		if amount <= 0.0:
			if id == "wallnut" and absorbed > 0.0 and health > 0.0:
				var battle = _battle_ref.get_ref() if _battle_ref != null else null
				if battle != null: battle._on_wallnut_survived_hit(self)
			return 0.0
	if id == "coffee_shroom" and shroom_stage == 2 and (shroom_scared or run.has_passive("brave_shroom")):
		amount *= 0.5
	if id == "chomper" and (state == "digesting" or (has_bonus("double_chomper", run) and rear_chomp_state == "digesting")):
		amount *= 1.0 - float(run.passive_value("big_stomach"))
	if id == "wallnut":
		amount = minf(amount, max_health * float(run.passive_value("tough_nut", 1.0)))
	if now < born + float(run.catalog.tuning.PLANT_ROOTED_DURATION):
		amount *= 1.0 - float(run.passive_value("rooted"))
	if now < armor_until and run.has_passive("chlorophyll_armor"):
		amount *= 0.5
	bite_hits += 1
	health -= amount
	_record_thorn_loss(start_hp)
	if amount > 0.0:
		regen_at = now + float(run.catalog.tuning.PLANT_REGEN_PAUSE)
		if not emergency_used and start_hp > max_health * 0.3 and health <= max_health * 0.3:
			emergency_used = true
			health = minf(max_health, health + max_health * float(run.passive_value("emergency_repair")))
		if bite_hits % int(run.catalog.tuning.PLANT_ARMOR_HIT_COUNT) == 0:
			armor_until = now + float(run.passive_value("chlorophyll_armor")) * 1000.0
	if health <= 0.0: enemy_death = true
	elif id == "wallnut" and (absorbed > 0.0 or amount > 0.0):
		var battle = _battle_ref.get_ref() if _battle_ref != null else null
		if battle != null: battle._on_wallnut_survived_hit(self)
	return maxf(0.0, start_hp - health)

func _record_thorn_loss(before: float) -> void:
	if id != "wallnut": return
	# Record only actual HP removed. Shield absorption, overkill, healing and
	# passive HP rescaling never inflate or subtract from this lifetime value.
	var after := maxf(0.0, health)
	var lost := maxf(0.0, before - after)
	if lost <= 0.0: return
	thorn_health_lost += lost
	var half := max_health * 0.5
	if before >= half and after < half:
		var battle = _battle_ref.get_ref() if _battle_ref != null else null
		if battle != null:
			battle._thorn_burst(self, thorn_health_lost)
		thorn_threshold.emit(self, thorn_health_lost)

func can_revive() -> bool:
	return health <= 0.0 and enemy_death and not immortality_used and id not in SELF_CONSUMING_KINDS

func revive(ratio: float) -> void:
	# Scale the saved HP bases as well so conditional health changes cannot
	# silently restore the pre-death cap. No new planting or shield is created.
	immortality_used = true
	enemy_death = false
	max_health *= ratio
	base_health *= ratio
	health_base_amount *= ratio
	health = max_health
	shield = 0.0
	shield_max = 0.0
	has_pumpkin_shell = false
	pumpkin_max = 0.0
