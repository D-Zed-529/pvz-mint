extends RefCounted
class_name MintZombieVisuals

const GIANT := preload("res://assets/combat/giant_iron_hammer.png")
const GIANT_STRIDE := preload("res://assets/combat/giant_stride.png")
const GIANT_STEPS := [Rect2(23, 34, 680, 653), Rect2(729, 34, 652, 653), Rect2(1447, 34, 658, 653)]
const GIANT_ROOTS := [Vector2(386, 635), Vector2(382, 635), Vector2(393, 635)]
const HAMMER_STRIKE := preload("res://assets/combat/giant_hammer_strike.png")
const HAMMER_FRAMES := [Rect2(37, 4, 633, 701), Rect2(709, 217, 701, 491), Rect2(1458, 141, 672, 565)]
const HAMMER_ROOTS := [Vector2(420, 695), Vector2(473, 482), Vector2(459, 558)]
const HAMMER_LOW := preload("res://assets/combat/giant_hammer_low.png")
const HAMMER_LOW_FRAMES := [Rect2(92, 43, 933, 664), Rect2(1097, 111, 1010, 596)]
const HAMMER_LOW_ROOTS := [Vector2(551, 651), Vector2(654, 584)]
const WALKER_DEFEAT := preload("res://assets/combat/walker_defeat.png")
const WALKER_DEFEAT_CROPS := [Rect2(65, 92, 695, 739), Rect2(829, 345, 845, 488)]
const WALKER_DEFEAT_ROOTS := [Vector2(377, 729), Vector2(522, 480)]
const GIANT_DEFEAT := preload("res://assets/combat/giant_grounded_defeat.png")
const GIANT_DEFEAT_ROOT := Vector2(972, 970)
const IMP_WALK := preload("res://assets/combat/imp_stride_mend.png")
const IMP_TRANSFER := preload("res://assets/combat/imp_transfer.png")
const FIELD_MEAL := preload("res://assets/combat/field_meal.png")
const IMP_CONTACT := preload("res://assets/combat/imp_contact_exit.png")
const IMP_CONTACT_FRAMES := [Rect2(211, 11, 460, 699), Rect2(103, 518, 305, 491), Rect2(1436, 193, 675, 518)]
const IMP_CONTACT_ROOTS := [Vector2(239, 687), Vector2(157, 470), Vector2(355, 505)]
const EXPLODER := preload("res://assets/combat/exploder_stride_clean.png")
const IMP_FRAMES := [Rect2(261, 132, 491, 685), Rect2(1077, 132, 421, 691)]
const IMP_ROOTS := [Vector2(232, 677), Vector2(216, 683)]
const IMP_SHOES := [-149.0, -35.0]
const EXPLODER_FRAMES := [Rect2(90, 18, 610, 686), Rect2(817, 18, 523, 686), Rect2(1521, 18, 565, 686)]
const EXPLODER_STEPS := [0, 1, 2, 1]
const EXPLODER_ROOTS := [Vector2(328, 678), Vector2(275, 678), Vector2(312, 678)]
const EXPLODER_SHOES := [-222.0, 85.0, -210.0]
static var cache := {}
static var runner_poses: Array[Dictionary] = []
static var imp_poses: Array[Dictionary] = []
static var imp_run: Array[Dictionary] = []

static func imp_steps() -> Array[Dictionary]:
	if imp_run.is_empty():
		imp_run.assign(imp_walk())
		imp_run.append({"texture": _patch(IMP_TRANSFER, Rect2(744, 32, 590, 659)), "origin": Vector2(298, 643)})
		imp_run.append({"texture": _patch(IMP_TRANSFER, Rect2(165, 37, 474, 661)), "origin": Vector2(214, 646)})
	return imp_run

static func imp_flight() -> Texture2D:
	if not cache.has("imp_flight"): cache.imp_flight = _patch(IMP_TRANSFER, Rect2(1517, 9, 543, 507))
	return cache.imp_flight

static func rigged(zombie: MintZombie) -> bool:
	return MintWalkerVisual.Profiles.BODIES.has(zombie.id) or zombie.id == "newspaper" or zombie.worker

static func frames(key: String) -> Array:
	if key == "writer_writing": return [MintBossStoryArt.writer_mark(true).texture]
	if key in ["pole_vault", "pole_vault_no_pole"]:
		return MintVaulterArt.steps(key == "pole_vault_no_pole").map(func(pose: Dictionary) -> Texture2D: return pose.texture)
	if key in ["football", "football_damaged"]:
		return MintFootballArt.steps(key == "football_damaged").map(func(pose: Dictionary) -> Texture2D: return pose.texture)
	var crops: Array = IMP_FRAMES if key == "imp" else (EXPLODER_FRAMES if key == "exploder" else [])
	if crops.is_empty(): return []
	if not cache.has(key):
		var sheet := IMP_WALK if key == "imp" else EXPLODER
		var animation := []
		for crop: Rect2 in crops:
			animation.append(_patch(sheet, crop))
		cache[key] = animation
	return cache[key]

