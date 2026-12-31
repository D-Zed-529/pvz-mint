extends RefCounted
## Street-body locomotion, in thousandths of painted height. Travel drives
## feet; only active battle milliseconds drive balance and breathing.
const WALK := {"stop_ms":215.0, "lift":46.0, "arms":83.0, "rate":0.0040, "depth":0.014}
const STEADY := {"stop_ms":230.0, "lift":42.0, "arms":75.0, "rate":0.0036, "depth":0.013}
const STYLES := {"buckethead":STEADY}
const HALF_STEP := 108.0

var style: Dictionary
var stride := 0.0
var contact := 0.0
var breath := 0.0
var swing := 0.0
var phase := 0.0
var front := 0

func start(actor: MintZombie) -> void:
	# Body style persists through armor damage; never snap when a hat is lost.
	style = STYLES.get(actor.id,WALK)
	stride = fposmod(actor.x / 77.0 + actor.row * 0.37,1.0)
	phase = fposmod(roundf(actor.x*0.25)*0.137 + actor.row*2.39996,TAU)

func advance(dt: float, travel: float, stance: float) -> float:
	var previous := contact
	contact = move_toward(contact, stance, dt / float(style.stop_ms))
	# Lowering a worker's pick does not slow its legs. World travel already
	# includes ice, changes of speed and the last step into contact.
	stride += travel / (4.0*HALF_STEP)
	if previous==0.0 and stance>0.0:
		front = posmod(roundi(stride*2.0),2)
	phase = fposmod(phase + dt*float(style.rate),TAU)
	breath = sin(phase)*float(style.depth)
	var step := sin(TAU*stride)*(1.0-contact)
	swing = step*float(style.arms)
	return step

func sole(index: int, _braking: float) -> Vector3:
	var cycle := fposmod(stride+0.5*index,1.0)
	var lift := maxf(0.0,cycle*2.0-1.0)
	var x := lerpf(-HALF_STEP,HALF_STEP,cycle*2.0) if cycle<0.5 else lerpf(HALF_STEP,-HALF_STEP,smoothstep(0.0,1.0,lift))
	var arc := sin(PI*lift)
	var at := Vector2(36.0+x,-float(style.lift)*arc)
	# Never slide the loaded sole into a preset wide stance. Lower only the
	# swinging shoe, then depart from this exact phase when the lane reopens.
	if cycle >= 0.5:
		at.y *= 1.0 - contact
		at.x = lerpf(at.x, -42.0 if index==front else 114.0, contact * arc * arc)
	return Vector3(at.x,at.y,0.15*arc*(1.0-contact))
