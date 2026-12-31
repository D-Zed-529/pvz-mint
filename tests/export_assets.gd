extends SceneTree
## Run from outside the project with --main-pack <PCK or embedded EXE>
## --script <absolute path to this file>. Exercise the shipped paths, not
## files in the checkout. In particular, string-based loads are not preloads.

var failures := 0
var checked := 0

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		printerr("FAIL: ", label)
		failures += 1

func _texture(image: Texture2D, label: String) -> void:
	_expect(image != null and image.get_width() > 0 and image.get_height() > 0, label)

func _run() -> void:
	if FileAccess.file_exists("res://project.godot"):
		printerr("Run with --main-pack against an exported game")
		quit(2)
		return
	# These scripts refer to autoloads, which are registered after _initialize.
	var materials: Script = load("res://scripts/ui/materials.gd")
	var seeds: Script = load("res://scripts/ui/seed_looks.gd")
	var catalog: MintCatalog = root.get_node("Library").catalog
	var run := MintRun.new(catalog, 21)
	for id: String in catalog.passives:
		_texture(materials.emblem("passive", id), id)
	for id: String in catalog.items:
		_texture(materials.compact_emblem("item", id), id)
		_texture(materials.emblem("item", id), id)
	for id: String in catalog.plants:
		_texture(seeds.texture(id, run), id)
	for arrangement in [[], ["threepeater"], ["split_pea"], ["threepeater", "split_pea"]]:
		for speed in ["", "double_pea", "gatling_pea"]:
			run.passives.clear()
			for id: String in arrangement: run.passives[id] = "gold"
			if not speed.is_empty(): run.passives[speed] = "gold"
			_texture(seeds.texture("peashooter", run), seeds.portrait("peashooter", run))
	for id: String in catalog.enemies.keys() + catalog.tuning.BOSS_TYPES + ["backup_dancer"]:
		_texture(MintZombieVisuals.preview(id, id), id)
	for scene in ["title", "campaign", "battle", "seed_table", "reward", "shop"]:
		_expect(load("res://scenes/%s.tscn" % scene) is PackedScene, scene)
	_expect(ResourceLoader.exists("res://assets/combat/street341/street_portraits.png"), "street portraits")
	_expect(not ResourceLoader.exists("res://assets/combat/street341/street_0_walk.png"), "retired walk sheet")
	_expect(not ResourceLoader.exists("res://assets/lawn_background.png"), "retired lawn")
	if failures == 0: print("PASS: ", checked, " exported asset checks")
	quit(1 if failures else 0)
