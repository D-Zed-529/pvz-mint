extends RefCounted
class_name MintSeedLooks

const STAR_FINISH := preload("res://ui/shaders/seed_element.gdshader")
const PlantPigment := preload("res://scripts/ui/plant_pigment.gd")
static var textures := {}
static var finishes := {}

static func portrait(id: String, run: MintRun) -> String:
	match id:
		"peashooter":
			var rows := run.has_passive("threepeater")
			var split := run.has_passive("split_pea")
			var front := "_gatling" if run.has_passive("gatling_pea") else ("_double" if run.has_passive("double_pea") else "")
			return id + ("_threepeater" if rows else "") + front + ("_split" if split else ("_spread" if rows else ""))
		"sunflower":
			var twin := run.has_passive("twin_sunflower")
			var barrage := run.has_passive("sunflower_seed_barrage")
			if twin and barrage: return "sunflower_twin_barrage"
			if barrage: return "sunflower_barrage"
			return "sunflower_twin" if twin else id
		"chomper": return "chomper_double" if run.has_passive("double_chomper") else id
		"wallnut":
			if run.has_passive("tall_wallnut"): return "wallnut_tall_thorn" if run.has_passive("thorn_nut") else "wallnut_tall"
			return "wallnut_thorn" if run.has_passive("thorn_nut") else id
		"jalapeno": return "jalapeno_calm" if run.has_passive("calm_jalapeno") else id
	return id

static func texture(id: String, run: MintRun) -> Texture2D:
	var key := portrait(id, run)
	if not textures.has(key): textures[key] = Library.plant_art(key)
	return textures[key]

static func display_finish(id: String, run: MintRun, art: Texture2D) -> ShaderMaterial:
	if id == "coffee_shroom" and run.has_passive("sun_shroom"):
		if not finishes.has("sun_shroom"):
			var cap := ShaderMaterial.new()
			cap.shader = PlantPigment.STILL
			cap.set_shader_parameter("sun_cap", true)
			finishes["sun_shroom"] = cap
		return finishes["sun_shroom"]
	var color := element(id, run)
	if id == "peashooter": return PlantPigment.portrait(portrait(id, run), art, pea_color_index(color))
	return finish(color, 0.0, id == "watermelon", id == "starfruit") if not color.is_empty() else PlantPigment.portrait(portrait(id, run), art)

static func pea_color_index(color: String) -> int:
	return int({"ice": 1, "fire": 2, "fusion": 3, "ice_fire": 3}.get(color, 0))

static func element(id: String, run: MintRun) -> String:
	match id:
		"peashooter":
			if run.has_passive("ice_fire"): return "fusion"
			if run.has_passive("fire_pea"): return "fire"
			if run.has_passive("ice_pea"): return "ice"
		"starfruit":
			if run.has_passive("star_fire"): return "fire"
			if run.has_passive("cold_star"): return "ice"
		"watermelon":
			if run.has_passive("hot_watermelon"): return "fire"
			if run.has_passive("ice_watermelon"): return "ice"
			if run.has_passive("alloy_watermelon"): return "alloy"
	return ""

static func finish(kind: String, flash := 0.0, melon := false, starfruit := false) -> ShaderMaterial:
	var tone_id := ["fire", "ice", "alloy"].find(kind)
	if tone_id < 0: return null
	var step := roundi(flash * 20.0)
	var key := Vector4i(tone_id, step, int(melon), int(starfruit))
	if not finishes.has(key):
		var tone := ShaderMaterial.new()
		tone.shader = STAR_FINISH
		tone.set_shader_parameter("shared_palette", pea_color_index(kind) if starfruit else 0)
		tone.set_shader_parameter("dark_tone", Color("#124a6c") if kind == "ice" else Color("#691e12"))
		tone.set_shader_parameter("light_tone", Color("#b8fcff") if kind == "ice" else Color("#ffab58"))
		if melon:
			tone.set_shader_parameter("melon", true)
			tone.set_shader_parameter("dark_tone", Color("#0c2557") if kind == "ice" else Color("#9d171d"))
			tone.set_shader_parameter("light_tone", Color("#65acfb") if kind == "ice" else Color("#ffe16b"))
		if kind == "alloy":
			tone.set_shader_parameter("alloy", true)
			tone.set_shader_parameter("dark_tone", Color("#252830"))
			tone.set_shader_parameter("light_tone", Color("#e5c479"))
		tone.set_shader_parameter("flash", float(step) / 20.0)
		finishes[key] = tone
	return finishes[key]

static func tooltip(id: String, run: MintRun) -> String:
	var keys: Array = {
		"peashooter": ["gatling_pea", "double_pea", "threepeater", "split_pea"],
		"chomper": ["double_chomper", "vanguard_chomp"], "sunflower": ["twin_sunflower", "sunflower_seed_barrage", "latte_coffee"], "wallnut": ["tall_wallnut", "thorn_nut", "sacrifice_spirit"], "squash": ["heavy_squash", "local_quake"], "jalapeno": ["calm_jalapeno"],
		"starfruit": (["star_fire"] if element(id, run) == "fire" else ["cold_star"]) + ["fruit_platter"],
		"watermelon": ["alloy_watermelon", "ice_watermelon", "hot_watermelon", "fruit_platter"],
		"coffee_shroom": ["sun_shroom", "gloom_shroom", "auto_ripen", "hypno_shroom", "free_shroom", "brave_shroom", "double_espresso", "spore_corrosion", "mycelium_network", "dense_fog", "shroom_shield", "spore_spread", "latte_coffee"]
	}.get(id, [])
	var names := PackedStringArray()
	for key: String in keys:
		if run.has_passive(key): names.append(run.catalog.passives[key].name)
	return " · ".join(names)
