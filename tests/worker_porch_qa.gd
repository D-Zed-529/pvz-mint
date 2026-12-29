extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var catalog := MintCatalog.from_baseline()
	for id: String in ["normal","conehead","buckethead"]:
		var kind := "worker_"+id
		var view_art := MintZombieVisuals.preview(kind,"zombie" if id=="normal" else id) as AtlasTexture
		if view_art == null or view_art.atlas.resource_path.get_file() != "street_portraits.png":
			return _fail("wrong developer portrait "+id)
		if view_art.region.position.x != 264.0 * MintWalkerVisual.FamilyArt.PORTRAITS.find(kind):
			return _fail("portrait matched wrong hat "+id)
		var z := MintZombie.new(kind,2,MintRun.new(catalog,12))
		if id!="normal": z.life = z.max_life * (0.64 if id=="conehead" else 0.42)
		var body := MintBreachActor.new()
		body.intruder = z
		root.add_child(body)
		var worker := body.porch_worker
		if worker==null or worker.street==null or worker.street.family==null or body.figure.visible or body.handheld!=null:
			return _fail("wrong porch route "+id)
		var hand := worker.street.family.whole
		var tool := worker.hand_item
		for stage in [0,1]:
			for frame in range(1,61):
				if stage == 0: body.walk(82.0*frame/60.0)
				else: body.enter(frame/60.0)
				if worker.street.family.whole!=hand or worker.hand_item!=tool or body.figure.visible or tool.visible or not hand.visible:
					return _fail("visible duplicate hand or swap "+id)
				if not worker.street.clean_body or worker.street.visual_crown!=MintWalkerVisual.helmet_key(z):
					return _fail("wardrobe glitch "+id)
				if not worker.street.family.carries_pick or worker.street.family.atlas_index != MintWalkerVisual.FamilyArt.outfit_index(true,worker.active_gear):
					return _fail("missed grip during porch turn "+id)
		body.free()
	print("PASS: genuine baked portraits; same bald/intact/damaged crown source; 360 same-rig door frames, no painted fallbacks or detached pick")
	quit()

func _fail(message: String) -> void:
	printerr("FAIL: "+message)
	quit(1)
