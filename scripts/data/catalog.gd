extends Resource
class_name MintCatalog
## Static definitions shared by the campaign, battle simulation and views.

@export var tuning: Dictionary
@export var plants: Dictionary
@export var enemies: Dictionary
@export var passives: Dictionary
@export var items: Dictionary
@export var buff_icon_recipes: Dictionary
@export var passive_plants: Dictionary
# Families of plants whose normal attacks launch a persistent projectile.
# Include new projectile plants here so both reward eligibility and kill attribution learn them.
@export var projectile_plant_classes: Dictionary
# A normally non-shooting plant may acquire a firing role through a passive.
@export var projectile_plant_requirements: Dictionary
@export var rarities: Array
@export var rarity_names: Dictionary
@export var rarity_colors: Dictionary
@export var rarity_weights: Dictionary
@export var passive_prices: Dictionary
@export var item_prices: Dictionary

static func from_baseline() -> MintCatalog:
	var definitions: Dictionary = normalize_json_numbers(JSON.parse_string(
		FileAccess.get_file_as_string("res://data/baseline.json")))
	var catalog := MintCatalog.new()
	for field: String in definitions:
		if field != "baseline":
			catalog.set(field, definitions[field])
	return catalog

func is_projectile_plant(id: String, active_passives: Dictionary = {}) -> bool:
	if not projectile_plant_classes.has(id): return false
	var requirement := str(projectile_plant_requirements.get(id, ""))
	return requirement.is_empty() or active_passives.has(requirement)

func value(definition: Dictionary, rarity: String) -> Variant:
	return definition.values[definition.rarities.find(rarity)]

func description(definition: Dictionary, rarity: String) -> String:
	var amount: Variant = value(definition, rarity)
	var label := "%d～%d" % [amount[0], amount[1]] if amount is Array else str(amount)
	var percent := label if amount is Array else str(int(float(amount) * 100.0))
	var text: String = definition.get("description_by_rarity", {}).get(rarity, definition.description)
	return text.format({"value": label, "percent": percent})

# JSON represents every number as a float. Restore integer keys and indices.
static func normalize_json_numbers(value: Variant) -> Variant:
	if value is Dictionary:
		for key in value:
			value[key] = normalize_json_numbers(value[key])
	elif value is Array:
		for i in value.size():
			value[i] = normalize_json_numbers(value[i])
	elif value is float and value == roundf(value):
		return int(value)
	return value




