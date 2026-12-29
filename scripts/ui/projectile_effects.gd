extends Node2D
class_name MintProjectileEffects

const SHADOW := preload("res://assets/combat/ground_shadow.svg")
const CONTACTS := preload("res://assets/combat/projectile_contacts.png")
const SEED_HITS := preload("res://assets/combat/seed_hit_chips.png")
const EMBER_POP := preload("res://assets/combat/ember_pop_contacts.png")
const ICE_CRACK := preload("res://assets/combat/ice_pea_crack.png")
const ELEMENTAL_STARS := preload("res://assets/combat/projectile_elemental_stars.png")
const GOLD_STAR := preload("res://assets/effects/star_projectile.png")
const GOLD_STAR_REGION := Rect2i(47, 28, 1155, 1128)
const STAR_TEXTURE_SPAN := 96
const REGION := {
	"star": Rect2(84, 607, 350, 291),
	"star_ice": Rect2(1096, 587, 369, 345),
}
const FIRE_STAR_CORE := Rect2(579, 602, 286, 292)
const FIRE_STAR_SPARK := Rect2(837, 699, 99, 63)
const STAR_REGION := {"fire": Rect2(74, 120, 738, 608), "ice": Rect2(1016, 123, 648, 612)}
const PEA_BREAK := [Rect2(109, 78, 598, 467), Rect2(943, 224, 201, 207)]
const CORN_BREAK := [Rect2(151, 745, 505, 340), Rect2(917, 790, 237, 261)]
const EMBER_BREAK := [Rect2(331, 170, 313, 200), Rect2(1172, 214, 135, 121)]
const ICE_BREAK := [Rect2(279, 140, 754, 382), Rect2(1530, 259, 294, 213)]
const POP_GROUND := Rect2(60, 745, 793, 123)
const POP_KERNEL := Rect2(1087, 647, 306, 248)
const FUME_CLOUD := preload("res://assets/effects/fume_cloud.png")
const Elements := preload("res://scripts/ui/element_signals.gd")
const CONTACT_TIME := 185.0
# Per visual layer. Reuse the oldest record on overload, never the gameplay projectile.
const MAX_CONTACTS := 128
const MAX_CORN := 32
# Transfer cues never evict actual projectile contacts, even on a chain clear.
const MAX_RELAYS := 24
const RELAY_MS := 260.0
var relays: Array[Dictionary] = []
static var stars := {}

var bursts: Array[Dictionary] = []
var corn_bursts: Array[Dictionary] = []
var now := 0.0

static func star_texture(element: String) -> Texture2D:
	var key := element if STAR_REGION.has(element) else "star"
	if not stars.has(key):
		# The original brushwork is 600–1,155 px wide, but battle shots draw at
		# 17–29 px. Prefilter once; the mip chain avoids rotating subpixel flecks.
		var source: Texture2D = GOLD_STAR if key == "star" else ELEMENTAL_STARS
		var region: Rect2i = GOLD_STAR_REGION if key == "star" else Rect2i(STAR_REGION[key])
		var tile := source.get_image().get_region(region)
		var factor := float(STAR_TEXTURE_SPAN) / float(maxi(tile.get_width(), tile.get_height()))
		tile.resize(maxi(1, roundi(tile.get_width() * factor)), maxi(1, roundi(tile.get_height() * factor)), Image.INTERPOLATE_LANCZOS)
		tile.generate_mipmaps()
		stars[key] = ImageTexture.create_from_image(tile)
	return stars[key]

func contact(kind: String, element: String, at: Vector2, direction: Vector2, born: float, small: bool) -> void:
	var record: Dictionary = bursts.pop_front() if bursts.size() >= MAX_CONTACTS else {}
	record.art = Elements.impact(kind, element)
	record.at = at
	record.direction = direction.normalized()
	record.born = born
	record.span = 18.0 if kind in ["sunflower_seed", "thorn_burst", "spore_small"] else (22.0 if kind == "spore_long" else (25.0 if small else (42.0 if kind == "star" else 35.0)))
	bursts.append(record)

