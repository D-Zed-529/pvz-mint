extends RefCounted
class_name MintMaterials

const SET := preload("res://assets/ui/garden_materials.png")
const HARVEST_SUPPLIES := preload("res://assets/portraits_v2/items/harvest_supply_icons.png")
const FORGED_WRENCH := preload("res://assets/portraits_v2/items/wrench_forged.png")
const SMALL_EMBLEMS := {
	"item:watering_can": [preload("res://assets/portraits_v2/items/watering_can_compact.png"), Rect2(64, 7, 1130, 1212)],
	"passive:ice_pea": [preload("res://assets/ui/frozen_pea_compact.png"), Rect2(134, 144, 958, 971)],
	"passive:fire_pea": [preload("res://assets/ui/fire_pea_compact.png"), Rect2(120, 85, 1118, 914)],
	"item:coin_magnet": [preload("res://assets/portraits_v2/items/coin_magnet_compact.png"), Rect2(62, 58, 1108, 1073)],
	"item:copy_glove": [preload("res://assets/portraits_v2/items/copy_glove_compact.png"), Rect2(4, 3, 1238, 1250)],
}
const FREE_TICKET := preload("res://assets/ui/free_purchase_ticket.png")
const FREE_TICKET_REGIONS := {"free_purchase": Rect2(37, 53, 1441, 898)}
const PUMPKIN_BADGE := preload("res://assets/portraits_v2/items/pumpkin_shield_badge.png")
const FIELD_TOOLS := preload("res://assets/portraits_v2/items/field_tools_badges.png")
const ITEM_EMBLEMS := {
	"pumpkin": [PUMPKIN_BADGE, Rect2(59, 28, 1229, 1073)],
	"sun_battery": [HARVEST_SUPPLIES, Rect2(218, 31, 501, 834)],
	"fertilizer": [HARVEST_SUPPLIES, Rect2(927, 30, 750, 807)],
	"melon_meteor": [FIELD_TOOLS, Rect2(26, 5, 670, 690)],
	"time_hourglass": [FIELD_TOOLS, Rect2(827, 23, 517, 666)],
	"lucky_coin": [FIELD_TOOLS, Rect2(1522, 35, 633, 661)],
}
const ELEMENTAL_STARS := preload("res://assets/ui/elemental_star_badges.png")
const FUSED_SEED := preload("res://assets/ui/fused_seed_badge.png")
const FUSED_SEED_REGIONS := {"ice_fire": Rect2(269, 63, 953, 880)}
const ELEMENTAL_REGIONS := {
	"star_fire": Rect2(50, 43, 836, 807),
	"star_ice": Rect2(981, 101, 746, 706),
}
const BADGE_ATLAS := preload("res://assets/ui/standalone_badges_r03.png")
const LAWN_DRIVER := preload("res://assets/ui/lawn_driver_mower.png")
const LAWN_DRIVER_REGION := {"lawn_driver": Rect2(175, 13, 1166, 984)}
const BADGE_REGIONS := {
	"supermarket": Rect2(1058, 75, 422, 410),
	"pepper_afterheat": Rect2(575, 558, 384, 418),
	"mini_cherry": Rect2(1053, 585, 423, 382),
}
const CORN_BADGES := preload("res://assets/ui/corn_badges.png")
const CORN_REGIONS := {
	"plump_corn": Rect2(87, 80, 399, 379),
	"butter_time": Rect2(520, 33, 423, 440),
	"triple_corn": Rect2(1037, 34, 433, 414),
	"corn_harvest": Rect2(73, 530, 412, 436),
	"popcorn_corn": Rect2(514, 545, 498, 390),
}
const IMPACT_BADGES := preload("res://assets/ui/impact_badges.png")
const GROUNDWORK := preload("res://assets/ui/groundwork_badges.png")
const GROUNDWORK_REGIONS := {
	"big_squash": Rect2(91, 6, 837, 754), "rooted": Rect2(1096, 46, 727, 707),
}
const IMPACT_REGIONS := {
	"cherry_nuke": Rect2(1029, 39, 489, 460),
	"second_blast": Rect2(16, 594, 481, 360),
	"potato_fertilizer": Rect2(550, 539, 429, 453),
	"coin_expert": Rect2(1058, 547, 438, 444),
}
const SIGNAL_BADGES := preload("res://assets/ui/signal_badges.png")
const SIGNAL_REGIONS := {
	"high_risk_mine": Rect2(597, 4, 654, 564),
}
const GARDEN_CHAIN_BADGES := preload("res://assets/ui/garden_chain_badges.png")
const GARDEN_CHAIN_REGIONS := {
	"auto_collect_sun": Rect2(100, 10, 692, 707),
	"potato_chain": Rect2(1137, 87, 922, 614),
}
const HUNTER_BADGES := preload("res://assets/ui/kinetic_hunter_badges.png")
const HUNTER_REGIONS := {
	"boss_hunter": Rect2(82, 2, 732, 755),
	"supersonic_pea": Rect2(1105, 187, 918, 455),
}
const LEDGER_BADGES := preload("res://assets/ui/ledger_badges.png")
const LEDGER_REGIONS := {
	"threepeater": Rect2(60, 70, 533, 532),
	"penny_pincher": Rect2(676, 85, 486, 484),
	"bounty_mark": Rect2(79, 688, 472, 507),
}
const FIELDCRAFT_BADGES := preload("res://assets/ui/fieldcraft_badges.png")
const FIELDCRAFT_REGIONS := {
	"big_stomach": Rect2(92, 63, 464, 535),
	"cheap_starfruit": Rect2(693, 115, 451, 480),
	"pea_critical": Rect2(58, 695, 533, 473),
	"underground_ambush": Rect2(657, 722, 529, 424),
}
const RUSH_BADGES := preload("res://assets/ui/seed_rush_badges.png")
const RUSH_REGIONS := {
	"fast_potato_card": Rect2(22, 90, 582, 451),
	"fast_squash_card": Rect2(657, 46, 556, 510),
	"fast_wallnut_card": Rect2(19, 666, 614, 514),
	"fast_pea_card": Rect2(688, 637, 525, 542),
}
const RIPEN_BADGES := preload("res://assets/ui/ripen_badges.png")
const RIPEN_REGIONS := {
	"dissatisfied": Rect2(75, 73, 493, 513),
	"sun_blessing": Rect2(680, 55, 433, 563),
	"starfruit_can": Rect2(82, 664, 483, 525),
	"piercing_pea": Rect2(659, 716, 520, 450),
}
const MARKET_BADGES := preload("res://assets/ui/market_rush_badges.png")
const MARKET_REGIONS := {
	"membership_card": Rect2(58, 114, 536, 456),
	"fast_cherry_card": Rect2(651, 75, 549, 454),
	"skyward_pepper": Rect2(72, 671, 519, 522),
	"fast_corn_card": Rect2(657, 638, 553, 572),
}
const CHOICE_BADGES := preload("res://assets/ui/choice_badges.png")
const CHOICE_REGIONS := {
	"slow_chew": Rect2(70, 82, 512, 507),
	"fast_jalapeno_card": Rect2(752, 35, 374, 552),
	"choice_problem": Rect2(42, 674, 543, 503),
	"sun_savings": Rect2(736, 668, 441, 545),
}
const STAR_POWER := preload("res://assets/ui/star_power_emblem.png")
const STAR_POWER_REGIONS := {"star_light_boost": Rect2(86, 8, 1184, 1158)}
const COUNTER_BADGES := preload("res://assets/ui/garden_counter_badges.png")
const COUNTER_REGIONS := {
	"pay_to_plant": Rect2(54, 60, 515, 552),
	"homing_squash": Rect2(651, 51, 557, 552),
	"fast_starfruit_card": Rect2(31, 672, 549, 494),
	"trade_genius": Rect2(648, 695, 570, 483),
}
const FLOW_BADGES := preload("res://assets/ui/starflow_badges.png")
const FLOW_REGIONS := {
	"sun_inflation": Rect2(35, 33, 577, 547),
	"star_flow": Rect2(651, 110, 566, 394),
	"imported_cherry": Rect2(60, 655, 512, 531),
	"fast_chomper_card": Rect2(663, 650, 538, 506),
}
const RELAY_BADGES := preload("res://assets/ui/threefold_badges.png")
const RELAY_REGIONS := {
	"trinity": Rect2(45, 58, 550, 541),
	"jiangxi_jalapeno": Rect2(656, 26, 498, 565),
	"satellite_orbit": Rect2(26, 677, 561, 508),
	"stingy_shovel": Rect2(638, 649, 589, 550),
}
const STOCK_BADGES := preload("res://assets/ui/field_stock_badges.png")
const REFILL_BADGE := preload("res://assets/ui/juggler_refill.png")
const REFILL_REGIONS := {"juggler": Rect2(201, 189, 900, 874)}
const STOCK_REGIONS := {
	"pea_pod": Rect2(51, 65, 540, 490),
	"super_wallnut": Rect2(643, 84, 579, 479),
	"tough_nut": Rect2(654, 651, 557, 550),
}
const GROW_BADGES := preload("res://assets/ui/stockroom_badges.png")
const GROW_REGIONS := {
	"calm_jalapeno": Rect2(110, 30, 424, 528),
	"fast_sunflower_card": Rect2(611, 54, 586, 502),
	"charge_shot": Rect2(71, 671, 487, 546),
	"digestive_tablet": Rect2(681, 609, 500, 588),
}
const TRIAGE_BADGES := preload("res://assets/ui/triage_badges.png")
const TRIAGE_REGIONS := {
	"fire_spread": Rect2(48, 27, 549, 539),
	"emergency_repair": Rect2(640, 27, 585, 537),
	"orderly_garden": Rect2(52, 625, 529, 580),
	"shovel_knight": Rect2(636, 614, 584, 595),
}
const DAWN_BADGES := preload("res://assets/ui/dawn_clock_badges.png")
const DAWN_REGIONS := {
	"strategist": Rect2(24, 34, 839, 820),
	"overtime_refusal": Rect2(1070, 74, 644, 743),
}
const SUNWARD_BADGES := preload("res://assets/ui/sunward_badges.png")
const SUNWARD_REGIONS := {
	"morning_light": Rect2(83, 86, 690, 709),
	"princess_knight": Rect2(901, 95, 798, 693),
}
const SEED_LEDGER_BADGES := preload("res://assets/ui/seed_ledger_badges.png")
const SEED_LEDGER_REGIONS := {
	"master_gardener": Rect2(54, 53, 553, 537),
	"financial_expert": Rect2(645, 50, 554, 551),
	"sharpshooter": Rect2(55, 673, 538, 508),
	"freeze_shatter": Rect2(651, 643, 540, 552),
}
const BAZAAR_PASSES := preload("res://assets/ui/bazaar_passes.png")
const BAZAAR_REGIONS := {
	"refresh_ticket": Rect2(25, 111, 584, 443), "last_stand": Rect2(708, 25, 425, 584),
	"five_flora": Rect2(34, 656, 578, 561), "prepared_choice": Rect2(689, 658, 506, 554),
}
const EMBLEM_SHEETS := [
	[preload("res://assets/portraits_v2/plants/wallnut_thorn.png"), {"thorn_nut": Rect2(55, 0, 1144, 1254)}],
	[LAWN_DRIVER, LAWN_DRIVER_REGION], [GROUNDWORK, GROUNDWORK_REGIONS], [BADGE_ATLAS, BADGE_REGIONS], [FUSED_SEED, FUSED_SEED_REGIONS],
	[FREE_TICKET, FREE_TICKET_REGIONS],
	[CORN_BADGES, CORN_REGIONS], [IMPACT_BADGES, IMPACT_REGIONS],
	[SIGNAL_BADGES, SIGNAL_REGIONS], [HUNTER_BADGES, HUNTER_REGIONS], [LEDGER_BADGES, LEDGER_REGIONS], [FIELDCRAFT_BADGES, FIELDCRAFT_REGIONS],
	[GARDEN_CHAIN_BADGES, GARDEN_CHAIN_REGIONS],
	[RUSH_BADGES, RUSH_REGIONS], [RIPEN_BADGES, RIPEN_REGIONS],
	[MARKET_BADGES, MARKET_REGIONS], [CHOICE_BADGES, CHOICE_REGIONS], [STAR_POWER, STAR_POWER_REGIONS],
	[COUNTER_BADGES, COUNTER_REGIONS], [FLOW_BADGES, FLOW_REGIONS], [RELAY_BADGES, RELAY_REGIONS],
	[STOCK_BADGES, STOCK_REGIONS], [REFILL_BADGE, REFILL_REGIONS], [GROW_BADGES, GROW_REGIONS],
	[TRIAGE_BADGES, TRIAGE_REGIONS], [DAWN_BADGES, DAWN_REGIONS], [SUNWARD_BADGES, SUNWARD_REGIONS],
	[SEED_LEDGER_BADGES, SEED_LEDGER_REGIONS],
	[BAZAAR_PASSES, BAZAAR_REGIONS],
]
const UI := {
	"green_button": Rect2(5, 212, 493, 159), "shelf": Rect2(518, 244, 500, 102),
	"sign": Rect2(1034, 212, 496, 155), "pouch": Rect2(9, 664, 491, 236),
	"book": Rect2(524, 582, 488, 345), "button": Rect2(1030, 696, 502, 150)
}
static var badges: Dictionary = {}
static var small_badges: Dictionary = {}
static var harvest_tools: Dictionary = {}
static var tool_skin: Dictionary = {}
static var pale_wood: ShaderMaterial

