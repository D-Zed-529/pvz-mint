extends RefCounted
## Visual reactions live with the rendered actors. No checkpoint fields,
## random draws, animation timers or changes to targeting and damage.
const PRIORITY := {"hello":1,"bloom":1,"cheer":2,"threat":3,"bite":3,"kill":4,
	"blast":5,"dug":6,"lost":7,"hammer":8}
# Leave space between small social beats. Losing a neighbour may still
# interrupt a greeting or a glance. Repeated hits never restart a pose.
const SOCIAL := ["hello","bloom","cheer","bite"]
const MAJOR := ["dug","lost","hammer"]
const NEIGHBORS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const EXPLOSIONS := ["cherry_bomb","potato_mine","jalapeno","popcorn","friendly_explosion","explosive_wallnut"]
# signed head tilt, height change, expressiveness. A nut braces, a shroom
# ducks and a sunflower leans towards the empty space before recovering.
const MANNER := {
	"sunflower":Vector3(0.165,0.095,1.0), "peashooter":Vector3(0.09,0.047,0.78),
	"coffee_shroom":Vector3(-0.15,0.19,1.0), "corn_thrower":Vector3(0.082,0.064,0.83),
	"watermelon":Vector3(-0.045,0.037,0.66), "wallnut":Vector3(-0.07,0.058,1.0),
	"starfruit":Vector3(0.21,0.095,1.0), "potato_mine":Vector3(-0.04,0.12,0.82),
	"squash":Vector3(0.054,0.085,0.61), "garlic":Vector3(-0.11,0.06,0.9),
	"spikeweed":Vector3(0.025,0.11,0.83)
}
var world: MintBattle
var views: Dictionary
var next_scan := 0.0
var approaching := {}
var greetings := {}

func bind(battle: MintBattle, actors: Dictionary) -> void:
	world = battle
	views = actors
	world.plant_placed.connect(_arrived)
	world.plant_dug.connect(_respond.bind("dug"))
	world.plant_eaten.connect(_respond.bind("lost").unbind(1))
	world.hammer_contact.connect(_hammer)
	world.plant_bitten.connect(_bite)
	world.plant_revived.connect(_respond.bind("cheer"))
	world.shroom_evolved.connect(_respond.bind("cheer").unbind(1))
	world.potato_armed.connect(_respond.bind("hello"))
	world.projectile_victory.connect(_victory)
	world.zombie_defeated.connect(_witness)
	world.chomper_bite.connect(_victory)
	world.rear_chomper_bite.connect(_victory)

func _respond(p: MintPlant, mood: String) -> void:
	neighbors(p.cell,mood)

func _hammer(_enemy: MintZombie, p: MintPlant, _destroyed: bool) -> void:
	neighbors(p.cell,"hammer")

func _bite(p: MintPlant, _enemy: MintZombie) -> void:
	if p != null and p.health > 0.0: neighbors(p.cell,"bite")

func _arrived(p: MintPlant) -> void:
	if p.id in ["cherry_bomb","jalapeno"]: return
	var host := neighbors(p.cell,"hello")
	# Its view is created on the first render after placement. Only answer
	# the actual greeter, and only if the same neighbour is still present.
	if host:
		greetings[p.cell] = [p.get_instance_id(),host.cell,host.get_instance_id()]

func _victory(p: MintPlant, enemy: MintZombie) -> void:
	if enemy == null or world.plants.get(p.cell) != p or not p.is_live_plant() or enemy.hypnotized: return
	var at := enemy.bounds(world.lawn).get_center()
	if _offer(p,"kill",at,36.0):
		neighbors(p.cell,"cheer")

func _witness(enemy: MintZombie) -> void:
	if enemy.hypnotized or enemy.lethal_source == "mower": return
	var point := enemy.bounds(world.lawn).get_center()
	var spot := world.lawn.cell_at(point)
	if enemy.lethal_source in EXPLOSIONS:
		# One flinch per witness even when one explosion clears a crowd.
		neighbors(spot,"blast")
		var p: MintPlant = world.plants.get(spot)
		if p: _offer(p,"blast",point,0)
	elif enemy.lethal_source in ["squash","thorn","thorn_burst","spikeweed"]:
		neighbors(spot,"cheer")

func neighbors(cell: Vector2i, event: String) -> MintPlant:
	var origin := world.lawn.cell_rect(cell).get_center()
	var offset := 52.0
	for step: Vector2i in NEIGHBORS:
		var other: MintPlant = world.plants.get(cell+step)
		if other and other.is_live_plant() and _offer(other,event,origin,offset):
			if event in SOCIAL: return other
			offset += 95.0
	return null

