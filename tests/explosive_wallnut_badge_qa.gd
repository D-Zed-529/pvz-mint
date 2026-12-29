extends SceneTree

const APPROVED := "res://assets/ui/passive_badges/explosive_wallnut.png"

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var library := root.get_node("Library")
	var materials = load("res://scripts/ui/materials.gd")
	var regular: Texture2D = materials.emblem("passive", "explosive_wallnut")
	var compact: Texture2D = materials.compact_emblem("passive", "explosive_wallnut")
	if regular == null or regular.resource_path != APPROVED or compact != regular:
		return _fail("full and compact emblem must use approved PNG")
	if regular.get_size() != Vector2(256, 256):
		return _fail("approved badge dimensions changed")
	if not FileAccess.file_exists("res://assets/ui/passive_badges/explosive_wallnut.svg"):
		return _fail("old fallback file missing")
	var run := MintRun.new(library.catalog, 51)
	var state := MintReward.new(run, false, false, [{"id":"explosive_wallnut","rarity":"gold"}])
	var view = load("res://scenes/reward.tscn").instantiate()
	view.state = state
	root.add_child(view)
	await process_frame
	if view.cards.size() != 1:
		return _fail("real reward card not created")
	var card = view.cards[0]
	if card.id != "explosive_wallnut" or card.portrait.texture.resource_path != APPROVED:
		return _fail("real reward card does not show approved badge")
	print("PASS explosive wallnut approved PNG in real reward card, shop compact emitter and standard badge")
	view.queue_free()
	await process_frame
	quit()

func _fail(label: String) -> void:
	printerr("FAIL: ", label)
	quit(1)