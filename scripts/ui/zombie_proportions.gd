extends RefCounted
## Presentation rulers, not simulation widths/heights or hitboxes.
## The street rig uses a 1000-unit skeleton, while painted cels each supply their own span.
const STREET := 111.0
const WRITER := 114.0
const IMP := 55.0
# Per-atlas conversions to a street-sized standing body; the dance crew has
# a taller hairstyle, and the athlete's held shaft is not part of its body.
const DANCE_CREW := 108.0
const VAULTER := 104.0
const VAULT_INK_RATIO := VAULTER / 133.0
const WING_GAIN := 1.12
const WING_PORCH_LIFT := 61.0
const WING_FACE_FLOOR := 83.0
# From the registered foot to the upper eye/forehead band, including tilt.
# Wing tips and the top of the leather helmet can go behind the HUD.
const WING_FACE_RISE := 318.0
const MINER_HELPER := 108.0
const GIANT_OPEN := 1.06
const GIANT_TIGHT := 0.68
const GIANT_LOW_ZOOM := 0.146
# Soles to scalp in the three full stride cels. The hammer rides higher than
# the scalp and may move behind the foreground seed rack; the face must read.
const GIANT_STRIDE_CROWN := [531.0, 505.0, 531.0]
const GIANT_CROWN_FLOOR := 77.0

static func lawn_span(zombie: MintZombie, fallback: float) -> float:
	if zombie.worker: return MINER_HELPER
	match zombie.id:
		"writer": return WRITER
		"imp": return IMP
		"backup_dancer": return DANCE_CREW
		"pole_vault": return VAULTER
		"newspaper": return 100.0
		_: return fallback

static func giant_lane(_row: int) -> float:
	return GIANT_OPEN

static func giant_zoom(_row: int, _turf: float, zoom: float, _crown_rise: float) -> float:
	return zoom * GIANT_OPEN

static func wing_flight(turf: float, stroke: float) -> Vector2:
	var room := turf - WING_FACE_FLOOR
	var open := smoothstep(96.0, 168.0, room)
	var crest := lerpf(37.0, 71.0, open)
	var flap := lerpf(2.5, 5.5, open)
	# Calculate one scale from the whole flight arc, not a different size at
	# every flap. Only the narrow first lane uses the compact silhouette.
	var zoom := 0.24 * WING_GAIN
	return Vector2(zoom, crest - flap + cos(stroke * TAU) * flap)

static func porch_span(zombie: MintZombie, fallback: float, costume: String) -> float:
	match zombie.id:
		"imp": return 110.0
		"wild_dog": return 126.0
		"backup_dancer": return 225.0
		"newspaper": return 200.0
		"football": return 231.0
	var span := clampf(lawn_span(zombie, fallback) * 1.83, 116.0, 270.0)
	# Intact/dented caps share span. Original fitted portrait cels count the
	# torso, not the cap, which otherwise makes the cone taller than a Giant.
	if costume.begins_with("conehead"): return minf(span, 185.0)
	if costume.begins_with("buckethead"): return minf(span, 200.0)
	return span
