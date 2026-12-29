extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _expect(condition: bool, description: String) -> void:
	if condition: return
	failures += 1
	printerr("FAIL: ", description)

func _test() -> void:
	var c := MintCatalog.from_baseline()
	var run := MintRun.new(c, 47)
	var lane := Vector2i(1, 2)
	var b := MintBattle.new(run)
	_expect(b.plant_seed("peashooter", lane) and b.sun == 0, "豌豆扣100阳光")
	_expect(b.remaining_cooldown("peashooter") == 7000.0 and not b.plant_seed("sunflower", lane), "独立冷却、单格只能一株")
	var zombie := b.add_zombie(2, "normal")
	zombie.x = 320.0
	var proof := b.add_zombie(4, "normal")
	proof.x = 290
	b.next_sky = 60000.0
	for i in 20: b.advance(0.05)
	_expect(zombie.life == 180.0 and proof.life == 200.0, "豌豆只命中同一行")
	var sun := b.spawn_sun(Vector2(450, 207), 207)
	b.advance(0.016, sun.position)
	_expect(b.sun == 0, "拾取飞行中不提前记账")
	for i in 10: b.advance(0.05)
	_expect(b.sun == 25 and b.collected_sun == 25, "阳光到达才记账")
	b = MintBattle.new(MintRun.new(c, 8))
	_expect(b.plant_seed("sunflower", lane) and b.sun == 50, "向日葵基础费用")
	b.advance(2.95)
	_expect(b.suns.is_empty(), "向日葵不提前产出")
	b.advance(0.05)
	_expect(b.suns.size() == 1, "向日葵首颗阳光3秒")
	b.run.passives = {"split_pea": "gold", "double_pea": "blue", "threepeater": "purple"}
	b.add_plant("peashooter", Vector2i(3, 2))
	b.add_zombie(2, "normal").x = 220
	b.add_zombie(2, "normal").x = 760
	b.advance(0.017)
	var rear := b.projectiles.filter(func(p: MintProjectile) -> bool: return p.heading < 0)
	_expect(rear.size() == 1 and rear[0].amount == 80 and b.projectiles.size() == 7, "金裂荚后射单颗80，双发三线只作用前射")
	b.run.add_item("mint", "blue")
	_expect(MintItems.activate_in_battle(b, "mint|blue", Vector2.ZERO), "蓝薄荷可使用")
	var later := b.add_plant("wallnut", Vector2i(5, 2))
	_expect(later.damage(300, b.now + 2999.0, b.run) == 0.0 and later.damage(300, b.now + 3000.0, b.run) == 300.0, "薄荷三秒且包括后来种下的植物")
	b.run.add_item("watering_can", "white")
	b.cooldowns.peashooter = b.now + 5000.0
	_expect(not MintItems.activate_in_battle(b, "watering_can|white", Vector2.ZERO, "peashooter"), "combat tools share the cooldown")
	b.now += MintItems.ACTIVE_COOLDOWN_MS
	b.cooldowns.peashooter = b.now + 5000.0
	_expect(MintItems.activate_in_battle(b, "watering_can|white", Vector2.ZERO, "peashooter") and b.remaining_cooldown("peashooter") == 4000, "水壶只减指定卡冷却")
	var wave_run := MintRun.new(c, 10)
	wave_run.level = 10
	wave_run.boss_order = ["miner", "winged", "writer"]
	b = MintBattle.new(wave_run)
	var miner := b.add_boss("miner", 2)
	_expect(miner.max_life == 8000 and not miner.targetable(), "矿工地下无敌及生命")
	for i in 70: b.advance(0.05)
	_expect(miner.targetable() and miner.direction() == 1, "矿工出土后反向")
	var winged := b.add_boss("winged", 1)
	_expect(not b.hit(winged, 50, "corn") and b.hit(winged, 50, "pea") and winged.life == 950, "翼人只吃豌豆/星星弹道")
	var writer := b.add_boss("writer", 1)
	var target := b.add_plant("wallnut", Vector2i(3, 1))
	writer.x = target.bounds.end.x - 20
	b.advance(0.05)
	_expect(b.writer_busy() and not writer.targetable() and writer.row_edited, "作家先触发本行删稿且无敌")
	b.advance(1.76)
	_expect(target.health == 0.0 and b.writer_busy(), "作家落笔后销毁目标，演出尚未结束")
	b.advance(0.86)
	_expect(not b.writer_busy(), "作家2.6秒后解除种植锁定")
	b = MintBattle.new(MintRun.new(c, 90))
	var defender := b.add_zombie(2, "normal")
	b.waves.finished = true
	b.advance(0.017)
	_expect(not b.done, "时间到但场上有敌人，不能过关")
	defender.life = 0
	b.advance(0.017)
	_expect(b.done and b.run.coins == 1, "清场后过关且只记一次金币")
	if failures == 0: print("PASS: 种植、同排弹道、向日葵、阳光到账、裂荚、薄荷、水壶、矿工、翼人、作家、清场")
	quit(1 if failures else 0)
