extends Node
## Shared resources are released by Godot when the owning scenes go away.

const SPLIT_PEAS := preload("res://assets/combat/peas_split_tiered.png")
const THREE_DOUBLE_SPLIT := preload("res://assets/combat/pea_three_double_split.png")
const FRONT_PEAS := preload("res://assets/combat/peas_three_front.png")
const FRONT_PAIR := preload("res://assets/combat/pea_three_front_pairs.png")
const DOUBLE_SPLIT := preload("res://assets/combat/pea_double_split.png")
const GATLING_SOLO := preload("res://assets/combat/pea_gatling_solo.png")
const GATLING_SPLIT := preload("res://assets/combat/pea_gatling_split.png")
const PEA_AND_FROST := preload("res://assets/combat/pea_and_frost_looks.png")
const COLD_PEPPER := preload("res://assets/combat/pepper_blue_rim.png")
const PEPPER_AND_STAR := preload("res://assets/combat/pepper_and_star.png")
const FANGS_AND_CORN := preload("res://assets/combat/field_fangs_and_corn.png")
const STAPLES := preload("res://assets/combat/garden_staples.png")
const CHERRY_PAIR := preload("res://assets/combat/cherry_pair.png")
const SQUASH_REST := preload("res://assets/combat/squash_resting.png")
const POTATO_STAGES := preload("res://assets/combat/potato_mine_stages.png")
const GARLIC := preload("res://assets/combat/garlic_grounded.png")
const SPIKEWEED := preload("res://assets/combat/spikeweed_rosette.png")
const FRONT_REGIONS := {
	"peashooter_threepeater": Rect2(30, 96, 700, 795),
	"peashooter_threepeater_double": Rect2(770, 96, 715, 795),
}
const SPLIT_REGIONS := {
	"peashooter_threepeater_split": Rect2(10, 3, 695, 717),
	"peashooter_threepeater_gatling_split": Rect2(1458, 0, 700, 720),
}

var catalog := MintCatalog.from_baseline()
var plant_portraits: Dictionary = {}

