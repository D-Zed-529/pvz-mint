extends SceneTree
## Fate reserves the original deck keys as cooldown slots but rolls the plant
## only when a valid player placement commits.
const Fate := preload("res://scripts/battle/elite_rules.gd")
const PRICES := {
	5:[0,0,25,25,50,50,75,75,100,100],
	15:[0,25,50,50,75,75,100,100,125,125],
	25:[50,50,75,75,100,100,125,125,150,150],
}
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func expect(ok: bool, message: String) -> void:
	if ok: return
	errors += 1
	printerr("FAIL: ",message)

func battle(level: int=5, mode: String="fate") -> MintBattle:
	var r := MintRun.new(MintCatalog.from_baseline(),94175)
	r.level = level
	# Choose watermelon and leave the normal deck's first member out.
	r.plant_loadout.remove_at(0)
	r.plant_loadout.append("watermelon")
	var b := MintBattle.new(r,mode)
	b.sun = 1000
	b.now = 2900.0
	b.next_sky = 90000.0
	b.waves.next_regular_ms = 90000.0
	return b

func _prices_and_placement() -> void:
	for level in [5,15,25]:
		var w := battle(level)
		expect(w.is_fate(),"allowed Fate level "+str(level))
		w.run.passives = {"fast_watermelon_card":"gold","orderly_garden":"gold","mini_cherry":"purple","calm_jalapeno":"gold","cheap_seed":"gold"}
		var before := w.run.rng.state
		var slot: String = w.run.plant_loadout[9]
		var result_prices := []
		for index in range(10):
			var key: String = w.run.plant_loadout[index]
			result_prices.append(w.card_cost(key))
			expect(w.card_cooldown(key)==8000.0,"base cooldown 8 seconds with plant buffs "+key)
			expect(w.can_select(key),"selection allowed without rolling")
		expect(result_prices == PRICES[level] and before==w.run.rng.state,"canonical fixed prices; selection is pure "+str(level))
		var fixed_cost := w.card_cost(slot)
		var sun_before := w.sun
		expect(not w.plant_seed(slot,Vector2i(-1,2)) and w.run.rng.state==before and w.sun==sun_before,"out of bounds not a draw")
		var trial := RandomNumberGenerator.new()
		trial.state=w.run.rng.state
		var drawn: String = w.run.plant_loadout[trial.randi_range(0,9)]
		var cell := Vector2i(2,2)
		expect(w.plant_seed(slot,cell),"commit succeeds")
		expect(w.plants[cell].id==drawn and w.sun==sun_before-fixed_cost and w.plants[cell].paid_sun==fixed_cost,"draw from deck but purchase pays slot")
		expect(w.remaining_cooldown(slot)==8000.0 and w.remaining_cooldown(w.run.plant_loadout[0])==0.0,"reveal only spends the selected slot")
		before = w.run.rng.state
		expect(not w.plant_seed(w.run.plant_loadout[0],cell) and w.run.rng.state==before,"occupied cell not a draw")
		expect(not w.plant_seed(slot,Vector2i(2,3)) and w.run.rng.state==before,"cooldown click not a draw")
		var reloaded: MintBattle = MintCheckpoint.restore(w.run.catalog,MintCheckpoint.pack(w)).battle
		expect(reloaded.is_fate() and reloaded.card_cost(slot)==fixed_cost and reloaded.remaining_cooldown(slot)==8000.0 and reloaded.run.rng.state==before and reloaded.plants[cell].id==drawn,"checkpoint keeps target, slot and next roll")
		print("FATE ",level," prices=",result_prices," draw=",drawn," slot=",slot," paid=",fixed_cost)
	expect(not battle(1).is_fate(),"cannot activate Fate outside elite floors")
	var normal := battle(5,"")
	expect(normal.card_cooldown("watermelon") != 8000.0 and normal.card_cost("watermelon")!=100,"normal battle rules unaffected")

func _pool() -> void:
	var w := battle()
	var slot: String = w.run.plant_loadout[0]
	var cell := Vector2i(2,2)
	var counts := {}
	var last := ""
	var repeated := false
	for n in range(600):
		w.now += 8001.0
		expect(w.plant_seed(slot,cell),"repeated slot roll succeeds")
		var plant: MintPlant = w.plants[cell]
		counts[plant.id] = int(counts.get(plant.id,0))+1
		repeated = repeated or last==plant.id
		last=plant.id
		w.plants.erase(cell)
	expect(counts.size()==10 and not counts.has("peashooter") and repeated,"only ten chosen plants, with replacement")
	for n: int in counts.values(): expect(n>=35 and n<=87,"coverage of uniform generator")
	print("FATE POOL 600=",counts)

