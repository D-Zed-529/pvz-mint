extends RefCounted
## Loose pieces, not worn gear. Alpha-contour supports at landing, mid-rebound,
## rest, then max horizontal radius, all as fractions of the longest side.
## Each pair is positive/negative spin. See tools/gear_contact.py.
const CONE := [Vector4(0.403,0.492,0.562,0.503),Vector4(0.432,0.335,0.230,0.605)]
const PAIL := [Vector4(0.487,0.507,0.508,0.353),Vector4(0.502,0.478,0.483,0.469)]
const FIELD_SIZE := 25.0
const FIELD := Vector4(0.425,0.432,0.411,0.519) * FIELD_SIZE

static func sole(profile: Vector4, rebound: float) -> float:
	if rebound < 0.5: return lerpf(profile.x,profile.y,rebound*2.0)
	return lerpf(profile.y,profile.z,rebound*2.0-1.0)

static func on_grass(x: float, profile: Vector4, clearance: float) -> float:
	var margin := maxf(clearance,profile.w+2.0)
	var turf := MintLawnProjection.SCREEN_RECT
	return clampf(x,turf.position.x+margin,turf.end.x-margin)