func plant_art(id: String) -> Texture2D:
	match id:
		"pumpkin":
			return MintPlantCombatArt.pumpkin_pose(0)
		"wallnut":
			return MintPlantCombatArt.guard_pose(0, 0)
		"wallnut_thorn":
			return MintPlantCombatArt.guard_pose(1, 0)
		"wallnut_tall_thorn":
			return load("res://assets/portraits_v2/plants/wallnut_tall_thorn.png") as Texture2D
		"wallnut_tall":
			const TALL_SHELL := "res://assets/portraits_v2/plants/wallnut_tall.png"
			if ResourceLoader.exists(TALL_SHELL): return load(TALL_SHELL) as Texture2D
			return MintPlantCombatArt.guard_pose(0, 0)
		"watermelon":
			return load("res://assets/combat/watermelon_painted_portrait.png") as Texture2D
		"corn_thrower":
			return _plant_portrait(id, FANGS_AND_CORN, Rect2(61, 36, 928, 745))
		"chomper":
			return _plant_portrait(id, FANGS_AND_CORN, Rect2(1118, 8, 630, 769))
		"cherry_bomb":
			return _plant_portrait(id, CHERRY_PAIR, Rect2(43, 28, 1165, 1157))
		"squash":
			return _plant_portrait(id, SQUASH_REST, Rect2(65, 11, 1125, 1229))
		"chomper_double":
			# Cards, drag previews and lifecycle effects use the same two halves
			# as the field. Composite once from the actual single portrait.
			if not plant_portraits.has(id):
				# Headless renderers can return the cached backing image.
				var single: Image = MintPlantCombatArt.pair_head(plant_art("chomper")).get_image().duplicate()
				var gap := roundi(single.get_width() * MintPlantCombatArt.PAIR_SPACING)
				single.convert(Image.FORMAT_RGBA8)
				var pair := Image.create_empty(single.get_width() + gap, single.get_height(), false, Image.FORMAT_RGBA8)
				var mid := pair.get_width() >> 1
				var neck: Image = MintPlantCombatArt.PAIR_NECK.get_image().duplicate()
				neck.convert(Image.FORMAT_RGBA8)
				neck.resize(215, 438, Image.INTERPOLATE_LANCZOS)
				var neck_rect := Rect2i(Vector2i.ZERO, neck.get_size())
				pair.blend_rect(neck, neck_rect, Vector2i(mid + 40, 284))
				neck.flip_x()
				pair.blend_rect(neck, neck_rect, Vector2i(mid - 40 - neck.get_width(), 284))
				var leaves: Image = MintPlantCombatArt.PAIR_LEAVES.get_image().duplicate()
				leaves.convert(Image.FORMAT_RGBA8)
				leaves.resize(715, 308, Image.INTERPOLATE_LANCZOS)
				pair.blend_rect(leaves, Rect2i(Vector2i.ZERO, leaves.get_size()), Vector2i(mid - 357, 461))
				var rect := Rect2i(Vector2i.ZERO, single.get_size())
				pair.blend_rect(single, rect, Vector2i(gap, 0))
				single.flip_x()
				pair.blend_rect(single, rect, Vector2i.ZERO)
				return _plant_portrait(id, ImageTexture.create_from_image(pair), Rect2(Vector2.ZERO, pair.get_size()))
			return plant_portraits[id]
		"chomper_full":
			# Restored and untracked plants use the same digest pose as the battle rig.
			return MintPlantCombatArt.chomp_pose(2)
		"garlic":
			return _plant_portrait(id, GARLIC, Rect2(41, 26, 1175, 1164))
		"peashooter":
			return _plant_portrait(id, STAPLES, Rect2(77, 36, 670, 734))
		"sunflower_twin":
			return _plant_portrait(id, STAPLES, Rect2(1024, 13, 848, 764))
		"potato_mine_buried":
			return _plant_portrait(id, POTATO_STAGES, Rect2(44, 268, 891, 492))
		"potato_mine":
			return _plant_portrait(id, POTATO_STAGES, Rect2(1047, 53, 892, 708))
		"spikeweed":
			return _plant_portrait(id, SPIKEWEED, Rect2(39, 9, 2093, 695))
		"peashooter_double_split":
			return _plant_portrait(id, DOUBLE_SPLIT, Rect2(99, 2, 1236, 1005))
		"peashooter_threepeater_double_split":
			return _plant_portrait(id, THREE_DOUBLE_SPLIT, Rect2(7, 76, 1058, 1244))
		"peashooter_gatling":
			return _plant_portrait(id, GATLING_SOLO, Rect2(154, 16, 956, 1198))
		"peashooter_gatling_split":
			return _plant_portrait(id, GATLING_SPLIT, Rect2(108, 9, 1204, 1014))
		"peashooter_split":
			return _plant_portrait(id, PEA_AND_FROST, Rect2(68, 80, 647, 584))
		"peashooter_double":
			return load("res://assets/portraits_v2/plants/peashooter_double_refresh.png") as Texture2D
		"jalapeno":
			return _plant_portrait(id, PEPPER_AND_STAR, Rect2(164, 12, 441, 862))
		"starfruit":
			return _plant_portrait(id, PEPPER_AND_STAR, Rect2(697, 136, 1005, 681))
		"jalapeno_calm":
			return _plant_portrait(id, COLD_PEPPER, Rect2(164, 70, 701, 1327))
	var front_key := id.trim_suffix("_spread")
	if front_key == "peashooter_threepeater_gatling":
		return _plant_portrait(front_key, FRONT_PEAS, Rect2(1453, 3, 660, 704))
	if FRONT_REGIONS.has(front_key): return _plant_portrait(front_key, FRONT_PAIR, FRONT_REGIONS[front_key])
	if SPLIT_REGIONS.has(id): return _plant_portrait(id, SPLIT_PEAS, SPLIT_REGIONS[id])
	return load("res://assets/portraits_v2/plants/%s.png" % id) as Texture2D

func _plant_portrait(id: String, sheet: Texture2D, region: Rect2) -> AtlasTexture:
	if not plant_portraits.has(id):
		var crop := AtlasTexture.new()
		crop.atlas = sheet
		crop.region = region
		crop.filter_clip = true
		plant_portraits[id] = crop
	return plant_portraits[id]

func zombie_art(id: String) -> Texture2D:
	if id in ["imp", "exploder", "gargantuar"]: return MintZombieVisuals.preview(id, id)
	if id in ["miner", "writer", "writer_writing"]: return MintZombieVisuals.preview(id.trim_suffix("_writing"), id)
	if id in ["zombie", "conehead", "buckethead", "newspaper"]:
		return MintWalkerVisual.portrait("normal" if id == "zombie" else id)
	return load("res://assets/portraits_v2/zombies/%s.png" % id) as Texture2D

func effect_art(id: String) -> Texture2D:
	return load("res://assets/effects/%s.png" % id) as Texture2D