static func art(key: String) -> Texture2D:
	var result := AtlasTexture.new()
	result.atlas = SET
	result.region = UI[key]
	result.filter_clip = true
	return result

static func decorate(parent: Node, key: String, box: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = art(key)
	if key == "sign":
		if pale_wood == null:
			pale_wood = ShaderMaterial.new()
			pale_wood.shader = preload("res://ui/shaders/pale_wood.gdshader")
		picture.material = pale_wood
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = box.position
	picture.size = box.size
	parent.add_child(picture)
	return picture

static func wood_tool(button: Button) -> void:
	if tool_skin.is_empty():
		var frame := MintCard.frame_texture("slot")
		for key: String in ["normal", "hover", "pressed", "disabled"]:
			var box := StyleBoxTexture.new()
			box.texture = frame
			box.modulate_color = {"normal": Color.WHITE, "hover": Color(1.25, 1.16, 1.02),
				"pressed": Color(0.80, 0.85, 0.68), "disabled": Color(0.52, 0.51, 0.44)}[key]
			tool_skin[key] = box
	for key: String in tool_skin:
		button.add_theme_stylebox_override(key, tool_skin[key])
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("#f6daad"))
	button.add_theme_color_override("font_disabled_color", Color("#8e785a"))
	button.add_theme_color_override("font_outline_color", Color("#2d2015"))

