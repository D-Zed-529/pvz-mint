extends RefCounted
class_name MintBossStoryArt

const MINER := preload("res://assets/combat/miner_emerge.png")
const MINER_STRIDE := preload("res://assets/combat/miner_stride.png")
const MINER_SWING := preload("res://assets/combat/miner_swing.png")
const MINER_REST := preload("res://assets/combat/miner_rest.png")
const MINER_RIDGES := preload("res://assets/combat/miner_burrow_ridges.png")
const MINER_SOIL := preload("res://assets/combat/miner_soil_break.png")
const WRITER := preload("res://assets/combat/writer_walk_porch.png")
const WRITER_INK := preload("res://assets/combat/writer_ink_pose.png")
const WRITER_REACTION := preload("res://assets/combat/writer_reaction.png")
const WRITER_ORDER := [0, 1, 2, 1]
const WRITER_STEP := 6.5
const BURROW_ORDER := [0, 1, 0, 2]
const MINER_STEP := 6.5
const RIDGES := [Rect2(84, 312, 543, 108), Rect2(808, 286, 543, 133), Rect2(1532, 344, 549, 78)]
const SOIL_CROPS := [Rect2(38, 181, 1701, 226), Rect2(177, 507, 343, 277),
	Rect2(667, 559, 225, 208), Rect2(1035, 513, 601, 263)]

# Crop, hip projected onto the ground, consistent standing height, supporting shoe x.
const MINE_POSES := [
	[Rect2(48, 161, 534, 409), Vector2(295, 552), 580, 125],
	[Rect2(657, 10, 561, 560), Vector2(906, 554), 580, 742],
	[Rect2(27, 609, 588, 611), Vector2(320, 1200), 580, 127],
	[Rect2(672, 607, 515, 611), Vector2(959, 1200), 580, 1020],
]
const MINE_HITS := [
	[Rect2(81, 71, 670, 768), Vector2(376, 817), 742, 605],
	[Rect2(873, 102, 857, 737), Vector2(1194, 818), 730, 1408],
]
const MINE_REST := [
	[Rect2(32, 121, 498, 661), Vector2(307, 760), 640, 193],
	[Rect2(589, 178, 521, 605), Vector2(841, 754), 640, 1012],
	[Rect2(1173, 266, 563, 523), Vector2(1452, 765), 640, 1614],
]
const MINE_PASSING := [
	[Rect2(102, 3, 730, 878), Vector2(476, 863), 852, 555],
	[Rect2(954, 35, 728, 844), Vector2(1373, 861), 827, 1493],
]
const WRITER_POSES := [
	[Rect2(72, 11, 386, 471), Vector2(272, 464), 444, 376],
	[Rect2(624, 4, 289, 480), Vector2(771, 466), 451, 715],
	[Rect2(1115, 14, 355, 473), Vector2(1296, 470), 446, 1169],
	[Rect2(131, 524, 314, 495), Vector2(298, 1001), 465, 331],
	[Rect2(638, 520, 266, 499), Vector2(772, 999), 469, 686],
	[Rect2(1149, 521, 273, 495), Vector2(1285, 998), 469, 1294],
]
const INK_POSES := [
	[Rect2(231, 9, 539, 869), Vector2(480, 858), 841, 344],
	[Rect2(1045, 10, 553, 868), Vector2(1300, 858), 840, 1171],
]
const REACTION_POSES := [
	[Rect2(46, 21, 539, 850), Vector2(291, 850), 825, 198],
	[Rect2(608, 46, 513, 825), Vector2(827, 850), 825, 887],
	[Rect2(1164, 265, 585, 607), Vector2(1459, 851), 825, 1502],
]

static var mine: Array[Dictionary] = []
static var mine_hits: Array[Dictionary] = []
static var mine_rest: Array[Dictionary] = []
static var mine_passing: Array[Dictionary] = []
static var ridges: Array[AtlasTexture] = []
static var soil: Array[AtlasTexture] = []
static var writer: Array[Dictionary] = []
static var ink: Array[Dictionary] = []
static var reactions: Array[Dictionary] = []

static func miner_rise(late: bool) -> Dictionary:
	if mine.is_empty(): mine = _poses(MINER, MINE_POSES)
	return mine[int(late)]

static func miner_stride(distance: float) -> Dictionary:
	if mine.is_empty(): mine = _poses(MINER, MINE_POSES)
	if mine_passing.is_empty(): mine_passing = _poses(MINER_STRIDE, MINE_PASSING)
	var phase := posmod(floori(distance / MINER_STEP), 4)
	return mine[3 - (phase >> 1)] if phase % 2 == 0 else mine_passing[phase >> 1]

static func miner_swing(contact: bool) -> Dictionary:
	if mine_hits.is_empty(): mine_hits = _poses(MINER_SWING, MINE_HITS)
	return mine_hits[int(contact)]

static func miner_rest(index: int) -> Dictionary:
	if mine_rest.is_empty(): mine_rest = _poses(MINER_REST, MINE_REST)
	return mine_rest[index]

static func miner_burrow(distance: float) -> AtlasTexture:
	if ridges.is_empty():
		for crop: Rect2 in RIDGES:
			var frame := AtlasTexture.new()
			frame.atlas = MINER_RIDGES
			frame.region = crop
			frame.filter_clip = true
			ridges.append(frame)
	return ridges[BURROW_ORDER[posmod(floori(distance / 13.0), BURROW_ORDER.size())]]

static func miner_soil(kind: int) -> AtlasTexture:
	if soil.is_empty():
		for crop: Rect2 in SOIL_CROPS:
			var frame := AtlasTexture.new()
			frame.atlas = MINER_SOIL
			frame.region = crop
			frame.filter_clip = true
			soil.append(frame)
	return soil[kind]

static func writer_stride(distance: float) -> Dictionary:
	if writer.is_empty(): writer = _poses(WRITER, WRITER_POSES)
	return writer[WRITER_ORDER[floori(distance / WRITER_STEP) % WRITER_ORDER.size()]]

static func writer_walk() -> Array[Dictionary]:
	if writer.is_empty(): writer = _poses(WRITER, WRITER_POSES)
	return writer.slice(0, 3)

static func writer_door() -> Array[Dictionary]:
	if writer.is_empty(): writer = _poses(WRITER, WRITER_POSES)
	return writer.slice(3, 6)

static func writer_mark(contact: bool) -> Dictionary:
	if ink.is_empty(): ink = _poses(WRITER_INK, INK_POSES)
	return ink[int(contact)]

static func writer_reaction(index: int) -> Dictionary:
	if reactions.is_empty(): reactions = _poses(WRITER_REACTION, REACTION_POSES)
	return reactions[index]

static func _poses(sheet: Texture2D, spec: Array) -> Array[Dictionary]:
	var frames: Array[Dictionary] = []
	for row: Array in spec:
		var texture := AtlasTexture.new()
		texture.atlas = sheet
		texture.region = row[0]
		texture.filter_clip = true
		var origin: Vector2 = row[1]
		frames.append({"texture": texture, "origin": origin - texture.region.position,
			"span": row[2], "shoe": float(row[3]) - origin.x})
	return frames
