extends SceneTree
## External test driver; never packaged. Run the matching editor headless with
## --main-pack <QA.exe> --script <absolute path to this file> -- <fresh folder>.
## input.tsv = TSV (path relative to res://, load|exists) from the source snapshot.
func _initialize() -> void:
	call_deferred("_check")

func _stop(detail: String) -> void:
	printerr("FAIL: ", detail)
	quit(1)

func _check() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1: return _stop("isolated staging root required")
	var path := args[0].replace("\\","/").simplify_path()
	var temp := OS.get_environment("TEMP").replace("\\","/").simplify_path()
	var profile := ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	if path.get_base_dir()!=temp or not path.get_file().begins_with("MintWalk-"): return _stop("temporary only")
	if profile!=path.path_join("PVZ Mint Godot") or OS.get_environment("APPDATA").replace("\\","/")!=path: return _stop("profile")
	if not FileAccess.file_exists("res://project.binary") or FileAccess.file_exists("res://project.godot"): return _stop("expected packaged project")
	if FileAccess.file_exists("res://tests/performance.gd") or ResourceLoader.exists("res://tests/performance.gd"): return _stop("excluded test leaked")
	if ProjectSettings.get_setting("application/run/main_scene")!="res://scenes/title.tscn": return _stop("wrong scene")
	if not FileAccess.file_exists("res://data/baseline.json"): return _stop("data")
	print("MOTION package only; isolated user root; no performance fixture. Game data SHA256 ", FileAccess.get_sha256("res://data/baseline.json"))
	var index := FileAccess.open(path.path_join("input.tsv"),FileAccess.READ)
	if index==null: return _stop("expected staging manifest")
	var total := 0
	var loaded := 0
	var media := 0
	while index.get_position()<index.get_length():
		var row := index.get_csv_line("\t")
		if row.size()!=2 or not row[0].begins_with("res://") or row[0].contains(".."): return _stop("unexpected row")
		var key := row[0]
		if not ResourceLoader.exists(key): return _stop("unavailable "+key)
		total += 1
		if row[1]=="load":
			var art := ResourceLoader.load(key)
			if art==null: return _stop("not loadable "+key)
			if art is Texture2D:
				media += 1
				if art.get_width()<1 or art.get_height()<1 or not art.get_image().get_used_rect().has_area(): return _stop("empty "+key)
			loaded += 1
	index.close()
	if total==0 or media==0: return _stop("empty manifest")
	print("MOTION available ",total," loaded ",loaded," including ",media," nonempty sampled textures")
	print("PASS: mounted QA package paths, source-only tests excluded; not a full playthrough")
	quit()
