extends RefCounted
class_name MintReward

var run: MintRun
var offers: Array
var chosen: Array[int] = []
var limit: int
var refreshes: int
var gold := false
var elite := false

func _init(campaign: MintRun, forced_gold: bool, forced_purple: bool = false, remembered: Variant = null) -> void:
	run = campaign
	gold = forced_gold
	elite = forced_purple
	var count := 3 if gold else 3 + int(run.passive_value("prepared_choice"))
	if remembered is Dictionary:
		offers = remembered.get("offers", []).duplicate(true)
	elif remembered is Array:
		offers = remembered.duplicate(true)
	elif elite:
		offers = run.generate_elite_passive_offers(count)
	else:
		offers = run.generate_passive_offers(count, "gold" if gold else "")
	limit = mini(offers.size(), 1 if gold else 1 + int(run.passive_value("choice_problem")))
	refreshes = 0 if gold or elite else int(run.passive_value("dissatisfied"))
	if remembered is Dictionary:
		refreshes = clampi(int(remembered.get("refreshes", refreshes)), 0, refreshes)
		for index: Variant in remembered.get("chosen", []):
			if int(index) >= 0 and int(index) < offers.size() and int(index) not in chosen and chosen.size() < limit:
				toggle(int(index))

func to_dict() -> Dictionary:
	return {"offers": offers.duplicate(true), "chosen": chosen.duplicate(), "refreshes": refreshes}

func _offers_conflict(a: Dictionary, b: Dictionary) -> bool:
	if a.id == b.id: return true
	var da: Dictionary = run.catalog.passives.get(a.id, {})
	var db: Dictionary = run.catalog.passives.get(b.id, {})
	if da.get("replaces", "") == b.id or db.get("replaces", "") == a.id: return true
	if b.id in da.get("conflicts", []) and not run._compatible_conflict(a.id, b.id): return true
	if a.id in db.get("conflicts", []) and not run._compatible_conflict(b.id, a.id): return true
	return false

func toggle(index: int) -> void:
	if index < 0 or index >= offers.size(): return
	if index in chosen:
		chosen.erase(index)
	elif limit > 0:
		var incoming: Dictionary = offers[index]
		for existing in chosen.duplicate():
			if _offers_conflict(incoming, offers[existing]):
				chosen.erase(existing)
		if chosen.size() >= limit: chosen.pop_front()
		chosen.append(index)

func reload() -> bool:
	if refreshes <= 0: return false
	refreshes -= 1
	chosen.clear()
	offers = run.generate_passive_offers(offers.size())
	return true

func claim() -> bool:
	if chosen.is_empty(): return false
	# Resolve explicit picks before random grants, regardless of click order.
	var guaranteed := {}
	var trinity_rank := ""
	for index in chosen:
		var offer: Dictionary = offers[index]
		if not run._can_grant_passive(offer.id, offer.rarity): return false
		if offer.id == "trinity":
			trinity_rank = offer.rarity
		else:
			guaranteed[offer.id] = offer.rarity
	for id: String in guaranteed:
		if not run.acquire_passive(id, guaranteed[id]): return false
	if not trinity_rank.is_empty():
		if not run.acquire_passive("trinity", trinity_rank, guaranteed): return false
	chosen.clear()
	return true
