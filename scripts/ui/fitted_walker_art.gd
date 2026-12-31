extends RefCounted
class_name MintFittedWalkerArt
## Each frame includes the costume, shadows and fingers over the handle.

# Resolve a sheet when its pose bank is cut. Cached AtlasTextures own the sheet.
const CONE := "res://assets/combat/fitted_cone.png"
const BUCKET := "res://assets/combat/fitted_bucket.png"
const ARMOR_CHEW := "res://assets/combat/armor_chew.png"
const WORKER := "res://assets/combat/fitted_worker_walk.png"
const HELPER_STRIDE := "res://assets/combat/helper_stride.png"
const TRANSFER := "res://assets/combat/reader_worker_transfer.png"
const ANGRY_REACH := [Rect2(953, 6, 705, 868), Vector2(1341, 853), 762, Vector2.ZERO, 1148.0]
const WORKER_CONTACT := "res://assets/combat/worker_grounded_contact.png"
const BUCKET_WORKER_CONTACT := "res://assets/combat/bucket_worker_grounded.png"
const CONE_WORKER_CONTACT := "res://assets/combat/cone_worker_grounded.png"
const WORKER_PASS := "res://assets/combat/armored_workers_passing.png"
const WORN := "res://assets/combat/fitted_worker_worn.png"
const TURN := "res://assets/combat/fitted_walker_turn.png"
const PAPER := "res://assets/combat/fitted_newspaper.png"
const READER_REST := "res://assets/combat/reader_rest.png"
const READER_POSES := [
	[Rect2(77, 0, 539, 724), Vector2(377, 695), 687, Vector2.ZERO, 410.0],
	[Rect2(771, 28, 632, 685), Vector2(1092, 685), 710, Vector2.ZERO, 960.0],
	[Rect2(1568, 73, 531, 651), Vector2(1830, 690), 727, Vector2.ZERO, 1906.0],
]
const PAPER_TURN := "res://assets/combat/fitted_newspaper_turn.png"
const PAPER_PIVOT := "res://assets/combat/fitted_newspaper_pivot.png"
const PAPER_PASSING := "res://assets/combat/fitted_newspaper_passing.png"
const DISCO_LEAD := "res://assets/combat/disco_lead.png"
const DISCO_FINALE := "res://assets/combat/disco_finale.png"
const DISCO_CREW := "res://assets/combat/disco_crew.png"
const CREW_COUNTERSTEP := "res://assets/combat/disco_crew_counterstep.png"
const DISCO_DOOR := "res://assets/combat/disco_door.png"

