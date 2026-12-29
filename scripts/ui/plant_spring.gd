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

# Shells and short plants have no free stalk. Breathe about the planted
# pivot and allow the shot spring to change the silhouette independently.
static func rest(p: MintPlant, view: Dictionary, now: float, flash: float) -> Vector2:
	var phase := now * (0.0042 if p.id == "starfruit" else 0.0031) + p.cell.x*1.53 + p.cell.y*0.89
	var breath := sin(phase) + 0.23*sin(phase*2.0 - 0.57)
	var tip := sin(phase - 0.53) - 0.16*cos(phase*2.0)
	var amplitude := 0.063 if p.id in ["starfruit","chomper"] else 0.031
	var tilt := tip * amplitude
	var size := 1.0 + breath * (0.011 if p.id == "wallnut" else 0.022)
	if p.id != "wallnut":
		var t := body_age(p,view,now,flash) / 290.0
		if t >= 0.0 and t < 1.0:
			var pulse := smoothstep(0.0,0.14,t) * (1.0-smoothstep(0.14,0.55,t))
			pulse -= 0.34 * sin(PI * smoothstep(0.45,1.0,t))
			tilt -= 0.10 * pulse * float(view.get("bitten_from",1.0))
			size -= 0.067 * pulse
	return Vector2(tilt,size)