func corn_contact(variant: String, at: Vector2, born: float, hit: bool, miss_from := Vector2.INF, facing := -1.0, plump := false) -> void:
	var record: Dictionary = corn_bursts.pop_front() if corn_bursts.size() >= MAX_CORN else {}
	record.variant = variant
	record.at = at
	record.born = born
	record.hit = hit
	record.miss_from = miss_from
	record.facing = facing
	record.span = MintCornArt.span(variant, plump)
	record.drop_ms = 0.0
	if miss_from.is_finite() and not hit and variant != "popcorn":
		var fall := at.y - miss_from.y - float(record.span) * 0.35
		if fall > 0.0:
			record.drop_ms = clampf(fall * 3.0, 65.0, 120.0)
			var room := maxf(0.0, get_viewport_rect().end.x - at.x - 15.0)
			record.at = at + Vector2(minf(room, minf(21.0, fall * 0.85)), 0.0)
	record.duration = (580.0 if variant == "popcorn" else 205.0) + record.drop_ms
	corn_bursts.append(record)

func relay(family: String, start: Vector2, recipient_id: int, born: float) -> void:
	var cue: Dictionary = relays.pop_front() if relays.size() >= MAX_RELAYS else {}
	cue.family = family
	cue.tag = Elements.ELEMENTS[family].relay
	cue.born = born
	cue.start = start
	cue.target = recipient_id
	cue.tip = start
	relays.append(cue)

# Resolve the moving target only after the current frame has posed all actors.
# No actor references survive a frame, and hidden/expired tags end the trail.
func follow_relays(live: Dictionary) -> void:
	for i in range(relays.size()-1,-1,-1):
		var cue: Dictionary = relays[i]
		var actor: Dictionary = live.get(cue.target,{})
		var tag: Sprite2D = actor.get("statuses",{}).get(cue.tag)
		if tag == null or not tag.is_visible_in_tree():
			relays.remove_at(i)
		else:
			cue.tip = to_local(tag.global_position)

func sync(clock: float) -> void:
	var active := not bursts.is_empty() or not corn_bursts.is_empty() or not relays.is_empty()
	now = clock
	while not relays.is_empty() and now - float(relays.front().born) >= RELAY_MS: relays.pop_front()
	while not bursts.is_empty() and now - float(bursts.front().born) >= CONTACT_TIME: bursts.pop_front()
	for index in range(corn_bursts.size() - 1, -1, -1):
		var burst := corn_bursts[index]
		if now - float(burst.born) >= float(burst.duration): corn_bursts.remove_at(index)
	if active: queue_redraw()

