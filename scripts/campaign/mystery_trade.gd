extends RefCounted
## Random, optional exchanges after an ordinary odd-numbered victory.
## All rows are planned against the current run and every subset is legal.
class_name MintMysteryTrade

var run: MintRun
var rows: Array[Dictionary] = []
var chosen: Array[int] = []
var committed := false

static func is_eligible(stage: int) -> bool:
	return stage >= 11 and stage <= 29 and stage % 2 == 1 and stage % 5 != 0

static func next_eligible_stage(stage: int) -> int:
	for candidate in range(stage + 1, 30):
		if is_eligible(candidate): return candidate
	return 31

static func chance(stage: int, anchor: int = 11) -> float:
	if not is_eligible(stage):
		return 0.0
	if stage <= anchor:
		return 0.02
	return minf(0.20, float(2 + (stage - anchor)) / 100.0)

static func rolls(campaign: MintRun, elite_id: String) -> bool:
	var probability := chance(campaign.level, campaign.mystery_trade_anchor)
	if probability <= 0.0 or not elite_id.is_empty() or not campaign.boss_for_level().is_empty():
		return false
	if campaign.rng.randf() < probability:
		# Reset the streak immediately once Mystery Trade appears so the next eligible stage starts at 2%.
		campaign.mystery_trade_anchor = next_eligible_stage(campaign.level)
		return true
	return false

func _init(campaign: MintRun, remembered: Variant = null) -> void:
	run = campaign
	if remembered is Dictionary:
		for row: Variant in remembered.get("rows", []):
			if row is Dictionary and row.has("left") and row.has("right"):
				rows.append(row.duplicate(true))
		for index: Variant in remembered.get("chosen", []):
			if int(index) >= 0 and int(index) < rows.size() and int(index) not in chosen:
				chosen.append(int(index))
		committed = bool(remembered.get("committed", false))
	else:
		_generate()

func to_dict() -> Dictionary:
	return {"rows": rows.duplicate(true), "chosen": chosen.duplicate(), "committed": committed}

func toggle(index: int) -> void:
	if committed or index < 0 or index >= rows.size(): return
	if index in chosen: chosen.erase(index)
	else: chosen.append(index)

# Native acquire_passive applies gameplay side effects (e.g. investment, Trinity,
# innate elemental combination). Simulate them on a disconnected copy, not on
# the real run, before committing anything.
func _shadow() -> MintRun:
	var copy := MintRun.new(run.catalog, run.rng.seed)
	copy.load_dict(run.to_dict())
	copy.base_item_slots = run.base_item_slots
	copy.wisdom_enabled = run.wisdom_enabled
	copy.wisdom = run.wisdom.duplicate(true)
	copy.first_wisdom_leaf = run.first_wisdom_leaf
	copy.rng.state = run.rng.state
	return copy

func _requirements_hold(campaign: MintRun, id: String) -> bool:
	var def: Dictionary = campaign.catalog.passives[id]
	# Evolution consumes its prerequisite (e.g. double pea -> gatling pea).
	if def.has("requires") and def.get("replaces", "") != def.requires and not campaign.has_passive(def.requires):
		return false
	if def.has("requires_any") and not def.requires_any.any(func(key: String) -> bool: return campaign.has_passive(key)):
		return false
	if id == "ice_fire" and (not campaign.has_passive("ice_pea") or not campaign.has_passive("fire_pea")):
		return false
	return true

