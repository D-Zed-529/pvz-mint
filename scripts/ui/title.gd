extends MintCampaignView
class_name MintBackyardTitle

func _ready() -> void:
	entry_mode = "yards"
	super._ready()
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		if args[index] == "--capture-title" and index + 1 < args.size():
			_capture(args[index + 1])

func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit(result)