# Three shrinking atlas chips, not additional shots. Opposite bends keep a
# simultaneous burn and slow distinct. Leave the actor's existing timer visible.
func _draw_relay(cue: Dictionary) -> void:
	var form: Dictionary = Elements.ELEMENTS[cue.family]
	var ice: bool = cue.family == "ice"
	var region: Rect2 = ICE_BREAK[1] if ice else EMBER_BREAK[1]
	var sheet: Texture2D = ICE_CRACK if ice else EMBER_POP
	var axis: Vector2 = cue.tip - cue.start
	var bend := axis.normalized().orthogonal() * minf(axis.length()*0.24,30.0) * float(form.bend)
	var phase := (now - float(cue.born)) / RELAY_MS
	var angle := axis.angle()
	for i in range(2,-1,-1):
		var t := (phase - 0.092*i) / 0.816
		if t < 0.0 or t >= 1.0: continue
		var spot: Vector2 = cue.start + axis*t + bend*sin(t*PI)
		if spot.y < 92.0: continue
		var width := (15.0 - 3.0*i) * (1.0 - 0.28*t)
		var size := region.size * (width / region.size.x)
		var alpha := (1.0 - 0.19*i) * (1.0 - smoothstep(0.8,1.0,t))
		draw_set_transform(spot,angle+t*float(form.bend)*1.7)
		draw_texture_rect_region(sheet,Rect2(-size*0.5,size),region,Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

# The model has finished its one hit check. Carry just the painted payload and
# shadow below the aim point, on the same clock and budget as the ground cue.
func _fall_to_turf(cue: Dictionary, t: float) -> void:
	var kind: String = cue.variant
	var tile := MintCornArt.flight(kind)
	var span := float(cue.span)
	var size := tile.get_size() * (span / maxf(tile.get_width(), tile.get_height()))
	var floor_at: Vector2 = cue.at
	var start: Vector2 = cue.miss_from
	var center := Vector2(lerpf(start.x, floor_at.x, t), lerpf(start.y, floor_at.y - span * 0.35, t * (0.75 + 0.25 * t)))
	var width := 24.0 if kind == "butter" else span * 0.79
	var shade := Vector2(width, width * 0.26)
	draw_texture_rect(SHADOW, Rect2(Vector2(center.x, floor_at.y) - shade * 0.5, shade), false, Color(1, 1, 1, 0.4))
	draw_set_transform(center, MintCornArt.rotation_at(kind, 1.0 + t * 0.08))
	draw_texture_rect(tile, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for cue: Dictionary in relays: _draw_relay(cue)
	for burst: Dictionary in bursts:
		var p := clampf((now - float(burst.born)) / CONTACT_TIME, 0.0, 1.0)
		var direction: Vector2 = burst.direction
		var at: Vector2 = burst.at
		if burst.art in ["pea", "fire", "ice", "sunflower_seed", "thorn_burst"]:
			# Small golden seed chips reuse the existing corn contact atlas.
			_seed_hit(at, direction.angle(), p, float(burst.span), "corn" if burst.art in ["sunflower_seed", "thorn_burst"] else burst.art)
			continue
		if burst.art in ["spore_small", "spore_long"]:
			_spore_hit(at, direction, p, float(burst.span))
			continue
		if burst.art == "star_fire":
			_fire_star_hit(at, direction, p, float(burst.span))
			continue
		if not REGION.has(burst.art): continue
		var art: Rect2 = REGION[burst.art]
		var span := float(burst.span) * lerpf(0.55, 1.22, 1.0 - (1.0 - p) * (1.0 - p))
		var iced_star: bool = burst.art == "star_ice"
		var size := art.size * span / maxf(art.size.x, art.size.y)
		var core := at + direction * (3.0 + 7.0 * p)
		if iced_star:
			size *= 0.94
			core.y -= 3.0
		draw_set_transform(core, direction.angle())
		var opacity := 1.0 - smoothstep(0.24, 1.0, p)
		draw_texture_rect_region(CONTACTS, Rect2(-size * 0.5, size), art, Color(1, 1, 1, opacity))
		if iced_star: _ice_fan(at, direction, p, float(burst.span), true)
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	for burst: Dictionary in corn_bursts:
		var age := now - float(burst.born)
		var drop := float(burst.drop_ms)
		if age < drop and drop > 0.0:
			_fall_to_turf(burst, clampf(age / drop, 0.0, 1.0))
			continue
		var p := clampf((age - drop) / (float(burst.duration) - drop), 0.0, 1.0)
		var at: Vector2 = burst.at
		if burst.variant == "popcorn":
			_popcorn(at, p)
		elif burst.variant == "normal":
			_seed_hit(at, -0.24, p, 39.0 if burst.hit else 22.0, "corn")
		else:
			var tile := MintCornArt.tile("splash")
			var width := lerpf(16.0, 30.0 if burst.hit else 22.0, smoothstep(0.0, 0.75, p))
			var size := tile.get_size() * (width / tile.get_width())
			var point := at - Vector2(0.0, sin(p * PI) * 5.0)
			if burst.hit:
				# Follow the brim at contact, then clear the steady butter tag and the tray.
				var skim := smoothstep(0.0, 0.64, p)
				point = at + Vector2(-float(burst.facing) * (5.0 + 23.0 * skim), 5.0 + 5.0 * skim)
			draw_texture_rect(tile, Rect2(point - size * 0.5, size), false, Color(1, 1, 1, 1.0 - smoothstep(0.24, 1.0, p)))

func _spore_hit(at: Vector2, direction: Vector2, age: float, span: float) -> void:
	var fade := 1.0 - smoothstep(0.22, 1.0, age)
	var expand := smoothstep(0.0, 0.72, age)
	var center := at + direction * (2.0 + 5.0 * age)
	var cloud_w := span * lerpf(1.15, 2.05, expand)
	var cloud_h := cloud_w * (float(FUME_CLOUD.get_height()) / maxf(1.0, float(FUME_CLOUD.get_width())))
	draw_texture_rect(FUME_CLOUD, Rect2(center - Vector2(cloud_w, cloud_h) * 0.5, Vector2(cloud_w, cloud_h)), false, Color(0.84, 0.50, 1.0, 0.78 * fade))
	var r := span * lerpf(0.24, 0.48, expand)
	draw_circle(center, r * 0.65, Color(0.95, 0.84, 1.0, 0.65 * fade))
	for i in 4:
		var ang := direction.angle() + PI + float(i - 1.5) * 0.55
		var drop := at + Vector2.from_angle(ang) * (span * (0.28 + 0.74 * expand)) + Vector2(0.0, age * age * 5.0)
		var dr := lerpf(3.8, 1.4, age)
		draw_circle(drop, dr, Color(0.84, 0.54, 1.0, 0.85 * fade))
		draw_circle(drop + Vector2(-dr * 0.25, -dr * 0.25), dr * 0.35, Color(1.0, 0.94, 1.0, 0.75 * fade))

func _fire_star_hit(at: Vector2, direction: Vector2, age: float, span: float) -> void:
	var release := 1.0 - pow(1.0 - age, 2.4)
	var reach := span / 42.0
	var center := at + (direction * (3.0 + 13.0 * release) - Vector2(0, 8.0 + 19.0 * release)) * reach
	var size := FIRE_STAR_CORE.size * (span * lerpf(0.52, 0.99, release) / FIRE_STAR_CORE.size.y)
	draw_set_transform(center, direction.angle() + age * 0.40)
	draw_texture_rect_region(CONTACTS, Rect2(-size * 0.5, size), FIRE_STAR_CORE,
		Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.22, 0.77, age)))
	for i in (2 if span >= 32.0 else 1):
		var t := clampf((age - 0.14 - i * 0.10) / 0.72, 0.0, 1.0)
		if t <= 0.0 or t >= 1.0: continue
		var curl := sin(t * PI * 0.72)
		var point := at + (direction * (8.0 + (14.0 + i * 10.0) * t) - Vector2(0, 9.0 + (31.0 - i * 8.0) * curl)) * reach
		var spark_size := FIRE_STAR_SPARK.size * ((10.0 - i * 2.0) * reach / FIRE_STAR_SPARK.size.x)
		draw_set_transform(point, direction.angle() + t * 1.3)
		draw_texture_rect_region(CONTACTS, Rect2(-spark_size * 0.5, spark_size), FIRE_STAR_SPARK,
			Color(1, 1, 1, smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.52, 1.0, t))))
	draw_set_transform(Vector2.ZERO)