# Atlas region, foot origin, body height, accessory center, loaded shoe x.
const CONE_OK := [
	[Rect2(159, 1, 387, 507), Vector2(350, 502), 375, Vector2(281, 82), 482.0],
	[Rect2(652, 2, 283, 502), Vector2(795, 496), 369, Vector2(729, 82), 762.0],
	[Rect2(1040, 2, 426, 502), Vector2(1292, 496), 366, Vector2(1202, 82), 1177.0],
]
const CONE_WORN := [
	[Rect2(159, 512, 387, 508), Vector2(350, 1010), 375, Vector2(281, 592), 482.0],
	[Rect2(652, 512, 283, 502), Vector2(795, 1006), 369, Vector2(729, 592), 762.0],
	[Rect2(1040, 512, 426, 502), Vector2(1292, 1006), 366, Vector2(1202, 592), 1177.0],
]
const BUCKET_OK := [
	[Rect2(119, 6, 388, 485), Vector2(325, 484), 392, Vector2(230, 71), 450.0],
	[Rect2(643, 6, 286, 481), Vector2(786, 478), 386, Vector2(731, 72), 745.0],
	[Rect2(1031, 12, 445, 475), Vector2(1273, 478), 378, Vector2(1212, 80), 1185.0],
]
const BUCKET_WORN := [
	[Rect2(119, 519, 388, 486), Vector2(325, 996), 392, Vector2(230, 584), 450.0],
	[Rect2(643, 519, 286, 480), Vector2(786, 990), 386, Vector2(731, 585), 745.0],
	[Rect2(1031, 524, 445, 475), Vector2(1273, 990), 378, Vector2(1212, 592), 1185.0],
]
const ARMOR_CLENCH := [
	[Rect2(73, 36, 480, 568), Vector2(357, 590), 566, Vector2(249, 143), 195.0],
	[Rect2(673, 36, 480, 568), Vector2(957, 590), 566, Vector2(849, 143), 795.0],
	[Rect2(73, 664, 480, 623), Vector2(357, 1274), 556, Vector2(244, 820), 195.0],
	[Rect2(673, 664, 480, 623), Vector2(957, 1274), 556, Vector2(844, 820), 795.0],
]
# Painted step -> street skeleton landmarks in thousandths of standing height.
# Shoulder, front and rear sole pivots, tool grip, bare face center.
# Full and worn helmets use the actual per-cel accessory socket instead.
const WORKER_JOIN := [
	[Vector2(35,-608),Vector2(-291,-25),Vector2(431,-11),Vector2(-65,-382),Vector2(-180,-791)],
	[Vector2(38,-608),Vector2(-90,-8),Vector2(358,-225),Vector2(-67,-381),Vector2(-188,-791)],
	[Vector2(42,-657),Vector2(-136,-135),Vector2(100,0),Vector2(-53,-404),Vector2(-149,-815)],
	[Vector2(-25,-779),Vector2(-290,-6),Vector2(290,-25),Vector2(-264,-584),Vector2.ZERO],
	[Vector2(110,-778),Vector2(-65,-6),Vector2(470,-260),Vector2(-110,-570),Vector2.ZERO],
	[Vector2(68,-740),Vector2(-33,-6),Vector2(250,-135),Vector2(-90,-480),Vector2.ZERO],
]
const WORKER_BARE := [
	[Rect2(77, 11, 830, 864), Vector2(464, 854), 834, Vector2.ZERO, 803.0],
	[Rect2(969, 11, 743, 864), Vector2(1325, 854), 834, Vector2.ZERO, 1218.0],
]
const WORKER_GROUNDED := [
	[Rect2(249, 0, 407, 714), Vector2(456, 704), 700, Vector2.ZERO, 456.0],
	[Rect2(803, 100, 503, 613), Vector2(1047, 701), 700, Vector2.ZERO, 1047.0],
	[Rect2(1399, 163, 642, 552), Vector2(1744, 700), 700, Vector2.ZERO, 1744.0],
]
const BUCKET_WORKER_GROUNDED := [
	[Rect2(81, 3, 325, 492), Vector2(274, 484), 369, Vector2(254, 82), 202.0],
	[Rect2(547, 25, 388, 471), Vector2(752, 485), 369, Vector2(684, 105), 644.0],
	[Rect2(1068, 88, 417, 409), Vector2(1266, 484), 369, Vector2(1287, 171), 1183.0],
	[Rect2(81, 511, 325, 497), Vector2(274, 994), 369, Vector2(254, 588), 202.0],
	[Rect2(547, 535, 388, 473), Vector2(752, 995), 369, Vector2(684, 616), 644.0],
	[Rect2(1068, 598, 417, 411), Vector2(1266, 995), 369, Vector2(1287, 681), 1183.0],
]
const CONE_WORKER_GROUNDED := [
	[Rect2(92, 6, 277, 503), Vector2(243, 499), 375, Vector2(239, 91), 177.0],
	[Rect2(505, 35, 397, 473), Vector2(718, 498), 375, Vector2(655, 122), 601.0],
	[Rect2(989, 108, 468, 401), Vector2(1252, 494), 375, Vector2(1280, 198), 1179.0],
	[Rect2(91, 513, 280, 495), Vector2(245, 997), 375, Vector2(239, 593), 178.0],
	[Rect2(507, 540, 397, 467), Vector2(718, 995), 375, Vector2(655, 624), 604.0],
	[Rect2(988, 605, 468, 403), Vector2(1252, 993), 375, Vector2(1280, 697), 1183.0],
]
const WORKER_PASSING := {
	"worker_normal": [Rect2(114, 12, 615, 863), Vector2(448, 849), 807, Vector2.ZERO, 478.0],
	"worker_buckethead": [Rect2(64, 24, 390, 680), Vector2(291, 695), 511, Vector2(258, 124), 250.0],
	"worker_buckethead_damaged": [Rect2(606, 27, 391, 677), Vector2(834, 695), 511, Vector2(801, 127), 795.0],
	"worker_conehead": [Rect2(1149, 8, 391, 696), Vector2(1377, 695), 526, Vector2(1330, 102), 1338.0],
	"worker_conehead_damaged": [Rect2(1692, 8, 392, 696), Vector2(1920, 695), 526, Vector2(1873, 104), 1880.0],
}
const WORKER_CONE := [
	[Rect2(621, 1, 378, 498), Vector2(825, 491), 365, Vector2(735, 80), 917.0],
	[Rect2(621, 499, 357, 515), Vector2(762, 1001), 386, Vector2(735, 577), 728.0],
]
const WORKER_BUCKET := [
	[Rect2(1101, 26, 375, 475), Vector2(1318, 493), 360, Vector2(1216, 88), 1400.0],
	[Rect2(1101, 522, 357, 494), Vector2(1244, 1004), 369, Vector2(1216, 587), 1198.0],
]
const WORKER_CONE_WORN := [
	[Rect2(215, 0, 448, 504), Vector2(452, 495), 377, Vector2(385, 87), 579.0],
	[Rect2(850, 0, 372, 504), Vector2(1049, 495), 375, Vector2(1011, 88), 1038.0],
]
const WORKER_BUCKET_WORN := [
	[Rect2(215, 512, 450, 494), Vector2(457, 997), 392, Vector2(399, 583), 598.0],
	[Rect2(849, 517, 373, 491), Vector2(1049, 1000), 390, Vector2(1015, 584), 1034.0],
]

