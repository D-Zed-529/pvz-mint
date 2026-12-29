extends RefCounted
## Ease between two already-drawn cels. The ground line y=0 is fixed.
## Warping just before and after the cut avoids ghosted, doubled limbs.

static func anchored(current: Vector2, outgoing: Vector2, incoming: Vector2, weight: float) -> Transform2D:
	if current.y >= -1.0: return Transform2D.IDENTITY
	var target := outgoing.lerp(incoming, smoothstep(0.0, 1.0, weight))
	var shear := clampf((target.x - current.x) / current.y, -0.13, 0.13)
	var rise := clampf(target.y / current.y, 0.91, 1.09)
	return Transform2D(Vector2.RIGHT, Vector2(shear, rise), Vector2.ZERO)