func _exchange_one(campaign: MintRun, row: Dictionary) -> bool:
	var left: Dictionary = row.left
	var right: Dictionary = row.right
	var source: String = left.id
	var target: String = right.id
	var rank_from: int = campaign.catalog.rarities.find(left.rarity)
	var rank_to: int = campaign.catalog.rarities.find(right.rarity)
	if rank_from < 0 or rank_to < rank_from or rank_to > rank_from + 1: return false
	if campaign.passives.get(source, "") != left.rarity or not campaign.catalog.passives.has(target): return false
	if source == target and rank_to == rank_from: return false
	if source != target and campaign.has_passive(target): return false
	var preserved := campaign.passives.duplicate()
	preserved.erase(source)
	var valid_before := {}
	for key: String in preserved:
		valid_before[key] = _requirements_hold(campaign, key)
	var def: Dictionary = campaign.catalog.passives[target]
	# Same-family tier upgrades preserve the native upgrade delta. Native
	# evolution requires its source before acquisition and consumes it itself.
	if target == source or def.get("replaces", "") == source and campaign.can_offer_passive(target, right.rarity):
		if not campaign.acquire_passive(target, right.rarity): return false
		if target != source: campaign.passives.erase(source)
	else:
		campaign.passives.erase(source)
		if not campaign.acquire_passive(target, right.rarity): return false
	for key: String in preserved:
		# Never silently sacrifice a second passive via a conflict, replacement or
		# lost prerequisite. A native bonus upgrading a preserved passive is fine.
		if not campaign.has_passive(key): return false
		if campaign.catalog.rarities.find(campaign.passives[key]) < campaign.catalog.rarities.find(preserved[key]):
			return false
		if valid_before[key] and not _requirements_hold(campaign, key): return false
	if not campaign.has_passive(target) or not _requirements_hold(campaign, target): return false
	if campaign.active_items.size() > campaign.item_slot_count(): return false
	return true

func _preview(candidates: Array[Dictionary], indices: Array[int]) -> bool:
	var copy := _shadow()
	for index: int in indices:
		if index < 0 or index >= candidates.size() or not _exchange_one(copy, candidates[index]):
			return false
	return true

func _all_subsets_valid(candidates: Array[Dictionary]) -> bool:
	for mask in range(1, 1 << candidates.size()):
		var indices: Array[int] = []
		for index in candidates.size():
			if mask & (1 << index): indices.append(index)
		if not _preview(candidates, indices): return false
	return true

func _generate() -> void:
	if run.passives.is_empty(): return
	# Separate offer RNG from acquisition RNG. The latter stays fixed during all
	# subset previews, so a selected Trinity result can be validated exactly.
	var picker := RandomNumberGenerator.new()
	picker.seed = run.rng.randi()
	var sources: Array = run.passives.keys()
	var excluded := {}
	while not sources.is_empty() and rows.size() < 3:
		var id: String = sources.pop_at(picker.randi_range(0, sources.size() - 1))
		if excluded.has(id): continue
		var rank: int = run.catalog.rarities.find(run.passives[id])
		if rank < 0: continue
		var tiers := [rank]
		if rank + 1 < run.catalog.rarities.size(): tiers.append(rank + 1)
		var matched := false
		while not tiers.is_empty() and not matched:
			var rarity: String = run.catalog.rarities[tiers.pop_at(picker.randi_range(0, tiers.size() - 1))]
			var targets: Array = run.catalog.passives.keys().filter(func(key: String) -> bool:
				return (not excluded.has(key) and rarity in run.catalog.passives[key].rarities and run.has_required_plant(key) and run.wisdom_can_draw(key, rarity)
					and (key == id and rarity != run.passives[id] or not run.has_passive(key))))
			while not targets.is_empty():
				var target: String = targets.pop_at(picker.randi_range(0, targets.size() - 1))
				var row := {"left": {"id": id, "rarity": run.passives[id]},
					"right": {"id": target, "rarity": rarity}}
				rows.append(row)
				if _all_subsets_valid(rows):
					excluded[id] = true
					excluded[target] = true
					matched = true
					break
				rows.pop_back()

func claim() -> bool:
	if committed: return false
	var indices := chosen.duplicate()
	indices.sort()
	# The unchanged run and RNG were previewed. Recheck immediately before
	# applying the actual acquisitions, in precisely the same order.
	if not _preview(rows, indices): return false
	for index in indices:
		if not _exchange_one(run, rows[index]): return false
	committed = true
	return true