const PAPER_READ := [
	[Rect2(94, 5, 360, 481), Vector2(312, 473), 418, Vector2(214, 236), 384.0],
	[Rect2(593, 5, 356, 481), Vector2(806, 472), 416, Vector2(704, 236), 874.0],
	[Rect2(1077, 16, 411, 470), Vector2(1313, 471), 404, Vector2(1194, 277), 1192.0],
]
const PAPER_SHOCK := [
	[Rect2(72, 506, 386, 496), Vector2(268, 991), 436, Vector2.ZERO, 386.0],
]
const PAPER_RAGE := [
	[Rect2(574, 506, 375, 504), Vector2(790, 994), 437, Vector2.ZERO, 645.0],
	[Rect2(1032, 502, 454, 504), Vector2(1304, 993), 435, Vector2.ZERO, 1190.0],
]
const PAPER_PASS := {
	"newspaper": [Rect2(262, 15, 460, 835), Vector2(515, 835), 735, Vector2(448, 386), 465.0],
	"newspaper_angry": [Rect2(1068, 19, 456, 832), Vector2(1307, 836), 729, Vector2.ZERO, 1250.0],
}
const PAPER_STEP_IN := {
	"newspaper": [Rect2(184, 5, 562, 869), Vector2(496, 850), 759, Vector2.ZERO, 302.0],
	"newspaper_angry": [Rect2(1024, 5, 574, 874), Vector2(1339, 854), 756, Vector2.ZERO, 1142.0],
}
const PAPER_REAR := {
	"newspaper": [Rect2(209, 4, 522, 879), Vector2(504, 872), 786, Vector2.ZERO, 625.0],
	"newspaper_angry": [Rect2(1041, 4, 545, 879), Vector2(1336, 872), 785, Vector2.ZERO, 1476.0],
}

