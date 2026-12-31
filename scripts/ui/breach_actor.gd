extends Node2D
class_name MintBreachActor
## A costume and its pose anchors are sampled independently of the battle model.

const BodySize := preload("res://scripts/ui/zombie_proportions.gd")
const BossFinish := preload("res://scripts/ui/boss_finish.gd")
const CelTransfer := preload("res://scripts/ui/cel_transfer.gd")
const WildDog := preload("res://scripts/ui/wild_dog_art.gd")
const SHADOW := preload("res://assets/combat/ground_shadow.svg")
const WALK := preload("res://assets/combat/breach_walk.png")
const TURN := preload("res://assets/combat/breach_turn.png")
const GIANT := preload("res://assets/combat/giant_iron_door.png")
const IMP_TURN := preload("res://assets/combat/imp_threshold_steps.png")
const ARMOR_TURN := preload("res://assets/combat/armored_threshold_stride.png")
const EXPLODER_PORCH := preload("res://assets/combat/exploder_porch.png")
const EXPLODER_CONTACT := preload("res://assets/combat/exploder_door_contact.png")
const DISCO_CREW_CONTACT := preload("res://assets/combat/disco_crew_door_contact.png")
const FOOTFALL := preload("res://assets/audio/porch_footfall.wav")

# Atlas region, pelvis-ground origin, carried prop and planted shoe in region-local coordinates.
const WALK_POSES := [
	[Rect2(280, 4, 376, 476), Vector2(186, 472), Vector2(149, 326), 79.0],
	[Rect2(909, 4, 300, 476), Vector2(153, 470), Vector2(128, 336), -35.0],
	[Rect2(265, 516, 408, 500), Vector2(196, 495), Vector2(195, 362), 130.0],
]
const TURN_POSES := [
	[Rect2(256, 4, 335, 484), Vector2(174, 477), Vector2(104, 330), -110.0],
	[Rect2(937, 6, 303, 482), Vector2(154, 473), Vector2(82, 312), 87.0],
	[Rect2(260, 514, 326, 495), Vector2(171, 487), Vector2(84, 312), -98.0],
	[Rect2(910, 514, 305, 498), Vector2(180, 489), Vector2(36, 242), -70.0],
]
# Crown centers in the existing plain threshold cels, measured from each crop.
# They guide the upper silhouette; the sole pivots and the stage track stay put.
const THRESHOLD_CROWNS := [Vector2(97, 90), Vector2(74, 101), Vector2(104, 88), Vector2(114, 85)]
const GIANT_POSES := [
	[Rect2(111, 4, 567, 471), Vector2(341, 464), Vector2.ZERO, 148.0],
	[Rect2(783, 4, 520, 473), Vector2(330, 468), Vector2.ZERO, -55.0],
	[Rect2(138, 523, 558, 490), Vector2(302, 483), Vector2.ZERO, -26.0],
	[Rect2(810, 516, 498, 496), Vector2(303, 489), Vector2.ZERO, 66.0],
]
const IMP_TURN_POSES := [
	[Rect2(201, 64, 450, 625), Vector2(229, 611), Vector2.ZERO, -130.0, 603.0],
	[Rect2(911, 64, 389, 625), Vector2(169, 611), Vector2.ZERO, -83.0, 603.0],
	[Rect2(1598, 64, 410, 626), Vector2(197, 612), Vector2.ZERO, -104.0, 604.0],
]
const ARMOR_TURN_POSES := {
	"conehead": [
		[Rect2(202, 13, 329, 602), Vector2(183, 594), Vector2.ZERO, -111.0, 450.0],
		[Rect2(735, 13, 328, 603), Vector2(167, 595), Vector2.ZERO, -42.0, 450.0],
	],
	"buckethead_damaged": [
		[Rect2(200, 636, 330, 597), Vector2(184, 590), Vector2.ZERO, -113.0, 467.0],
		[Rect2(734, 644, 337, 593), Vector2(176, 586), Vector2.ZERO, -49.0, 467.0],
	],
}
const EXPLODER_DOOR := [
	[Rect2(668, 17, 460, 578), Vector2(239, 557), Vector2.ZERO, 62.0, 552.0],
	[Rect2(76, 610, 461, 615), Vector2(255, 600), Vector2.ZERO, -70.0, 590.0],
	[Rect2(686, 609, 425, 626), Vector2(222, 595), Vector2.ZERO, -105.0, 580.0],
]
const EXPLODER_SHOE_PLANT := [Rect2(276, 20, 660, 1177), Vector2(286, 1160), Vector2.ZERO, -142.0, 1148.0]
const DISCO_CREW_SHOE_PLANT := [Rect2(286, 70, 622, 1174), Vector2(322, 1159), Vector2.ZERO, -192.0, 1147.0]
const GAIT := [0, 1, 2, 1]
const THRESHOLD_FRAMES := [0.0, 0.17, 0.41, 0.65]
const SHOE_PLANT_FRAMES := [0.0, 0.17, 0.35, 0.58]
const BOSS_FRAMES := [0.0, 0.14, 0.34, 0.56]
const BOSS_THRESHOLD := preload("res://assets/combat/boss_threshold.png")
# Insertion beat, crop, local foot anchor, hand, supporting shoe offset and reference height.
const BOSS_TRANSFER := {
	"writer": [1, Rect2(153, 12, 508, 696), Vector2(232, 674), Vector2.ZERO, -122.0, 658.0],
	"dancer": [2, Rect2(826, 13, 486, 696), Vector2(233, 673), Vector2.ZERO, -121.0, 664.0],
	"winged": [1, Rect2(1462, 115, 616, 592), Vector2(301, 569), Vector2.ZERO, -119.0, 611.0],
}

