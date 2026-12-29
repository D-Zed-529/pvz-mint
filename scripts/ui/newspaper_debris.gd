extends Node2D
class_name MintNewspaperDebris

const STOCK := preload("res://assets/combat/newspaper_folds.png")
const FRAMES := [Rect2(155, 15, 512, 556), Rect2(941, 13, 436, 546),
	Rect2(93, 679, 596, 243), Rect2(962, 615, 373, 345)]
# Width, forward drift, loft, time to ground, spin, flutter phase, release delay.
const FALL := [
	[31.0, 73.0, 11.0, 685.0, -1.46, 0.18, 0.0], [26.0, 54.0, 0.0, 695.0, 1.25, 0.62, 20.0],
	[18.0, 94.0, 7.0, 535.0, -2.09, 0.86, 43.0], [13.0, -22.0, -13.0, 600.0, 2.32, 0.41, 58.0],
]
const END_MS := 960.0
static var frames: Array[AtlasTexture] = []
var born: float
var ground_offset: float
var direction: float
var pieces: Array[Sprite2D] = []

func start(from: Vector2, lawn_y: float, now: float, travel: float) -> void:
	if frames.is_empty():
		for region: Rect2 in FRAMES:
			var crop := AtlasTexture.new()
			crop.atlas = STOCK
			crop.region = region
			crop.filter_clip = true
			frames.append(crop)
	position = from
	direction = travel
	z_index = 64
	born = now
	ground_offset = maxf(25.0, lawn_y - from.y)
	for frame in frames:
		var piece := Sprite2D.new()
		piece.texture = frame
		add_child(piece)
		pieces.append(piece)
	sync(now)

func sync(now: float) -> bool:
	var elapsed := now - born
	if elapsed >= END_MS: return false
	for index in pieces.size():
		var chip := pieces[index]
		var move: Array = FALL[index]
		var spin_age := elapsed - float(move[6])
		var t := clampf(spin_age / float(move[3]), 0.0, 1.0)
		var flick := sin(t * PI)
		var scale_to_grid := float(move[0]) / maxf(chip.texture.get_width(), chip.texture.get_height())
		var fold := 1.0 - 0.60 * flick * absf(sin((t * 1.55 + float(move[5])) * TAU))
		var reach := 1.0 - pow(1.0 - t, 2.5)
		chip.position.x = direction * (float(move[1]) * (0.06 + reach * 0.94) + flick * 5.0 * sin(t * TAU))
		chip.position.y = pow(t, 1.55) * (ground_offset - 4.0 + index * 2.0) - flick * float(move[2])
		chip.rotation = -direction * (float(move[4]) * t + flick * sin(t * TAU * 1.25 + index) * 0.42)
		chip.scale = Vector2(scale_to_grid * fold, scale_to_grid * lerpf(1.0, 0.42, smoothstep(0.83, 1.0, t)))
		chip.modulate.a = smoothstep(0.0, 45.0, spin_age) * (1.0 - smoothstep(float(move[3]) + 25.0, END_MS - 4.0, elapsed))
	return true