const LEAD := [
	[Rect2(62, 1, 480, 609), Vector2(298, 596), 595, Vector2.ZERO, 147.0],
	[Rect2(735, 2, 375, 609), Vector2(923, 600), 595, Vector2.ZERO, 873.0],
	[Rect2(88, 628, 476, 621), Vector2(318, 1236), 595, Vector2.ZERO, 169.0],
	[Rect2(664, 627, 527, 626), Vector2(973, 1239), 595, Vector2.ZERO, 1055.0],
]
const FINALE := [
	[Rect2(49, 188, 603, 640), Vector2(364, 806), 715, Vector2.ZERO, 175.0],
	[Rect2(666, 98, 485, 730), Vector2(890, 806), 715, Vector2.ZERO, 794.0],
	[Rect2(1183, 282, 555, 544), Vector2(1496, 804), 715, Vector2.ZERO, 1518.0],
]
const CREW := [
	[Rect2(80, 7, 442, 606), Vector2(306, 596), 582, Vector2.ZERO, 159.0],
	[Rect2(730, 7, 392, 608), Vector2(937, 601), 582, Vector2.ZERO, 877.0],
	[Rect2(81, 638, 463, 601), Vector2(315, 1226), 582, Vector2.ZERO, 165.0],
	[Rect2(651, 681, 538, 557), Vector2(952, 1224), 582, Vector2.ZERO, 844.0],
]
const DISCO_TURNS := {
	"dancing": [
		[Rect2(44, 10, 537, 653), Vector2(345, 653), 640, Vector2.ZERO, 217.0],
		[Rect2(701, 3, 394, 670), Vector2(903, 662), 640, Vector2.ZERO, 908.0],
	],
	"backup_dancer": [
		[Rect2(53, 680, 533, 620), Vector2(335, 1286), 605, Vector2.ZERO, 225.0],
		[Rect2(700, 677, 389, 632), Vector2(906, 1297), 605, Vector2.ZERO, 925.0],
	],
}

const REAR := {
	"conehead": [Rect2(95, 1, 252, 409), Vector2(223, 401), 299, Vector2.ZERO, 293.0],
	"conehead_damaged": [Rect2(514, 1, 252, 409), Vector2(642, 401), 299, Vector2.ZERO, 712.0],
	"buckethead": [Rect2(932, 22, 252, 388), Vector2(1060, 401), 303, Vector2.ZERO, 1122.0],
	"buckethead_damaged": [Rect2(95, 440, 253, 388), Vector2(223, 819), 302, Vector2.ZERO, 293.0],
}

static var cache: Dictionary = {}
static var ratios: Dictionary = {}
static var worker_crossings := {}
static var crew_counterstep: Dictionary

# The current walkers use the puppet. Only these painted reels can still
# enter mid-wave, including through a developer spawn or an endless wave.
static func warm_combat() -> void:
	for key in ["newspaper", "reader_rest", "dancing", "backup_dancer", "disco_finale"]:
		frames(key)
	crew_walk(2)

static func crew_walk(frame: int) -> Dictionary:
	if frame != 2: return frames("backup_dancer")[frame]
	if crew_counterstep.is_empty():
		crew_counterstep = _cut(CREW_COUNTERSTEP, [
			[Rect2(78, 9, 1074, 1199), Vector2(641, 1195), 1165, Vector2.ZERO, 237.0],
		])[0]
	return crew_counterstep

static func key_for(helmet: String, worker: bool) -> String:
	if not worker: return helmet
	return "worker_normal" if helmet.is_empty() else "worker_" + helmet