func _seed_hit(at: Vector2, angle: float, phase: float, span: float, seed: String) -> void:
	var corn := seed == "corn"
	var ember := seed == "fire"
	var ice := seed == "ice"
	var pieces := EMBER_BREAK if ember else (CORN_BREAK if corn else PEA_BREAK)
	var sheet := EMBER_POP if ember else SEED_HITS
	if ice:
		pieces = ICE_BREAK
		sheet = ICE_CRACK
	var unfold := 1.0 - pow(1.0 - phase, 3.0)
	var reach := span / 35.0
	var core: Rect2 = pieces[0]
	var size := core.size * (span * lerpf(0.64, 1.13, unfold) / core.size.x)
	var lift := -sin(phase * PI) * (9.0 if ice else (5.0 if corn else 0.0))
	draw_set_transform(at + Vector2(2.0 + 4.0 * phase, 0).rotated(angle) + Vector2(0, lift), angle)
	draw_texture_rect_region(sheet, Rect2(-size * 0.5, size), core,
		Color(1, 1, 1, 1.0 - smoothstep(0.22, 0.79, phase)))
	if ice:
		_ice_fan(at, Vector2.from_angle(angle), phase, span)
		return
	var chip: Rect2 = pieces[1]
	for i in (2 if span >= 32.0 else 1):
		var age := clampf((phase - 0.10 - i * 0.06) / (0.90 - i * 0.06), 0.0, 1.0)
		if age == 0.0: continue
		var flip := 1.0 if i == 0 else -1.0
		var travel := 1.0 - (1.0 - age) * (1.0 - age)
		var spread := Vector2((10.0 + 13.0 * travel) * flip if corn else 11.0 + 18.0 * travel,
			-4.0 - sin(age * PI) * (7.0 if ember else 11.0) + flip * age * 9.0)
		var fragment := chip.size * ((8.0 - 2.0 * i) * reach / chip.size.y)
		draw_set_transform(at + spread.rotated(angle) * reach, angle + flip * (0.22 + age * 1.75))
		draw_texture_rect_region(sheet, Rect2(-fragment * 0.5, fragment), chip,
			Color(1, 1, 1, 1.0 - smoothstep(0.38, 1.0, age)))
	draw_set_transform(Vector2.ZERO)

