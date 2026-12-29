extends RefCounted
## In the same order as the selected painted leaves, from first sprout to crown.
const NODES := preload("res://data/wisdom_tree.json")

static func nodes() -> Array:
	return NODES.data

static func effects(flags: Dictionary) -> Dictionary:
	var out := {"purple": 0, "gold": 0, "shop": 0, "shop_locks": 0, "sun": 0, "abilities": {}}
	for leaf: Dictionary in nodes():
		if flags.get(leaf.id, false) != true: continue
		match leaf.kind:
			"purple": out.purple += 1
			"fortune":
				out.purple += 1
				out.gold += 1
			"shop": out.shop += 2
			"shop_lock": out.shop_locks += 1
			"sun": out.sun += 25
			"ability": out.abilities[leaf.ability] = true
	return out

static func requires_upgrade(id: String, rarity: String) -> bool:
	if rarity != "gold": return false
	for leaf: Dictionary in nodes():
		if leaf.kind == "ability" and leaf.ability == id: return true
	return false
