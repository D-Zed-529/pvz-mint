extends RefCounted
## Render tests run outside the game's normal return-to-menu path. Let the
## audio mixer release the final cue before SceneTree reports stray objects.
static func finish(tree: SceneTree, scene: Node = null) -> void:
	if is_instance_valid(scene): scene.queue_free()
	await tree.process_frame
	for player: AudioStreamPlayer in tree.root.get_node("Audio").find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	# --fixed-fps advances simulated time faster than the real audio thread.
	var deadline := Time.get_ticks_msec() + 320
	while Time.get_ticks_msec() < deadline:
		OS.delay_msec(10)
		await tree.process_frame