var intruder: MintZombie
var figure := Sprite2D.new()
var fitted_key := ""
var handheld: Sprite2D
var shadow: Sprite2D
var contact: Sprite2D
var previous_contact: Sprite2D
var footfalls := AudioStreamPlayer2D.new()
var height: float
var walking_poses: Array[Dictionary] = []
var entering_poses: Array[Dictionary] = []
var frames: Array
var pose_index := -1
var threshold_pose := -1
var door_contact_pose := -1
var stride := -1
var volume := -8.0
var porch_worker: MintWalkerVisual
var porch_street: MintWalkerVisual
var porch_actor: MintZombie

func _ready() -> void:
	shadow = _shadow(Vector2(108, 27), 0.68)
	contact = _shadow(Vector2(47, 13), 0.66)
	contact.position.y = 0.8
	if MintWalkerVisual.Profiles.BODIES.has(intruder.id) and not intruder.worker:
		previous_contact = _shadow(Vector2(47, 13), 0.0)
		previous_contact.position.y = contact.position.y
	add_child(figure)
	footfalls.bus = &"SFX"
	footfalls.stream = FOOTFALL
	footfalls.max_distance = 1600.0
	add_child(footfalls)
	fitted_key = intruder.portrait() if intruder.id == "newspaper" else MintWalkerVisual.helmet_key(intruder)
	height = BodySize.porch_span(intruder, MintZombieVisuals.zone(intruder).y, fitted_key)
	if intruder.worker:
		# Scripted porch or replay can inspect the very same actor parts.
		# The live worker runs away into the street; do not mutate the defeated model.
		porch_actor = MintZombie.new("worker_"+intruder.id,intruder.row,MintRun.new(MintCatalog.from_baseline(),0))
		porch_actor.mining = ""
		porch_actor.life = intruder.life
		porch_actor.max_life = intruder.max_life
		porch_worker = MintWalkerVisual.new()
		add_child(porch_worker)
		porch_worker.set_outfit(porch_actor)
		figure.hide()
		walk(0.0)
		return
	if MintWalkerVisual.Profiles.BODIES.has(intruder.id):
		# Use the same current head, jacket and hands as the lawn. The porch
		# owns its pose clock, never the stopped battle actor.
		porch_actor = MintZombie.new(intruder.id,intruder.row,MintRun.new(MintCatalog.from_baseline(),0))
		porch_actor.life = intruder.life
		porch_actor.max_life = intruder.max_life
		porch_actor.mining = ""
		porch_street = MintWalkerVisual.new()
		add_child(porch_street)
		porch_street.set_outfit(porch_actor)
		figure.hide()
		walk(0.0)
		return
	if fitted_key == "newspaper_surprised": fitted_key = "newspaper_angry"
	var fitted := MintFittedWalkerArt.frames(fitted_key)
	if not fitted.is_empty():
		if intruder.id == "newspaper":
			walking_poses.assign(fitted.slice(0, 3))
			entering_poses.append(fitted[2])
			if fitted_key == "newspaper_angry":
				entering_poses.append(MintFittedWalkerArt.angry_reach())
				door_contact_pose = 3
			entering_poses.append(MintFittedWalkerArt.paper_pivot(fitted_key))
		else:
			walking_poses.assign(fitted.slice(0, 2))
			entering_poses.append(fitted[1])
		entering_poses.append(MintFittedWalkerArt.rear(fitted_key))
		if ARMOR_TURN_POSES.has(fitted_key):
			_load_poses(ARMOR_TURN, ARMOR_TURN_POSES[fitted_key], entering_poses)
	elif intruder.id in ["dancer", "backup_dancer"]:
		var costume := intruder.portrait()
		walking_poses.assign(MintFittedWalkerArt.frames(costume).slice(0, 3))
		entering_poses.append(walking_poses[2])
		entering_poses.append_array(MintFittedWalkerArt.dance_turn(costume))
		if intruder.id == "backup_dancer":
			_load_poses(DISCO_CREW_CONTACT, [DISCO_CREW_SHOE_PLANT], entering_poses)
			door_contact_pose = 3
			volume = -10.5
	elif intruder.id == "winged":
		walking_poses.assign(MintWingedArt.beats().slice(0, 3))
		entering_poses.assign(MintWingedArt.doorstep().slice(1, 4))
		height = 206.0 * BodySize.WING_GAIN
		volume = -10.0
	elif intruder.id == "pole_vault":
		walking_poses = MintVaulterArt.steps(intruder.upgraded)
		entering_poses = MintVaulterArt.doorstep(intruder.upgraded)
		height = 208.0
	elif intruder.id == "football":
		var worn := intruder.portrait() == "football_damaged"
		if worn:
			var reel := preload("res://scripts/ui/source_cels.gd")
			walking_poses = reel.football_bare_steps([0, 3, 5])
			entering_poses = reel.football_bare_steps([0, 5, 3, 9])
		else:
			walking_poses = MintFootballArt.steps(false)
			entering_poses = MintFootballArt.doorstep(false)
		door_contact_pose = 2
		shadow.scale.x *= 1.16
		volume = -6.5
	elif intruder.id == "exploder":
		walking_poses = MintZombieVisuals.exploder_walk()
		_load_poses(EXPLODER_PORCH, EXPLODER_DOOR.slice(0, 2), entering_poses)
		_load_poses(EXPLODER_CONTACT, [EXPLODER_SHOE_PLANT], entering_poses)
		_load_poses(EXPLODER_PORCH, EXPLODER_DOOR.slice(2), entering_poses)
		door_contact_pose = 2
		height = 212.0
	elif intruder.id == "writer":
		walking_poses = MintBossStoryArt.writer_walk()
		entering_poses = MintBossStoryArt.writer_door()
		height = 228.0
		volume = -9.0
	elif intruder.id == "gargantuar":
		_load_poses(GIANT, GIANT_POSES.slice(0, 2), walking_poses)
		_load_poses(GIANT, GIANT_POSES.slice(2), entering_poses)
		height = 306.0
		shadow.scale *= 1.38
		contact.scale *= 1.24
		volume = -5.5
	elif intruder.id == "imp":
		walking_poses = MintZombieVisuals.imp_walk()
		entering_poses.append(walking_poses[0])
		_load_poses(IMP_TURN, IMP_TURN_POSES, entering_poses)
		shadow.scale *= 0.58
		contact.scale *= 0.65
		volume = -13.0
	elif intruder.id == "wild_dog":
		shadow.scale *= Vector2(0.95, 0.72)
		contact.scale *= Vector2(0.88, 0.72)
		volume = -11.5
	elif MintZombieVisuals.rigged(intruder):
		_load_poses(WALK, WALK_POSES, walking_poses)
		_load_poses(TURN, TURN_POSES, entering_poses)
		handheld = _equipment(MintWalkerVisual.handheld_key(intruder), 0.28)
	else:
		frames = MintZombieVisuals.frames(intruder.portrait())
	if BOSS_TRANSFER.has(intruder.id):
		var transfer: Array = BOSS_TRANSFER[intruder.id]
		var contact_pose: Array[Dictionary] = []
		_load_poses(BOSS_THRESHOLD, [transfer.slice(1)], contact_pose)
		entering_poses.insert(transfer[0], contact_pose.front())
		door_contact_pose = 3
	walk(0.0)