# One atlas slice, no particle nodes. Scatter away from the coat and keep
# gravity in screen space even for a rear shot or a vertical star.
static func ice_offset(direction: Vector2, i: int, t: float) -> Vector2:
	var side := -direction.x
	if absf(side) < 0.25: side = 0.72 if i % 2 == 0 else -0.72
	var drift := t * (2.0 - t)
	return Vector2(side * (4.0 + (26.0 - 8.0 * i) * drift),
		-3.0 - (19.0 + 6.0 * i) * drift + (15.0 + 5.0 * i) * t * t)

func _ice_fan(at: Vector2, direction: Vector2, phase: float, span: float, star_hit := false) -> void:
	var chip: Rect2 = ICE_BREAK[1]
	var radius := minf(1.08, span / 35.0)
	for i in (3 if span >= 32.0 else 1):
		var start := (0.055 + i * 0.058) if star_hit else (0.08 + i * 0.065)
		var t := clampf((phase - start) / (1.0 - start), 0.0, 1.0)
		if t <= 0.0: continue
		var width := (10.8 - 1.9 * i) if star_hit else (9.0 - 1.9 * i)
		var size := chip.size * (width * radius / chip.size.y)
		var drift := ice_offset(direction, i, t)
		# The star's extra chipped rim reads beyond oblique silhouettes; pea ice is unchanged.
		if star_hit:
			drift.x *= 1.16
			drift.y -= 3.0 + (7.0 + 1.5 * i) * t * (2.0 - t)
		var spin := (0.22 + t * 1.75) * (1.0 if i == 0 else -1.0)
		draw_set_transform(at + drift * radius, direction.angle() + spin)
		draw_texture_rect_region(ICE_CRACK, Rect2(-size * 0.5, size), chip,
			Color(1, 1, 1, 1.0 - smoothstep(0.40, 1.0, t)))
	draw_set_transform(Vector2.ZERO)

func _popcorn(at: Vector2, phase: float) -> void:
	var fan := smoothstep(0.0, 0.48, phase)
	var cloud := POP_GROUND.size * (lerpf(46.0, 185.0, fan) / POP_GROUND.size.x)
	var fade := 1.0 - smoothstep(0.35, 0.89, phase)
	draw_texture_rect_region(EMBER_POP, Rect2(at - cloud * Vector2(0.5, 0.83), cloud), POP_GROUND, Color(1, 1, 1, fade))
	for i in 5:
		var delay := i * 0.033
		var t := clampf((phase - delay) / (0.88 - delay), 0.0, 1.0)
		if t <= 0.0: continue
		var drift := 1.0 - (1.0 - t) * (1.0 - t)
		var spread := float(i - 2) * (6.0 + 31.0 * drift)
		var lift := 4.0 * t * (1.0 - t) * (22.0 + float((i + 1) % 3) * 10.0)
		var kernel := POP_KERNEL.size * ((12.0 - float(i % 3) * 1.3) / POP_KERNEL.size.x)
		draw_set_transform(at + Vector2(spread, -4.0 - lift), float(i - 2) * t * 0.76)
		draw_texture_rect_region(EMBER_POP, Rect2(-kernel * 0.5, kernel), POP_KERNEL,
			Color(1, 1, 1, 1.0 - smoothstep(0.64, 1.0, t)))
	draw_set_transform(Vector2.ZERO)
