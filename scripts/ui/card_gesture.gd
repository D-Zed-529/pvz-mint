extends RefCounted
## One owner of a painted face's vertical motion, tilt and press scale.
## The Button, reveal alpha, shop's horizontal slide and rejection shake stay independent.
const PACKET := {"lift": -4.0, "press": 2.0, "shrink": 0.94, "seconds": 0.16}
const BENCH := {"lift": -6.0, "press": 1.0, "shrink": 0.95, "seconds": 0.22, "tilt": -0.042}
const DISPLAY := {"lift": -4.0, "press": 0.0, "shrink": 0.95, "seconds": 0.22, "tilt": -0.025, "choice": -7.0}

var motion: Tween

func _replace(face: Control) -> void:
	if motion != null: motion.kill()
	motion = face.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func arrive(face: Control, delay: float) -> void:
	_replace(face)
	face.position.y = 16.0
	motion.tween_property(face,"position:y",0.0,0.39).set_delay(delay)

func pose(face: Control, spec: Dictionary, raised: bool, held: bool, choice := false) -> Tween:
	_replace(face)
	var tilt := spec.has("tilt")
	var y := float(spec.lift) if raised else 0.0
	if choice: y = float(spec.choice)
	if held: y = float(spec.press) + (0.0 if tilt else y)
	var lift := motion.tween_property(face,"position:y",y,spec.seconds)
	if tilt: motion.tween_property(face,"rotation",spec.tilt if raised and not held else 0.0,spec.seconds)
	else: lift.set_trans(Tween.TRANS_QUAD)
	motion.tween_property(face,"scale",Vector2.ONE * (float(spec.shrink) if held else 1.0),0.19 if tilt else 0.20)
	return motion