func _shadow(span: Vector2, opacity: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = SHADOW
	sprite.scale = span / SHADOW.get_size()
	sprite.modulate = Color(1.0, 0.68, 0.57, opacity)
	add_child(sprite)
	return sprite

func _equipment(key: String, proportion: float) -> Sprite2D:
	if key.is_empty(): return null
	var sprite := Sprite2D.new()
	sprite.texture = MintWalkerVisual.equipment(key)
	sprite.scale = Vector2.ONE * (height * proportion / sprite.texture.get_height())
	sprite.modulate = Color("#fff1de")
	add_child(sprite)
	return sprite

func _load_poses(sheet: Texture2D, choices: Array, target: Array[Dictionary]) -> void:
	for row: Array in choices:
		var tile := AtlasTexture.new()
		tile.atlas = sheet
		tile.region = row[0]
		tile.filter_clip = true
		target.append({"texture": tile, "origin": row[1], "hand": row[2], "shoe": row[3],
			"span": row[4] if row.size() > 4 else tile.get_height()})

func walk(distance: float) -> void:
	threshold_pose = -1
	if porch_worker != null:
		_worker_footstep(distance,0.0)
		return
	if porch_street != null:
		var step := floori(distance/10.0)
		if step != stride:
			stride = step
			if step>0 and step%2==0: _sound_step(step%4==0,false)
		_street_footstep(distance,0.0)
		return
	if intruder.id == "winged":
		_glide_to_door(distance)
		return
	if intruder.id == "wild_dog":
		_wild_dog_stride(distance, 0.0)
		return
	var step := floori(distance / (8.0 if fitted_key == "newspaper_angry" else 10.0))
	if step != stride:
		stride = step
		if step > 0 and step % 2 == 0: _sound_step(step % 4 == 0, false)
	if walking_poses.is_empty():
		_draw_existing(distance)
	else:
		pose_index = GAIT[step % GAIT.size()] if walking_poses.size() == 3 else posmod(step, walking_poses.size())
		_draw_pose(walking_poses[pose_index], false)

func _street_footstep(distance: float, inward: float) -> void:
	var turn := smoothstep(0.12,0.89,inward)
	porch_street.position.y = 0.0
	porch_street.prepare_contact(Vector2(-44,-55),INF,0.0)
	porch_street.animate(porch_actor,distance*15.0,height,false,null,false,0.0,1.0,0.0,distance)
	porch_street.scale.x = lerpf(1.0,0.77,turn)
	porch_street.skew = 0.095*turn
	pose_index = porch_street.pose_index
	var a := _street_sole(porch_street, 0)
	var b := _street_sole(porch_street, 1)
	if a.y<b.y:
		var swap := a
		a = b
		b = swap
	# Local correction follows the loaded sole, not the body center. The
	# actor root, door mask, sill, and outside-to-entry tween are untouched.
	porch_street.position.y = -a.y
	contact.position.x = a.x
	previous_contact.position.x = b.x
	var opacity := contact.modulate.a
	var weight := 0.0
	if inward>0.0 and absf(a.x-b.x)>10.0:
		weight = 0.5*(1.0-smoothstep(0.25,9.0,a.y-b.y))
	previous_contact.modulate.a = opacity*weight
	contact.modulate.a = opacity*(1.0-weight)

func _worker_footstep(distance: float, inward: float) -> void:
	var step := floori(distance/12.0)
	if step != stride:
		stride = step
		if inward==0.0 and step>0 and step%2==0: _sound_step(step%4==0,false)
	var turn := smoothstep(0.22,0.87,inward)
	porch_worker.prepare_contact(Vector2(-44,-55),INF,0.55*turn)
	porch_worker.animate(porch_actor,distance*15.0,height,false,null,false,0.0,1.0,0.0,distance)
	porch_worker.scale.x = lerpf(1.0,0.76,turn)
	porch_worker.skew = 0.13*turn
	pose_index = porch_worker.pose_index
	var painted := porch_worker.street.family
	var planted := (0 if painted.index < painted.STEP_CELS else 1) if painted != null else posmod(step, 2)
	contact.position.x = _street_sole(porch_worker, planted).x

func _street_sole(walker: MintWalkerVisual, side: int) -> Vector2:
	if walker.street.puppet != null:
		return to_local(walker.street.puppet.sole_world(side))
	var painted := walker.street.family
	if painted == null: return to_local(walker.street.boots[side].global_position)
	var sole := painted.sole_sample(side)
	return to_local(painted.to_global(Vector2(sole.x, sole.y - sole.z)))

func _glide_to_door(distance: float) -> void:
	var fall := smoothstep(50.0, 82.0, distance)
	if distance < 51.0:
		pose_index = MintWingedArt.STROKE[floori(distance / 12.0) % MintWingedArt.STROKE.size()]
		_draw_pose(walking_poses[pose_index], false)
	else:
		pose_index = 3 if distance < 72.0 else 4
		_draw_pose(MintWingedArt.doorstep()[pose_index - 3], false)
	figure.position.y -= BodySize.WING_PORCH_LIFT * (1.0 - fall)
	shadow.modulate.a = lerpf(0.26, 0.68, fall)
	contact.modulate.a = 0.66 * smoothstep(0.86, 1.0, fall)

func enter(amount: float) -> void:
	var fade := 1.0 - smoothstep(0.35, 0.74, amount)
	shadow.modulate.a = 0.68 * fade
	contact.modulate.a = 0.66 * fade
	if porch_worker != null:
		_worker_footstep(82.0+amount*30.0,amount)
		if amount>0.46 and threshold_pose<0:
			threshold_pose = 0
			_sound_step(true,true)
		return
	if porch_street != null:
		var beat := 0
		for i in range(1,THRESHOLD_FRAMES.size()):
			if amount>=THRESHOLD_FRAMES[i]: beat = i
		if threshold_pose!=beat and beat in [1,3]: _sound_step(beat==3,true)
		threshold_pose = beat
		_street_footstep(82.0+amount*30.0,amount)
		return
	if intruder.id == "wild_dog":
		var beat := 0
		for i in range(1, THRESHOLD_FRAMES.size()):
			if amount >= THRESHOLD_FRAMES[i]: beat = i
		if threshold_pose != beat and beat in [1, 3]: _sound_step(beat == 3, true)
		threshold_pose = beat
		_wild_dog_stride(82.0 + amount * 34.0, amount)
		return
	if entering_poses.is_empty():
		_draw_existing(82.0 + amount * 30.0)
		figure.skew = -0.12 * smoothstep(0.1, 0.68, amount)
		if amount > 0.46 and threshold_pose < 0:
			threshold_pose = 0
			_sound_step(true, true)
		return
	var next_pose := 0
	if entering_poses.size() == 4:
		var beats := SHOE_PLANT_FRAMES if door_contact_pose >= 0 else THRESHOLD_FRAMES
		if BOSS_TRANSFER.has(intruder.id) or fitted_key == "newspaper_angry": beats = BOSS_FRAMES
		for index in range(1, beats.size()):
			if amount >= beats[index]: next_pose = index
	elif entering_poses.size() == 3:
		next_pose = 2 if amount >= 0.46 else int(amount >= 0.20)
	else:
		next_pose = int(amount >= (0.32 if not fitted_key.is_empty() else 0.43))
	if threshold_pose != next_pose:
		var planted := door_contact_pose if door_contact_pose >= 0 else entering_poses.size() - 1
		if next_pose in [1, planted]: _sound_step(next_pose != 1, true)
		threshold_pose = next_pose
	_draw_pose(entering_poses[next_pose], true)
	if previous_contact != null and entering_poses.size() == THRESHOLD_CROWNS.size():
		_ease_threshold_turn(amount, next_pose)
	if previous_contact != null and next_pose > 0 and entering_poses.size() == THRESHOLD_FRAMES.size():
		# Move weight between two shoe marks without sliding a mark across the sill.
		# Only the contact marks blend; the actor, camera and existing step sounds keep their beats.
		var weight := smoothstep(0.0, 0.105, amount - float(THRESHOLD_FRAMES[next_pose]))
		var outgoing: Dictionary = entering_poses[next_pose - 1]
		var tile: Texture2D = outgoing.texture
		var zoom := height / float(outgoing.get("span", tile.get_height()))
		previous_contact.position.x = float(outgoing.shoe) * zoom
		previous_contact.modulate.a = contact.modulate.a * (1.0 - weight)
		contact.modulate.a *= weight

func _ease_threshold_turn(amount: float, visible_pose: int) -> void:
	const WIDTH := 0.115
	for i in range(1, THRESHOLD_FRAMES.size()):
		var beat: float = THRESHOLD_FRAMES[i]
		if absf(amount - beat) >= WIDTH: continue
		var warp := CelTransfer.anchored(_crown(visible_pose), _crown(i - 1), _crown(i),
			(amount - beat + WIDTH) / (2.0 * WIDTH))
		figure.transform = warp * figure.transform
		return

func _crown(index: int) -> Vector2:
	var pose: Dictionary = entering_poses[index]
	var frame: Texture2D = pose.texture
	var crown: Vector2 = THRESHOLD_CROWNS[index]
	return (crown - Vector2(pose.origin)) * (height / float(pose.get("span", frame.get_height())))

func _draw_pose(pose: Dictionary, entering: bool) -> void:
	if previous_contact != null: figure.skew = 0.0
	var texture: Texture2D = pose.texture
	var origin: Vector2 = pose.origin
	var zoom := height / float(pose.get("span", texture.get_height()))
	figure.texture = texture
	BossFinish.ink(figure, texture)
	figure.scale = Vector2.ONE * zoom
	figure.position = (texture.get_size() * 0.5 - origin) * zoom
	contact.position.x = zoom * float(pose.shoe)
	if handheld != null:
		handheld.position = (Vector2(pose.hand) - origin) * zoom + Vector2(-4, 1)
		handheld.rotation = -0.18 if entering else -0.04

func _draw_existing(distance: float) -> void:
	var image: Texture2D
	if not frames.is_empty():
		pose_index = posmod(floori(distance / 12.0), frames.size())
		image = frames[pose_index]
	else:
		image = MintZombieVisuals.preview(intruder.id, intruder.portrait())
		pose_index = 0
	figure.texture = image
	BossFinish.ink(figure, image)
	var zoom := height / image.get_height()
	figure.scale = Vector2.ONE * zoom
	figure.position = Vector2(0, -height * 0.5 - absf(sin(distance * 0.21)) * 3.5)
	contact.position.x = 0.0

func _wild_dog_stride(distance: float, inward: float) -> void:
	var frame := floori(distance * 0.55)
	var beat := floori(float(frame) / 8.0)
	if inward == 0.0 and beat != stride:
		stride = beat
		if beat > 0: _sound_step(beat % 2 == 0, false)
	pose_index = posmod(frame, 16)
	var texture := WildDog.cel(pose_index)
	figure.texture = texture
	BossFinish.clear(figure)
	var zoom := height / float(WildDog.CEL.y)
	var turn := smoothstep(0.14, 0.88, inward)
	var sx := zoom * lerpf(1.0, 0.72, turn)
	var sy := zoom * lerpf(1.0, 0.94, turn)
	figure.scale = Vector2(sx, sy)
	figure.skew = 0.14 * turn
	figure.rotation = -0.05 * sin(inward * PI)
	figure.position = (Vector2(WildDog.CEL) * 0.5 - WildDog.ORIGIN) * Vector2(sx, sy)
	contact.position.x = sin(float(pose_index) / 16.0 * TAU) * 28.0 * zoom

func _sound_step(alternate: bool, indoors: bool) -> void:
	var pitch := 0.80 if intruder.id == "gargantuar" else (1.24 if intruder.id == "wild_dog" else (1.18 if intruder.id == "imp" else 1.0))
	footfalls.pitch_scale = pitch * (1.06 if alternate else 0.94) * (0.88 if indoors else 1.0)
	footfalls.volume_db = volume - 7.0 if indoors else volume
	footfalls.play()
