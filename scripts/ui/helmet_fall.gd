extends Node2D
class_name MintHelmetFall

const Contact := preload("res://scripts/ui/gear_contact.gd")
const FamilyArt := preload("res://scripts/ui/street_family_art.gd")
const FRAGMENTS := preload("res://assets/combat/street_loose_helmets.png")
const SHADOW := preload("res://assets/combat/ground_shadow.svg")
const CONE := Rect2(16, 492, 584, 685)
const BUCKET := Rect2(616, 492, 802, 524)
const END_MS := 875.0
static var fragments: Dictionary = {}

var piece := Sprite2D.new()
var shadow := Sprite2D.new()
var source: Vector2
var landing: Vector2
var started: float
var away: float
var chipped: bool
var flight: float
var art_width: float
var flight_layer := 65
var chip_support := Vector4.ZERO
var profile := PackedVector2Array()

func start(texture: Texture2D, old_helmet: String, stays_on: bool, release: Vector2,
	feet: Vector2, direction: float, now: float, fitted_span := 0.0) -> void:
	chipped = stays_on
	away = -direction
	source = release
	started = now
	flight = 280.0 if chipped else 354.0
	var turf := MintLawnProjection.SCREEN_RECT.grow(-4.0)
	landing = Vector2(clampf(feet.x + away * (71.0 if chipped else 93.0), turf.position.x + 22.0, turf.end.x - 22.0),
		minf(feet.y + (1.0 if chipped else 5.0), turf.end.y - 3.0))
	var cone := old_helmet.begins_with("conehead")
	var reusing := FamilyArt.same_crown(texture)
	var cut: Texture2D = FamilyArt.chip(old_helmet) if reusing and chipped else null
	if chipped: piece.texture = cut if cut != null else _fragment(cone)
	else: piece.texture = texture
	art_width = (23.0 if cone else 27.0) if chipped else (34.0 if cone else 41.0)
	# A puppet supplies the worn size, too, even when the crown is a loose PNG.
	var fitted := not chipped and fitted_span > 0.0
	if fitted: art_width = fitted_span
	if cut != null: art_width = minf(16.0, art_width)
	if chipped:
		chip_support = (Contact.CONE if cone else Contact.PAIL)[int(away < 0.0)] * art_width
	piece.scale = Vector2.ONE * art_width / maxf(piece.texture.get_width(), piece.texture.get_height())
	if reusing or fitted: piece.flip_h = direction > 0.0
	if reusing: _read_contour()
	shadow.texture = SHADOW
	add_child(shadow)
	add_child(piece)
	sync(now)

func _read_contour() -> void:
	var image := piece.texture.get_image()
	if image == null or image.is_empty(): return
	var size := Vector2(image.get_size())
	var mirror := -1.0 if piece.flip_h else 1.0
	for y in image.get_height():
		var low := image.get_width()
		var high := -1
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.30:
				low = mini(low, x)
				high = maxi(high, x)
		if high >= 0:
			profile.append(Vector2((low - size.x * 0.5) * mirror, y - size.y * 0.5) * piece.scale.x)
			profile.append(Vector2((high - size.x * 0.5) * mirror, y - size.y * 0.5) * piece.scale.x)

static func _fragment(cone: bool) -> AtlasTexture:
	if not fragments.has(cone):
		var trim := AtlasTexture.new()
		trim.atlas = FRAGMENTS
		trim.region = CONE if cone else BUCKET
		trim.filter_clip = true
		fragments[cone] = trim
	return fragments[cone]

func sync(now: float) -> bool:
	var age := now - started
	if age >= END_MS: return false
	var in_air := age < flight
	z_index = flight_layer if in_air else 7
	var p := clampf(age / flight, 0.0, 1.0)
	var rebound := clampf((age - flight) / 132.0, 0.0, 1.0)
	var arc := sin(p * PI) * minf(33.0, maxf(2.0, source.y - 105.0))
	var bounce := sin(rebound * PI) * (3.5 if chipped else 6.0)
	piece.rotation = away * (lerpf(-0.18, 1.54 if chipped else 1.13, p)
		+ lerpf(0.0, 0.39, rebound))
	var half := piece.get_rect().size * piece.scale * 0.5
	var sole := absf(sin(piece.rotation)) * half.x + absf(cos(piece.rotation)) * half.y
	# Keep the original arc, then seat the visible contour rather than the transparent corner.
	if not profile.is_empty():
		var visible_sole := 0.0
		var turn := Vector2(sin(piece.rotation), cos(piece.rotation))
		for point in profile: visible_sole = maxf(visible_sole, turn.dot(point))
		sole = lerpf(sole, visible_sole, smoothstep(0.62, 1.0, p))
	elif chipped:
		sole = lerpf(sole,Contact.sole(chip_support,rebound),smoothstep(0.70,1.0,p))
	var x := lerpf(source.x, landing.x, 1.0 - pow(1.0 - p, 1.42))
	if not in_air:
		x = Contact.on_grass(x + away * 5.0 * rebound,chip_support,21.0)
	piece.position = Vector2(x, lerpf(source.y, landing.y - sole, p * p) - arc - bounce)
	var opacity := 1.0 - smoothstep(662.0, END_MS, age)
	piece.modulate.a = opacity
	var closeness := smoothstep(0.46, 1.0, p)
	shadow.position = Vector2(x + 2.0, landing.y + 2.0)
	shadow.scale = Vector2(art_width * lerpf(0.48, 1.13, p), 10.0) / SHADOW.get_size()
	shadow.modulate.a = closeness * opacity * 0.85
	return true