static func compact_emblem(kind: String, id: String) -> Texture2D:
	var key := kind + ":" + id
	if not SMALL_EMBLEMS.has(key): return emblem(kind, id)
	if not small_badges.has(key):
		var texture := AtlasTexture.new()
		texture.atlas = SMALL_EMBLEMS[key][0]
		texture.region = SMALL_EMBLEMS[key][1]
		texture.filter_clip = true
		small_badges[key] = texture
	return small_badges[key]

static func emblem(kind: String, id: String) -> Texture2D:
	if kind == "item":
		if id == "garlic": return Library.plant_art(id)
		if id == "wrench": return FORGED_WRENCH
		if ITEM_EMBLEMS.has(id):
			if not harvest_tools.has(id):
				var tool := AtlasTexture.new()
				tool.atlas = ITEM_EMBLEMS[id][0]
				tool.region = ITEM_EMBLEMS[id][1]
				tool.filter_clip = true
				harvest_tools[id] = tool
			return harvest_tools[id]
		var art_path := "res://assets/portraits_v2/items/item_%s.png" % id
		if not ResourceLoader.exists(art_path): art_path = "res://assets/effects/item_%s.png" % id
		return load(art_path) as Texture2D
	if not badges.has(id):
		var standalone := "res://assets/ui/passive_badges/%s.png" % id
		if not ResourceLoader.exists(standalone):
			standalone = "res://assets/ui/passive_badges/%s.svg" % id
		if ResourceLoader.exists(standalone):
			badges[id] = load(standalone) as Texture2D
			return badges[id]
		for source: Array in EMBLEM_SHEETS:
			if not source[1].has(id): continue
			var badge := AtlasTexture.new()
			badge.atlas = source[0]
			badge.region = source[1][id]
			badge.filter_clip = true
			badges[id] = badge
			return badge
		var recipe: Array = Library.catalog.buff_icon_recipes[id]
		if recipe.size() == 1:
			badges[id] = _symbol(recipe[0])
		else:
			var combined := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
			var primary := _sized_symbol(recipe[0], 102 if recipe.size() == 2 else 122)
			var center := Vector2i(51, 55) if recipe.size() == 2 else Vector2i(64, 64)
			combined.blend_rect(primary, Rect2i(Vector2i.ZERO, primary.get_size()), center - Vector2i(Vector2(primary.get_size()) * 0.5))
			if recipe.size() == 2:
				for y in range(62, 126):
					for x in range(62, 126):
						var distance := Vector2(x - 94, y - 94).length()
						if distance <= 30.5:
							var tint := Color("#ca9a55") if distance >= 26.0 else Color("#59442c")
							tint.a = minf(1.0, 31.0 - distance)
							combined.set_pixel(x, y, tint)
				var accent := _sized_symbol(recipe[1], 47)
				combined.blend_rect(accent, Rect2i(Vector2i.ZERO, accent.get_size()), Vector2i(94, 94) - Vector2i(Vector2(accent.get_size()) * 0.5))
			badges[id] = ImageTexture.create_from_image(combined)
	return badges[id]

static func _symbol(id: String) -> Texture2D:
	if id.begins_with("plant:"): return Library.plant_art(id.trim_prefix("plant:"))
	if id.begins_with("zombie:"): return Library.zombie_art(id.trim_prefix("zombie:"))
	if id.begins_with("buff_"): return load("res://assets/portraits_v2/buffs/%s.png" % id) as Texture2D
	if ELEMENTAL_REGIONS.has(id):
		var glyph := AtlasTexture.new()
		glyph.atlas = ELEMENTAL_STARS
		glyph.region = ELEMENTAL_REGIONS[id]
		glyph.filter_clip = true
		return glyph
	return Library.effect_art(id)

static func _sized_symbol(id: String, max_size: int) -> Image:
	var raw := _symbol(id).get_image()
	var cropped := raw.get_region(raw.get_used_rect())
	cropped.convert(Image.FORMAT_RGBA8)
	var scale := max_size / float(maxi(cropped.get_width(), cropped.get_height()))
	cropped.resize(maxi(1, roundi(cropped.get_width() * scale)), maxi(1, roundi(cropped.get_height() * scale)), Image.INTERPOLATE_LANCZOS)
	return cropped