func _items_and_coins() -> void:
	var w := battle(25)
	var low: String = w.run.plant_loadout[0]
	var high: String = w.run.plant_loadout[9]
	w.sun = 15
	w.run.coins = 0
	w.run.passives = {"pay_to_plant":"gold"}
	var state := w.run.rng.state
	expect(not w.plant_seed(high,Vector2i(0,0)) and w.run.rng.state==state and w.sun==15,"insufficient coin and sun do not roll")
	w.run.coins = 999
	var topup := ceili((w.card_cost(high)-w.sun)*float(w.run.passive_value("pay_to_plant")))
	expect(w.plant_seed(high,Vector2i(0,0)) and w.run.coins==999-topup and w.plants[Vector2i(0,0)].paid_sun==15,"coin top-up uses fixed rack price")
	w.run.passives["tool_juggler"]="white"
	w.cooldowns[low] = w.now+7000.0
	expect(w.run.add_item("sun_battery","white"),"battery fixture")
	expect(MintItems.activate_in_battle(w,"sun_battery|white",w.lawn.cell_rect(Vector2i(3,2)).get_center()),"normal item succeeds")
	expect(w.remaining_cooldown(high)==7000.0 and w.remaining_cooldown(low)==7000.0,"juggler reduces only longest question slot")
	var watering := battle(15)
	watering.cooldowns[low]=watering.now+8000.0
	expect(watering.run.add_item("watering_can","blue"),"watering fixture")
	expect(watering.run.add_item("copy_glove","gold"),"glove fixture")
	expect(MintItems.activate_in_battle(watering,"copy_glove|gold",Vector2.ZERO,"","watering_can|blue") and watering.run.active_items["watering_can|blue"]==2,"copy glove still copies a normal item")
	watering.now += MintItems.ACTIVE_COOLDOWN_MS
	var value: float = float(watering.run.catalog.value(watering.run.catalog.items.watering_can,"blue"))
	expect(MintItems.activate_in_battle(watering,"watering_can|blue",Vector2.ZERO,low) and watering.remaining_cooldown(low)==maxf(0.0,6000.0-1000.0*value),"watering can still applies its own active cooldown reduction")

func _snapshot(folder: String, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png(folder.path_join(name))==OK,"real frame "+name)

func _native(folder: String) -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1000,600)
	var w := battle(15)
	var field = load("res://scenes/battle.tscn").instantiate()
	field.state=w
	root.add_child(field)
	field.set_physics_process(false)
	await process_frame
	await process_frame
	var pos: Vector2 = field.projection.point(w.lawn.cell_rect(Vector2i(3,2)).get_center())
	var viewport_point: Vector2 = field.get_global_transform_with_canvas()*pos
	var pointer := InputEventMouseMotion.new()
	pointer.position=viewport_point
	Input.parse_input_event(pointer)
	for key: String in w.run.plant_loadout:
		var card = field.cards[key]
		expect(card.figure.texture.resource_path.ends_with("fate_seed_question.svg"),"all ten real cards show question art")
		expect(card.price.text==str(w.card_cost(key)) and not field.hud._seed_hint(key).contains(w.run.catalog.plants[key].name),"no selected plant identity leak in card")
	var id: String=w.run.plant_loadout[8]
	var before := w.run.rng.state
	field.cards[id].pressed.emit()
	field._process(1.0/60.0)
	expect(field.selected==id and w.run.rng.state==before,"click picks a question, does not choose a plant")
	expect(field.preview.visible and field.preview.texture.resource_path.ends_with("fate_seed_question.svg") and field.preview.size==Vector2(79,79),"question-mark mouse ghost")
	expect((field.preview.position+field.preview.size*0.5).is_equal_approx(field.get_local_mouse_position()),"question follows real pointer center")
	# Offscreen windows have no OS pointer over their lawn. Drive the same
	# native cursor layout helper with the scripted click, never move the OS pointer.
	field.set_process(false)
	field._hold_fate_mark(pos)
	expect((field.preview.position+field.preview.size*0.5).is_equal_approx(pos),"preview at the scripted placement point")
	await _snapshot(folder,"命运关-种植前十张问号.png")
	var evt := InputEventMouseButton.new()
	evt.button_index=MOUSE_BUTTON_LEFT
	evt.pressed=true
	evt.position=viewport_point
	field._unhandled_input(evt)
	field._process(1.0/60.0)
	field.art.update_views(1.0/60.0)
	expect(w.plants.has(Vector2i(3,2)) and field.selected.is_empty() and w.remaining_cooldown(id)==8000.0,"real lawn click reveals a plant and spends chosen slot")
	expect(w.sun==1000-w.card_cost(id),"real scene pays correct card price")
	await _snapshot(folder,"命运关-落地揭晓并进入冷却.png")

func _run() -> void:
	_prices_and_placement()
	_pool()
	_items_and_coins()
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty(): await _native(args[0])
	if errors==0: print("FATE PASS three prices, no failed rolls, uniform chosen pool, checkpoint, tool juggler, watering/copy and coin top-up")
	quit(errors)