static func frames(key: String) -> Array[Dictionary]:
	key = key.replace("_heavy", "_damaged")
	if cache.has(key): return cache[key]
	var poses: Array[Dictionary] = []
	match key:
		"conehead": poses = _cut(CONE, CONE_OK)
		"conehead_damaged": poses = _cut(CONE, CONE_WORN)
		"buckethead": poses = _cut(BUCKET, BUCKET_OK)
		"buckethead_damaged": poses = _cut(BUCKET, BUCKET_WORN)
		"armor_clench": poses = _cut(ARMOR_CHEW, ARMOR_CLENCH)
		"worker_normal": poses = _cut(HELPER_STRIDE, WORKER_BARE)
		"worker_grounded": poses = _cut(WORKER_CONTACT, WORKER_GROUNDED)
		"worker_buckethead_grounded": poses = _cut(BUCKET_WORKER_CONTACT, BUCKET_WORKER_GROUNDED.slice(0, 3))
		"worker_buckethead_damaged_grounded": poses = _cut(BUCKET_WORKER_CONTACT, BUCKET_WORKER_GROUNDED.slice(3))
		"worker_conehead_grounded": poses = _cut(CONE_WORKER_CONTACT, CONE_WORKER_GROUNDED.slice(0, 3))
		"worker_conehead_damaged_grounded": poses = _cut(CONE_WORKER_CONTACT, CONE_WORKER_GROUNDED.slice(3))
		"worker_conehead": poses = _cut(WORKER, WORKER_CONE)
		"worker_buckethead": poses = _cut(WORKER, WORKER_BUCKET)
		"worker_conehead_damaged": poses = _cut(WORN, WORKER_CONE_WORN)
		"worker_buckethead_damaged": poses = _cut(WORN, WORKER_BUCKET_WORN)
		"newspaper": poses = _cut(PAPER, PAPER_READ)
		"reader_rest": poses = _cut(READER_REST, READER_POSES)
		"newspaper_surprised": poses = _cut(PAPER, PAPER_SHOCK)
		"newspaper_angry": poses = _cut(PAPER, PAPER_RAGE)
		"dancing": poses = _cut(DISCO_LEAD, LEAD)
		"disco_finale": poses = _cut(DISCO_FINALE, FINALE)
		"backup_dancer": poses = _cut(DISCO_CREW, CREW)
		_: return poses
	if PAPER_PASS.has(key): poses.insert(1, _cut(PAPER_PASSING, [PAPER_PASS[key]])[0])
	cache[key] = poses
	var ratio := 1.0
	for pose in poses:
		ratio = maxf(ratio, float(pose.origin.y) / float(pose.span))
	ratios[key] = ratio
	return poses

static func rear(key: String) -> Dictionary:
	key = key.replace("_heavy", "_damaged")
	if PAPER_REAR.has(key): return _cut(PAPER_TURN, [PAPER_REAR[key]])[0]
	return _cut(TURN, [REAR[key]])[0]

static func angry_reach() -> Dictionary:
	return _cut(TRANSFER, [ANGRY_REACH])[0]

static func paper_pivot(key: String) -> Dictionary:
	return _cut(PAPER_PIVOT, [PAPER_STEP_IN[key]])[0]

static func dance_turn(key: String) -> Array[Dictionary]:
	return _cut(DISCO_DOOR, DISCO_TURNS[key])

static func headroom(key: String) -> float:
	key = key.replace("_heavy", "_damaged")
	if not ratios.has(key): frames(key)
	if key.begins_with("worker_"):
		var grounded := _worker_grounded_key(key)
		if not ratios.has(grounded): frames(grounded)
		var walking := worker_passing(key)
		var extra := Vector2(walking.origin).y / float(walking.span) if not walking.is_empty() else 1.0
		return maxf(maxf(ratios.get(key, 1.0), ratios.get(grounded, 1.0)), extra)
	return ratios.get(key, 1.0)

static func worker_grounded(key: String, phase: int) -> Dictionary:
	return frames(_worker_grounded_key(key))[phase]

static func worker_passing(key: String) -> Dictionary:
	key = key.replace("_heavy", "_damaged")
	if not WORKER_PASSING.has(key): return {}
	if not worker_crossings.has(key):
		worker_crossings[key] = _cut(TRANSFER if key == "worker_normal" else WORKER_PASS, [WORKER_PASSING[key]])[0]
	return worker_crossings[key]

static func _worker_grounded_key(key: String) -> String:
	return "worker_grounded" if key == "worker_normal" else key + "_grounded"

static func _cut(path: String, metadata: Array) -> Array[Dictionary]:
	var sheet := load(path) as Texture2D
	var poses: Array[Dictionary] = []
	for spec: Array in metadata:
		var texture := AtlasTexture.new()
		texture.atlas = sheet
		texture.region = spec[0]
		texture.filter_clip = true
		var origin: Vector2 = spec[1]
		var accessory: Vector2 = spec[3]
		poses.append({
			"texture": texture, "origin": origin - texture.region.position,
			"span": spec[2], "accessory": accessory - origin, "shoe": float(spec[4]) - origin.x,
		})
	return poses
