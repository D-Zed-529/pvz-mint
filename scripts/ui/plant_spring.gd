extends RefCounted
## Rooted rigid bodies. No nodes or gameplay timers. Release and rebound use
## milliseconds; axes are relative width, relative height and radians of tilt.
const BRACE := {"duration":335.0, "release":Vector2(50.0,190.0), "rebound":155.0,
	"press":1.0, "return_gain":0.24, "eased":true, "axes":Vector3(0.068,-0.115,-0.105)}
const VOLLEY := {"duration":155.0, "release":Vector2(6.2,110.05), "rebound":86.8,
	"press":1.05, "return_gain":0.2, "eased":false, "axes":Vector3(-0.095,0.072,0.0)}

# Shared with stem bending. The last point of a pumpkin can absorb a whole
# bite: the flash is real, but zero shield remaining is not proof of body damage.
static func body_age(p: MintPlant, view: Dictionary, now: float, flash_ms: float) -> float:
	if p.bite_hits != int(view.get("body_hits",0)):
		view["body_hits"] = p.bite_hits
		view["body_struck"] = p.hit_until - flash_ms
	return now - float(view.get("body_struck",-INF))

static func sample(spec: Dictionary, elapsed: float) -> Vector3:
	if elapsed < 0.0 or elapsed >= float(spec.duration): return Vector3.ZERO
	var ramp: Vector2 = spec.release
	var pulse := float(spec.press) * (1.0 - smoothstep(ramp.x,ramp.y,elapsed))
	if elapsed > float(spec.rebound):
		var phase := inverse_lerp(float(spec.rebound),float(spec.duration),elapsed)
		if spec.eased: phase = smoothstep(0.0,1.0,phase)
		pulse -= float(spec.return_gain) * sin(PI * phase)
	return Vector3(spec.axes) * pulse
