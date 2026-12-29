extends RefCounted
## Whole character cels redrawn or restored using the supplied GIFs. No per-limb masks,
## IK or runtime paint. The source delays describe a normal walk. The two
## mouth poses instead advance off the authoritative simulation's bite clock.
const Clock := preload("res://scripts/ui/zombie_bite_clock.gd")
const CLIPS := {
	"football": {
		"run": preload("res://assets/combat/mint_football_walk.png"),
		"eat": preload("res://assets/combat/mint_football_eat.png"),
		"size": Vector2(504,510), "cols": [4,5], "span": [417.0,417.0],
		"plant": [Vector2(261,492),Vector2(261,492)], "offset": 18.0,
		"hands": [0,5], "count": 10, "cycle": 990.0, "ms": 90.0, "steps": 11
	},
	"imp": {
		"run": preload("res://assets/combat/mint_imp_walk.png"),
		"eat": preload("res://assets/combat/mint_imp_eat.png"),
		"size": Vector2(162,220), "cols":[5,5], "span":[162.0,160.0],
		"plant": [Vector2(92,196),Vector2(84,198)], "offset": 14.0,
		"hands": [1,4], "count": 7, "cycle": 2300.0, "ms": 200.0, "steps": 12
	}
}
# The two damage stages are painted on the same complete cels, not layered on a moving body.
const FOOTBALL_WEAR := [
	preload("res://assets/combat/mint_football_walk_wear.png"),
	preload("res://assets/combat/mint_football_eat_wear.png"),
]
const FOOTBALL_HELMETS := [
	[Vector2(265,105), Vector2(273,101), Vector2(216,180), Vector2(233,184), Vector2(233,171), Vector2(263,98), Vector2(270,88), Vector2(238,136), Vector2(194,191), Vector2(208,189), Vector2(253,123)],
	[Vector2(207,164), Vector2(207,171), Vector2(208,164), Vector2(214,160), Vector2(220,161), Vector2(203,160), Vector2(198,162), Vector2(209,153), Vector2(217,149), Vector2(209,146)],
]
static var tiles := {}

static func football_wear(z: MintZombie) -> int:
	if z.portrait() == "football_damaged": return 2
	return 1 if z.life <= z.max_life * 0.75 else 0

static func _pose(kind: String, eating: bool, frame: int, wear := 0) -> Dictionary:
	var index := "%s_%d_%d_%d" % [kind,int(eating),frame,wear]
	if not tiles.has(index):
		var clip: Dictionary = CLIPS[kind]
		var tile := AtlasTexture.new()
		var cols: int = clip.cols[int(eating)]
		var size: Vector2 = clip.size
		var intact: Texture2D = clip.eat if eating else clip.run
		tile.atlas = FOOTBALL_WEAR[int(eating)] if wear > 0 else intact
		var region := Vector2(frame % cols, floori(float(frame)/cols)) * size
		if wear > 1: region.y += intact.get_height()
		tile.region = Rect2(region, size)
		tile.filter_clip = true
		tiles[index] = {"texture":tile, "span":clip.span[int(eating)],
			"origin":clip.plant[int(eating)],"offset":clip.offset,"eat":eating,"frame":frame,"wear":wear}
		if kind == "football": tiles[index]["helmet_origin"] = FOOTBALL_HELMETS[int(eating)][frame]
	return tiles[index]

# Reuse the baked heavy reel for the loss sequence so a dropped helmet cannot reappear.
static func football_bare_steps(frames: Array) -> Array[Dictionary]:
	var poses: Array[Dictionary] = []
	const SHOES := {0: 150.0, 3: 255.0, 5: 178.0, 9: 276.0}
	for frame: int in frames:
		var pose := _pose("football", false, frame, 2).duplicate()
		pose["shoe"] = SHOES[frame] - pose.origin.x
		poses.append(pose)
	return poses

static func sample(view: Dictionary, z: MintZombie, now: float, eating: bool, lead: float, frozen: bool) -> Dictionary:
	var wear := football_wear(z) if z.id == "football" else 0
	if frozen and view.has("source_pose"):
		var held: Dictionary = view.source_pose
		if int(held.wear) != wear: view.source_pose = _pose(z.id, held.eat, held.frame, wear)
		return view.source_pose
	var clip: Dictionary = CLIPS[z.id]
	var frame: int
	if eating:
		var contact := Clock.happened(z, now)
		var next := z.visual_bite_count % 2
		var start: int = clip.hands[1-next]
		var finish: int = clip.hands[next]
		var length := posmod(finish - start, int(clip.count))
		if contact:
			frame = start
			if z.visual_bite_at == now: view["bite_pose_at"] = now
		else:
			# Reserve both actual mouth drawings for the HP-loss frames. A
			# shield or immunity cancelling the hit cannot cue a fake mouthful.
			var phase := Clock.phase(z, now)
			if is_finite(lead) or Clock.first(z):
				var wait := lead if is_finite(lead) else Clock.remaining(z, now)
				phase = 1.0 - clampf(wait / 810.0, 0.0, 0.65)
			var k := clampi(1 + floori((length - 1) * phase), 1, length-1)
			frame = posmod(start + k, int(clip.count))
	else:
		# Convert distance to source time; do not step through reels during
		# pause, freeze, landing, or a stationary hold.
		var elapsed := float(view.distance) * 1000.0 / maxf(z.speed, 1.0)
		frame = mini(int(clip.steps)-1, floori(fposmod(elapsed, float(clip.cycle)) / float(clip.ms)))
		if view.has("throw_at"): frame = 3
	view["source_pose"] = _pose(z.id, eating, frame, wear)
	return view.source_pose

# Supplied one-shot Imp exit. The original drawing already contains the
# separated head; never generate or mask a second one on top of it.
const IMP_EXIT := preload("res://assets/combat/mint_imp_exit.png")
const EXIT_MS := 1300.0

static func exit_imp(view: Dictionary, age: float) -> void:
	var frame := clampi(floori(age / 100.0),0,12)
	var key := "exit_%d" % frame
	if not tiles.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = IMP_EXIT
		tile.region = Rect2(Vector2(frame % 5, floori(frame / 5.0)) * Vector2(162,220),Vector2(162,220))
		tile.filter_clip = true
		tiles[key] = tile
	var sprite: Sprite2D = view.sprite
	var zoom := float(view.visual_height) / 162.0
	sprite.texture = tiles[key]
	sprite.scale = Vector2.ONE * zoom
	sprite.rotation = 0.0
	sprite.position = Vector2(14,0) + (Vector2(81,110)-Vector2(92,196)) * zoom
	sprite.modulate = view.defeat_tint
	view.node.rotation = 0.0
	view.node.modulate.a = 1.0 - smoothstep(1120.0, EXIT_MS, age)
	view.shadow.modulate.a = 0.83 * view.node.modulate.a
	view["imp_exit_frame"] = frame

static func preview(kind: String, wear := 0) -> Texture2D:
	return _pose(kind,false,0,wear).texture
