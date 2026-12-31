extends RefCounted
## Painted poses share one silhouette envelope. Sample only battle time so
## pausing or rendering twice never advances an action. No ghost sprites.

# Crouch the stalk before switching to the tucked cap. When rising, expose
# the muzzle immediately if a spore has already been fired. Reversals start
# from the last visible height rather than assuming a completed crouch.
static func shroom(view: Dictionary, plant: MintPlant, now: float) -> String:
	var target := plant.art
	if view.is_empty(): return target
	if target not in ["coffee_scaredy","coffee_scaredy_hide"]:
		# Evolution can interrupt a crouch. Never constrain the next cap
		# to the size of the old one.
		if view.has("cap_goal"):
			view.erase("cap_goal")
			view.erase("cap_lift")
			view.erase("cap_from")
			view.erase("cap_at")
		return target
	var down := target == "coffee_scaredy_hide"
	var goal := 0.0 if down else 1.0
	var old: String = view.path.get_file()
	if old not in ["coffee_scaredy","coffee_scaredy_hide"]: return target
	if view.get("cap_goal",old) != target:
		view.cap_goal = target
		view.cap_at = now
		view.cap_from = view.get("cap_lift",1.0-goal)
	if not view.has("cap_at"): return target
	var age := now - float(view.cap_at)
	var span := 164.0 if down else 217.0
	var lift := lerpf(view.cap_from,goal,smoothstep(0.0,span,age))
	var spring := sin(PI * smoothstep(span,span+125.0,age))
	view.cap_lift = lift + (-0.085 if down else 0.064)*spring
	if age >= span+125.0:
		view.erase("cap_at")
		return target
	if not down and plant.last_shot >= float(view.cap_at)-17.0: return target
	return "coffee_scaredy" if lift > 0.36 else "coffee_scaredy_hide"

static func shroom_size(view: Dictionary, sprite: Sprite2D) -> void:
	if not view.has("cap_at"): return
	var lift: float = view.cap_lift
	var tucked := Vector2(66,66.0 * 375 / 512)
	var upright := Vector2(86.0 * 361 / 512,86)
	var box := tucked.lerp(upright,lift)
	box.x += 2.2 * sin(PI * lift)
	sprite.scale = box / sprite.texture.get_size()

# Single heads in the anticipation/opening cels sit to the left of the
# idle face. Let the idle stem start the bend and finish the recovery.
static func flower(sprite: Sprite2D, twin: bool, phase: float, opened: bool) -> void:
	var u := smoothstep(0.0,1.0,phase)
	var dip := 0.035
	var rest := 0.0 if twin else 0.16
	var start := 75.0 if twin else 82.0
	var low := 69.0 if twin else 71.0
	var height := lerpf(start,low,u)
	sprite.rotation = lerpf(rest,dip,u)
	if opened:
		var rise := smoothstep(0.0,0.42,phase)
		var recover := smoothstep(0.42,1.0,phase)
		height = lerpf(low,start+4.0,rise)-4.0*recover
		sprite.rotation = lerpf(dip,-0.045,rise)+(rest+0.045)*recover
	var root := (sprite.texture.get_size()*0.5 - sprite.offset).y
	sprite.scale.y = height / root
	if not twin:
		sprite.scale.x *= 1.0 + 0.073 * (u if opened else 1.0-u)

# The painted squash frames have very different aspect ratios. Animate the
# width/height of the body continuously instead of re-fitting each crop.
static func squash(extent: Vector2, t: float, returning: bool) -> Vector2:
	var rest := Vector2(0.905,1.0)
	var brace := Vector2(1.045,0.77)
	var leap := Vector2(0.776,1.0)
	if returning:
		return extent * brace.lerp(leap,smoothstep(0.0,0.35,t)).lerp(rest,smoothstep(0.48,1.0,t))
	var box := rest.lerp(brace,smoothstep(0.0,0.16,t))
	box = box.lerp(leap,smoothstep(0.16,0.38,t))
	return extent * box.lerp(Vector2(0.843,0.968),smoothstep(0.63,1.0,t))
