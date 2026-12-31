extends RefCounted
class_name MintSaveSlots

const COUNT := 3

var directory: String

func _init(path: String = "user://saves") -> void:
	directory = path

func path(slot: int) -> String:
	return directory.path_join("slot_%d.json" % slot)

func read(slot: int) -> Dictionary:
	return read_path(path(slot))

static func read_path(source: String) -> Dictionary:
	if not FileAccess.file_exists(source): return {}
	# The title now inspects all slots on entry. A damaged file is a normal
	# unreadable slot, including when the JSON stops halfway through a write.
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(source)) != OK: return {}
	var data: Variant = parser.data
	return MintCatalog.normalize_json_numbers(data) if data is Dictionary else {}

func summary(slot: int) -> Dictionary:
	var source := path(slot)
	if not FileAccess.file_exists(source): return {"status": "empty"}
	var data := read(slot)
	var scene: String = str(data.get("scene", ""))
	var valid_scene: bool = (scene == "shop" and data.get("shop") is Dictionary) or (scene == "game" and data.get("battle") is Dictionary)
	if data.get("version") != MintCheckpoint.VERSION or not data.get("run_state") is Dictionary or not valid_scene:
		return {"status": "unreadable"}
	return {"status": "ready", "level": int(data.run_state.level), "coins": int(data.run_state.coins),
		"phase": "商店" if scene == "shop" else "战斗",
		"date": Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(source)).replace("T", " ").left(16)}

func write(slot: int, data: Dictionary) -> Error:
	var absolute := ProjectSettings.globalize_path(directory)
	var created := DirAccess.make_dir_recursive_absolute(absolute)
	if created != OK: return created
	var destination := path(slot)
	var temporary := destination + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t", false, true) + "\n")
	var write_err := file.get_error()
	file.close()
	if write_err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		return write_err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(destination))

