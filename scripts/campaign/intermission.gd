extends RefCounted
class_name MintIntermission

var run: MintRun
var offers: Dictionary
var selected_kind := ""
var selected_key := ""
var catalog_selected := false

func _init(campaign: MintRun, restored: Dictionary = {}) -> void:
	run = campaign
	if restored.is_empty():
		run.enter_shop()
		offers = run.generate_shop()
	else:
		offers = restored

func has_offer(offer: Dictionary) -> bool:
	# Equal copies, even of a locked listing, are stale after a refresh.
	var shelf := "items" if offer.get("kind") == "item" else "passives"
	for current: Dictionary in offers.get(shelf, []):
		if is_same(offer, current): return true
	return false

func buy(offer: Dictionary) -> bool:
	if not has_offer(offer): return false
	if not run.buy_offer(offer): return false
	offer.sold = true
	if offer.kind == "passive":
		run.reprice_shop_offers(offers)
	return true

func refresh() -> bool:
	if not run.pay_refresh(): return false
	offers = run.generate_shop()
	return true

func pick(kind: String, key: String) -> void:
	if selected_kind == kind and selected_key == key and kind == "passive":
		clear_selection()
		return
	selected_kind = kind
	selected_key = key
	catalog_selected = kind == "item" and key.begins_with("shopping_catalog|")

func clear_selection() -> void:
	selected_kind = ""
	selected_key = ""
	catalog_selected = false

func discard() -> bool:
	if selected_kind != "item" or not run.active_items.erase(selected_key): return false
	clear_selection()
	return true

func can_use_item(key: String) -> bool:
	if not run.active_items.has(key): return false
	match key.get_slice("|", 0):
		"lucky_coin": return true
		"shopping_catalog": return _catalog_limit(_catalog_candidates().size(), key) > 0
		_: return false

func use_selected_coin() -> int:
	if selected_kind != "item": return -1
	var gained := MintItems.use_lucky_coin(run, selected_key)
	if gained >= 0: clear_selection()
	return gained

func sell() -> int:
	var was_passive := selected_kind == "passive"
	var gained := run.sell_owned(selected_kind, selected_key) if selected_key != "" else 0
	if gained > 0:
		if was_passive: run.reprice_shop_offers(offers)
		clear_selection()
	return gained

func _catalog_candidates() -> Array:
	var candidates := []
	for shelf: String in offers:
		for index in offers[shelf].size():
			var offer: Dictionary = offers[shelf][index]
			if not offer.get("sold", false) and not run.is_shop_offer_locked(offer):
				candidates.append([shelf, index])
	return candidates

func _catalog_limit(available: int, key: String = "") -> int:
	var active_key := selected_key if key.is_empty() else key
	var rarity := active_key.get_slice("|", 1)
	var qty: int = run.catalog.value(run.catalog.items.shopping_catalog, rarity)
	return available if qty >= 4 else mini(qty, available)

func catalog_target_count() -> int:
	if not catalog_selected or not run.active_items.has(selected_key): return 0
	return _catalog_limit(_catalog_candidates().size())

func apply_catalog() -> bool:
	if not catalog_selected or not run.active_items.has(selected_key): return false
	var candidates := _catalog_candidates()
	var count := _catalog_limit(candidates.size())
	var success := false
	for step in count:
		var pick_at: Array = candidates.pop_at(run.rng.randi_range(0, candidates.size() - 1))
		var shelf: String = pick_at[0]
		var excluded := {}
		for current: Dictionary in offers[shelf]:
			if shelf == "items":
				excluded[run.item_key(current.id, current.rarity)] = true
			else:
				for rank: String in run.catalog.rarities: excluded[run.item_key(current.id, rank)] = true
		var next_offer := run.roll_shop_offer("item" if shelf == "items" else "passive", excluded)
		if not next_offer.is_empty():
			offers[shelf][pick_at[1]] = next_offer
			success = true
	if success:
		run.achievement_stats["used_active_items"] = true
		MintItems.consume(run, selected_key)
		if not run.active_items.has(selected_key): clear_selection()
		else: catalog_selected = false
	return success
