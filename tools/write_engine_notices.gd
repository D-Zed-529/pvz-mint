extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	if file == null:
		quit(FileAccess.get_open_error())
		return
	file.store_string("Godot Engine\n\n" + Engine.get_license_text() + "\n\n")
	var notices := Engine.get_license_info()
	for key: String in notices:
		file.store_string("%s\n%s\n\n" % [key, notices[key]])
	quit()