static func exploder_walk() -> Array[Dictionary]:
	if runner_poses.is_empty(): runner_poses = _stride_poses("exploder", EXPLODER_ROOTS, EXPLODER_SHOES, 678.0)
	return runner_poses

static func imp_walk() -> Array[Dictionary]:
	if imp_poses.is_empty(): imp_poses = _stride_poses("imp", IMP_ROOTS, IMP_SHOES, 680.0)
	return imp_poses

static func imp_contact_pose(step: int) -> Texture2D:
	var key := "imp_contact_%d" % step
	if not cache.has(key): cache[key] = _patch(FIELD_MEAL if step == 1 else IMP_CONTACT, IMP_CONTACT_FRAMES[step])
	return cache[key]

static func _stride_poses(id: String, roots: Array, shoes: Array, span: float) -> Array[Dictionary]:
	var poses: Array[Dictionary] = []
	var crops := frames(id)
	for index in crops.size():
		poses.append({"texture": crops[index], "origin": roots[index], "span": span, "shoe": shoes[index]})
	return poses

const SourceCels := preload("res://scripts/ui/source_cels.gd")

static func preview(id: String, portrait: String) -> Texture2D:
	if id == "gargantuar": return giant(false)
	if id == "winged": return MintWingedArt.beats()[0].texture
	if id in ["football","imp"]: return SourceCels.preview(id, 2 if portrait == "football_damaged" else 0)
	if id == "miner": return MintBossStoryArt.miner_stride(0.0).texture
	if id == "writer" and portrait == "writer": return MintBossStoryArt.writer_stride(0.0).texture
	if id in ["dancer", "backup_dancer"]:
		return MintFittedWalkerArt.frames("dancing" if id == "dancer" else id)[0].texture
	if id.begins_with("worker_"):
		var kind := id.trim_prefix("worker_")
		var worn := portrait if portrait in ["conehead_damaged","buckethead_damaged"] else kind
		var worker_art := MintWalkerVisual.portrait("worker_"+worn)
		return worker_art if worker_art != null else MintWalkerVisual.portrait(kind)
	if MintWalkerVisual.Profiles.BODIES.has(id) or id == "newspaper":
		return MintWalkerVisual.portrait(id)
	var animation := frames(portrait)
	if not animation.is_empty(): return animation[0]
	var key := "portrait_" + portrait
	if not cache.has(key):
		var texture := load("res://assets/portraits_v2/zombies/%s.png" % portrait) as Texture2D
		var crop := texture.get_image().get_used_rect()
		cache[key] = _patch(texture, Rect2(crop))
	return cache[key]

static func giant_step(index: int) -> Texture2D:
	var key := "giant_stride_%d" % index
	if not cache.has(key): cache[key] = _patch(GIANT_STRIDE, GIANT_STEPS[index])
	return cache[key]

static func giant(windup: bool) -> Texture2D:
	var key := "giant_windup" if windup else "giant_walk"
	if not cache.has(key):
		cache[key] = _patch(GIANT, Rect2(944, 2, 759, 868) if windup else Rect2(21, 127, 820, 744))
	return cache[key]

static func hammer_pose(frame: int) -> Texture2D:
	var key := "hammer_%d" % frame
	if not cache.has(key): cache[key] = _patch(HAMMER_STRIKE, HAMMER_FRAMES[frame])
	return cache[key]

static func low_hammer_pose(swinging: bool) -> Texture2D:
	var step := int(swinging)
	var key := "hammer_low_%d" % step
	if not cache.has(key): cache[key] = _patch(HAMMER_LOW, HAMMER_LOW_FRAMES[step])
	return cache[key]

static func defeat_pose(kind: String, settled: bool) -> Texture2D:
	if kind == "gargantuar":
		if not cache.has("giant_defeat"): cache["giant_defeat"] = _patch(GIANT_DEFEAT, Rect2(13, 18, 1494, 987))
		return cache["giant_defeat"]
	var step := int(settled)
	var key := "walker_defeat_%d" % step
	if not cache.has(key): cache[key] = _patch(WALKER_DEFEAT, WALKER_DEFEAT_CROPS[step])
	return cache[key]
static func _patch(sheet: Texture2D, crop: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = crop
	atlas.filter_clip = true
	return atlas
static func zone(z: MintZombie) -> Vector2:
	match z.id:
		"normal", "newspaper": return Vector2(87, 125)
		"conehead", "buckethead": return Vector2(89, 129)
		"pole_vault": return Vector2(129, 133)
		"football": return Vector2(126, 118)
		"exploder": return Vector2(104, 118)
		"backup_dancer": return Vector2(103, 122)
		"gargantuar": return Vector2(169, 183)
		"miner": return Vector2(122, 143)
		"dancer", "writer": return Vector2(132, 151)
		"winged": return Vector2(147, 141)
		"imp": return Vector2(69, 76)
		_: return Vector2(104, 116)


