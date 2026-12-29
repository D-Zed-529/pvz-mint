extends SceneTree
## Exercise the live bars, including an occlusion and a change of teams.
const Gauge := preload("res://scripts/ui/lawn_meter.gd")
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func expect(ok: bool, detail: String) -> void:
	if not ok:
		failed = true
		printerr("FAIL ", detail)

func _run() -> void:
	var battle := MintBattle.new(MintRun.new(MintCatalog.from_baseline(), 31))
	var plant := battle.add_plant("wallnut", Vector2i(2,2))
	var z := battle.add_zombie(1,"exploder",false)
	var cap := battle.add_zombie(2,"pole_vault",false)
	var boss := battle.add_boss("writer",3,false)
	z.x = 530.0
	cap.x = 530.0
	z.life = z.max_life * 0.43
	boss.life = boss.max_life * 0.29
	plant.health = plant.max_health * 0.62
	plant.shield = 120.0
	plant.shield_max = 480.0
	var stage = load("res://scenes/battle.tscn").instantiate()
	stage.state = battle
	stage.suspended = true
	root.add_child(stage)
	await process_frame
	stage.art.update_views(0.0)
	var enemy: Dictionary = stage.art.peeks[z.get_instance_id()]
	var big: Dictionary = stage.art.peeks[boss.get_instance_id()]
	var wall: Dictionary = stage.art.peeks[plant.get_instance_id()]
	var bar: Gauge = enemy.meter
	expect(bar.visible and bar.kind == Gauge.Kind.ENEMY and is_equal_approx(bar.ratio,0.43),"enemy ratio")
	expect(absf(bar.position.x + Gauge.HALF_WIDTH)>1.0,"clear the next lane")
	var start := bar.position
	stage.art.update_views(0.0)
	expect(bar.position.is_equal_approx(start),"gauge not stable on pause")
	expect(big.boss_hp_frame.visible and big.meter.kind == Gauge.Kind.BOSS and is_equal_approx(big.meter.ratio,0.29),"boss")
	expect(wall.meter.kind == Gauge.Kind.PLANT and is_equal_approx(wall.meter.ratio,0.62),"leaf")
	expect(wall.shield_meter.kind == Gauge.Kind.SHIELD and is_equal_approx(wall.shield_meter.ratio,0.25),"shield")
	expect(not wall.meter.get_global_rect().intersects(wall.shield_meter.get_global_rect()),"overlapping shield")
	for gauge: Gauge in [bar, wall.meter, wall.shield_meter, big.meter]:
		expect(gauge.mouse_filter == Control.MOUSE_FILTER_IGNORE,"input blocked")
	cap.x += 200
	plant.shield = 0
	z.hypnotized = true
	stage.art.update_views(0.0)
	expect(is_equal_approx(bar.position.x, -Gauge.HALF_WIDTH) and bar.kind == Gauge.Kind.ALLY,"return home and change teams")
	expect(not wall.shield_meter.visible and wall.meter.visible,"shield depletion")
	z.hypnotized = false
	z.life = z.max_life
	plant.health = plant.max_health
	stage.art.update_views(0.0)
	expect(not bar.visible and not wall.meter.visible,"hide healthy actors")
	await preload("res://tests/scene_cleanup.gd").finish(self,stage)
	if not failed: print("PASS: gauge roles, ratios, crowding, pause, recovery and input")
	quit(int(failed))
