extends Control
class_name MintBreachView
## The lane is frozen at defeat; the porch owns only the camera, actor and sound.

signal finished

const PORCH := preload("res://assets/combat/breach_porch.png")
const PORCH_LIGHT := preload("res://ui/shaders/porch_lighting.gdshader")
const AIR := preload("res://assets/audio/porch_air.wav")
const SIZE := Vector2(1000, 600)
const FOCUS := Vector2(328, 405)
const ENTRY := Vector2(328, 464)
const OUTSIDE := Vector2(926, 505)
const DOOR_DEPTH := Vector2(-23, -76)

var intruder: MintZombie
var shot := Node2D.new()
var actor := MintBreachActor.new()
var foreground := Node2D.new()
var light_grade := ShaderMaterial.new()
var pose_index: int:
	get: return actor.pose_index

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var matte := ColorRect.new()
	matte.color = Color("#130e0c")
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shot)
	var backdrop := Sprite2D.new()
	backdrop.texture = PORCH
	light_grade.shader = PORCH_LIGHT
	backdrop.material = light_grade
	backdrop.centered = false
	backdrop.scale = SIZE / PORCH.get_size()
	shot.add_child(backdrop)
	actor.intruder = intruder
	shot.add_child(actor)
	actor.position = OUTSIDE
	shot.add_child(foreground)
	# The door, jamb and sill cover the actor in their original paint coordinates.
	_mask([Vector2(168, 252), Vector2(197, 156), Vector2(219, 141), Vector2(236, 150),
		Vector2(243, 179), Vector2(244, 296), Vector2(254, 304), Vector2(254, 315),
		Vector2(243, 321), Vector2(242, 427), Vector2(188, 482), Vector2(169, 479)])
	if intruder.id == "gargantuar":
		# The wider hammer can reach past the door leaf once the giant is inside.
		_mask([Vector2(76, 111), Vector2(214, 111), Vector2(217, 145), Vector2(199, 159),
			Vector2(172, 254), Vector2(174, 483), Vector2(76, 511)])
	_mask([Vector2(403, 185), Vector2(464, 176), Vector2(465, 428), Vector2(452, 444), Vector2(403, 431)])
	_mask([Vector2(168, 469), Vector2(405, 415), Vector2(448, 429), Vector2(456, 445), Vector2(167, 514), Vector2(163, 498)])
	foreground.hide()
	shot.hide()
	var shutter := ColorRect.new()
	shutter.color = Color("#130e0c")
	shutter.modulate.a = 0.0
	shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shutter)
	shutter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var breeze := AudioStreamPlayer.new()
	breeze.bus = &"SFX"
	breeze.stream = AIR
	breeze.volume_db = -17
	add_child(breeze)
	var timeline := create_tween()
	timeline.tween_property(shutter, "modulate:a", 1.0, 0.19).set_trans(Tween.TRANS_SINE)
	timeline.tween_callback(shot.show)
	timeline.tween_callback(breeze.play)
	timeline.tween_property(shutter, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE)
	timeline.parallel().tween_method(_approach, 0.0, 1.0, 1.66)
	timeline.tween_callback(_intruder_voice)
	timeline.tween_method(_enter, 0.0, 1.0, 0.69).set_trans(Tween.TRANS_SINE)
	timeline.tween_interval(0.11)
	timeline.tween_property(shutter, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
	timeline.finished.connect(finished.emit)

func _intruder_voice() -> void:
	if intruder == null: return
	if intruder.id == "wild_dog":
		MintAudio.play_sfx("dog_bark", -2.5, 0.94)
	elif intruder.id == "gargantuar":
		MintAudio.play_sfx("giant_roar", -2.0, 0.88)
	else:
		MintAudio.play_sfx("zombie_groan_3", -3.0, 0.92)

func _mask(points: PackedVector2Array) -> void:
	var piece := Polygon2D.new()
	piece.texture = PORCH
	piece.material = light_grade
	piece.polygon = points
	var uv := PackedVector2Array()
	for point in points: uv.append(point * PORCH.get_size() / SIZE)
	piece.uv = uv
	foreground.add_child(piece)

func _camera(zoom: float) -> void:
	var vp := size if size.x > 0.0 and size.y > 0.0 else get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0: vp = SIZE
	var cover := maxf(vp.x / SIZE.x, vp.y / SIZE.y)
	var base_offset := (vp - SIZE * cover) * 0.5
	shot.scale = Vector2.ONE * (cover * zoom)
	shot.position = base_offset + FOCUS * cover * (1.0 - zoom)

func _approach(amount: float) -> void:
	var travel := amount
	if intruder.id == "normal" and not intruder.worker:
		# Ease the walk into the threshold without adding a pause to the shot.
		# Drive the feet by distance so they don't keep stepping at the old speed.
		const BRAKE_SPAN := 0.26
		var near := clampf(1.0 - (1.0 - amount) / BRAKE_SPAN, 0.0, 1.0)
		travel += BRAKE_SPAN * 0.9 * near * near * (1.0 - near)
	actor.position = OUTSIDE.lerp(ENTRY, travel)
	actor.position.y += sin(travel * PI) * (28.0 if intruder.id == "gargantuar" else 21.0)
	_camera(lerpf(1.0, 1.055, amount))
	actor.walk(travel * 82.0)

func _enter(amount: float) -> void:
	if amount > 0.18: foreground.show()
	actor.position = ENTRY + DOOR_DEPTH * amount
	actor.scale = Vector2.ONE * lerpf(1.0, 0.73 if intruder.id == "gargantuar" else 0.79, amount)
	_camera(lerpf(1.055, 1.107, amount))
	var turning := MintBreachActor.BOSS_TRANSFER.has(intruder.id) or actor.fitted_key == "newspaper_angry"
	var shade := smoothstep(0.33 if turning else 0.15, 0.88 if turning else 0.84, amount)
	var tint := Color.WHITE.lerp(Color("#504745"), shade)
	tint.a = 1.0 - smoothstep(0.58 if turning else 0.41, 1.0, amount)
	actor.modulate = tint
	actor.enter(amount)
