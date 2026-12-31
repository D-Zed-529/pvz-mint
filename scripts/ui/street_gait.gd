extends RefCounted
## Street-body locomotion, in thousandths of painted height. Travel drives
## feet; only active battle milliseconds drive balance and breathing.
const WALK := {"stop_ms":215.0, "lift":46.0, "arms":83.0, "rate":0.0040, "depth":0.014}
const STEADY := {"stop_ms":230.0, "lift":42.0, "arms":75.0, "rate":0.0036, "depth":0.013}
const STYLES := {"buckethead":STEADY}
const HALF_STEP := 108.0

var style: Dictionary
var run := 0.0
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

# The heel leaves first. The shin folds quickly, passes under the hip,
# then extends into a soft landing. The loaded half stays exactly linear.
static func flight(t: float) -> Vector3:
	var pass_at := t * t * (3.0 - 2.0*t)
	var swing_height := sin(PI*t)
	var flex := sin(PI * (t + 0.13 * swing_height))
	return Vector3(pass_at - 0.055 * sin(TAU*t) * swing_height,
		flex * (0.62 + 0.38 * flex), flex * (0.45 + 0.85 * cos(PI*t)))

static func pace(previous: float, dt: float, per_ms: float) -> float:
	return lerpf(previous, smoothstep(0.055, 0.38, per_ms), 1.0 - exp(-dt / 94.0))

func advance(dt: float, travel: float, stance: float) -> float:
	var previous := contact
	contact = move_toward(contact, stance, dt / float(style.stop_ms))
	# Lowering a worker's pick does not slow its legs. World travel already
	# includes ice, changes of speed and the last step into contact.
	if dt > 0.0: run = pace(run, dt, travel / dt)
	stride += travel / (4.0*HALF_STEP)
	if previous==0.0 and stance>0.0:
		front = posmod(roundi(stride*2.0),2)
	phase = fposmod(phase + dt*float(style.rate),TAU)
	breath = sin(phase)*float(style.depth)
	var step := sin(TAU*stride)*(1.0-contact)
	swing = step*float(style.arms) * (0.88 + 0.37*run)
	return step

func sole(index: int, _braking: float) -> Vector3:
	var cycle := fposmod(stride+0.5*index,1.0)
	if cycle < 0.5:
		return Vector3(36.0 + lerpf(-HALF_STEP,HALF_STEP,cycle*2.0),0.0,0.0)
	var air := flight(cycle*2.0-1.0)
	var x := lerpf(HALF_STEP,-HALF_STEP,air.x)
	var arc := air.y
	var at := Vector2(36.0+x,-float(style.lift)*arc*(0.87 + 0.65*run))
	# Never slide the loaded sole into a preset wide stance. Lower only the
	# swinging shoe, then depart from this exact phase when the lane reopens.
	at.y *= 1.0 - contact
	at.x = lerpf(at.x, -42.0 if index==front else 114.0, contact * arc * arc)
	return Vector3(at.x,at.y,(0.14 + 0.08*run)*air.z*(1.0-contact))
