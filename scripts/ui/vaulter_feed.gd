extends RefCounted
## Spent vaulter: one whole transparent cel, one foot anchor, no runtime
## patches over the old field_meal. A real impact selects the closed grip.
const SHEET := preload("res://assets/combat/vaulter_feed.png")
const Clock := preload("res://scripts/ui/zombie_bite_clock.gd")
const HALF := 24
const SIZE := Vector2(320,360)
const ORIGIN := Vector2(109,345)
const SPAN := 353.0
static var frames := {}

static func _frame(index: int) -> Dictionary:
	if not frames.has(index):
		var tile := AtlasTexture.new()
		tile.atlas = SHEET
		tile.region = Rect2(Vector2(index % 8, floori(index / 8.0)) * SIZE, SIZE)
		tile.filter_clip = true
		frames[index] = {"texture": tile, "origin": ORIGIN, "span": SPAN, "shoe": 0.0}
	return frames[index]

static func sample(view: Dictionary, z: MintZombie, now: float, lead: float, frozen: bool) -> Dictionary:
	if frozen and view.has("vaulter_hold"):
		return _frame(int(view.vaulter_hold))
	var age := Clock.since(z, now)
	var upcoming := z.visual_bite_count % 2
	var prev := 1 - upcoming
	var frame := 0
	if age < Clock.CONTACT_MS:
		# A real hit has priority, even when a last mouthful has just removed the plant.
		frame = prev * HALF + mini(1, floori(age / 82.0))
		if is_zero_approx(age): view["bite_pose_at"] = now
	elif is_finite(lead) or Clock.first(z):
		# No phantom mouth contact if a planting or immunity restarts cooldown.
		# From a full stride, the hands meet the plant before the first due hit.
		var wait := lead if is_finite(lead) else Clock.remaining(z, now)
		var span := 360.0 if is_finite(lead) else 820.0
		frame = prev * HALF + clampi(floori(12.0 + 12.0 * (1.0 - wait / span)),12,HALF-1)
	else:
		frame = prev * HALF + clampi(floori(Clock.phase(z, now) * HALF),1,HALF-1)
	view["vaulter_hold"] = frame
	return _frame(frame)