func _offer(p: MintPlant, event: String, target: Vector2, delay: float) -> bool:
	var v: Dictionary = views.get(p.get_instance_id(),{})
	if v.is_empty(): return false
	var old: String = v.get("mood","")
	var elapsed := world.now-float(v.get("mood_at",-INF))
	if event in SOCIAL and elapsed < 3100.0 and not (event == "hello" and v.get("last_mood") in MAJOR): return false
	if event == v.get("last_mood") and elapsed < 2800.0: return false
	if old != "" and elapsed < (1040.0 if old in MAJOR else 780.0):
		if PRIORITY[event] <= PRIORITY[old]: return false
		# A shooter can finish a reaction without an extra nod on every kill.
		if event == "kill" and elapsed >= 0.0: return false
	# Keep the last rendered tilt and gaze while the new impulse takes
	# over, including its staggered delay. A second interruption can
	# start from the blended position without revisiting older events.
	if old != "" and v.has("pose"):
		v.departure = {"pose":v.pose,"at":world.now,"mood":v.display_mood,"feeling":v.feeling}
	v.mood = event
	v.last_mood = event
	v.mood_at = world.now + delay
	v.attention = (target-p.bounds.get_center()).normalized()
	return true

func scan() -> void:
	# Only inspect enemies once per group of frames. Plants query their own
	# cell and notice a new arrival on the near side of a two-tile boundary.
	if world.now < next_scan: return
	next_scan = world.now + 105.0
	approaching.clear()
	for enemy in world.zombies:
		if enemy.life <= 0 or enemy.hypnotized or enemy.mining in ["underground","escaped"]: continue
		var pos := enemy.bounds(world.lawn).get_center()
		var cell := world.lawn.cell_at(pos)
		cell.y = enemy.row
		for i in 3:
			var at := cell+Vector2i(enemy.direction()*i,0)
			if not approaching.has(at) or i == 0: approaching[at] = pos

func sample(p: MintPlant, view: Dictionary) -> Vector2:
	if greetings.has(p.cell):
		var reply: Array = greetings[p.cell]
		var host: MintPlant = world.plants.get(reply[1])
		if reply[0] == p.get_instance_id() and host and host.get_instance_id() == reply[2] and host.is_live_plant():
			_offer(p,"hello",host.bounds.get_center(),maxf(0.0,p.born+460.0-world.now))
		greetings.erase(p.cell)
	var near := approaching.has(p.cell)
	if near != view.get("alert",false):
		view.alert = near
		if near: _offer(p,"threat",approaching[p.cell],40.0 + 17.0*p.cell.y)
	var event: String = view.get("mood","")
	if event.is_empty(): return Vector2.ZERO
	var age := world.now-float(view.mood_at)
	var strong := event in MAJOR
	var t := age / (1040.0 if strong else 780.0)
	var pulse := smoothstep(0.0,0.26,t)*(1.0-smoothstep(0.40,1.0,t))
	var style: Vector3 = MANNER.get(p.id,Vector3(0,0,1))
	var emphasis := 1.0
	match event:
		"bloom","cheer","bite": emphasis = 0.42
		"threat","kill": emphasis = 0.65
		"dug": emphasis = 0.85
	view.feeling = pulse * style.z * emphasis
	view.display_mood = event
	if t >= 1.0:
		view.display_mood = ""
		view.mood = ""
		view.pose = Vector4.ZERO
		view.erase("departure")
		return Vector2.ZERO
	var good := event in ["bloom","hello","kill","cheer"]
	var recoil := -1.0 if event in ["hammer","blast"] else 1.0
	var side: Vector2 = view.attention
	var turn := side.x if absf(side.x)>0.4 else side.y*0.6
	var lean := turn*style.x*recoil
	if good and p.id == "starfruit": lean += 0.09*sin(t*TAU)
	var bounce := sin(PI*smoothstep(0.0,0.65,t))-0.12*sin(PI*smoothstep(0.65,1.0,t))
	var lift := bounce if good else -pulse
	if event == "threat" and p.id in ["wallnut","peashooter","corn_thrower"]: lift = bounce
	var motion := Vector2(lean*pulse,style.y*lift)*emphasis*(0.68 if strong else 0.46)
	var pose := Vector4(motion.x,motion.y,side.x*view.feeling,side.y*view.feeling)
	if view.has("departure"):
		var old: Dictionary = view.departure
		var weight := smoothstep(old.at,view.mood_at+118.0,world.now)
		pose = Vector4(old.pose).lerp(pose,weight)
		# Release a closed eyelid or a raised leaf before the new look
		# wins. The old face should not vanish during the new cue's delay.
		var fading := float(old.feeling)*(1.0-smoothstep(old.at,view.mood_at+42.0,world.now))
		if fading > view.feeling:
			view.feeling = fading
			view.display_mood = old.mood
		if weight >= 1.0: view.erase("departure")
	view.pose = pose
	return Vector2(pose.x,pose.y)
