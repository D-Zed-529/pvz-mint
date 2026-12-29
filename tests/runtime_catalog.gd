extends "res://tests/market_roundtrip.gd"
## Probe the production resolvers after autoload. This is coverage of texture
## identities, not a visual verdict. Never load a portable PNG just because
## an atlas retired it, or a street rig replaced its full-size portrait.
var rows := PackedStringArray(["kind\tkey\tsource\tregion"])
var checked := {}
var counts := {}
var missing := []

func _trace(kind: String, key: String, tex: Texture2D) -> void:
	if tex==null or tex.get_width()<1 or tex.get_height()<1:
		missing.append(kind+":"+key)
		return
	var area := "-"
	var raw := tex
	if tex is AtlasTexture:
		var crop := tex as AtlasTexture
		raw = crop.atlas
		if raw==null or not Rect2(Vector2.ZERO,raw.get_size()).encloses(crop.region):
			missing.append("crop "+key)
			return
		area = str(crop.region)
	var path := raw.resource_path.trim_prefix("res://")
	if path.is_empty(): path = "runtime:"+kind+":"+key
	var token := path+area
	if not checked.has(token):
		var pixels := tex.get_image()
		if pixels==null or not pixels.get_used_rect().has_area(): missing.append("blank "+token)
		checked[token] = true
	rows.append("\t".join([kind,key,path,area]))
	counts[kind] = int(counts.get(kind,0))+1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("temporary directory")
	dest = args[0]
	if not _isolated(): return _fail("refused live profile")
	var lib := root.get_node("Library")
	var catalog: MintCatalog = lib.catalog
	var run := MintRun.new(catalog,613)
	var materials = load("res://scripts/ui/materials.gd")
	var art = load("res://scripts/ui/battle_art.gd").new()
	var entries = load("res://scripts/ui/developer_entries.gd")
	var looks = load("res://scripts/ui/seed_looks.gd")
	for shelf: String in ["items","passives"]:
		var kind := "item" if shelf=="items" else "passive"
		for id: String in catalog.get(shelf):
			_trace(kind,id,materials.emblem(kind,id))
			_trace(kind+"-small",id,materials.compact_emblem(kind,id))
	for entry in entries.zombies(run):
		_trace("preview",entry.id,entry.art)
		if entry.has("thumbnail"): _trace("list",entry.id,entry.thumbnail)
		var z := MintZombie.new("dancer" if entry.id=="backup_dancer" else entry.id,2,run)
		if entry.id=="backup_dancer": z.id = entry.id
		if MintZombieVisuals.rigged(z):
			continue
		_trace("actor",z.id,art.sprite_asset(art.ZOMBIES+z.portrait()))
		if z.id in ["football","pole_vault","writer"]:
			z.life = z.max_life*0.4
			z.upgraded = true
			z.action_at = 333
			_trace("actor",z.portrait(),art.sprite_asset(art.ZOMBIES+z.portrait()))
	for id: String in catalog.plants:
		_trace("seed",id,looks.texture(id,run))
	for extra in ["garlic","pumpkin","spikeweed","chomper_full","potato_mine_buried"]:
		_trace("plant",extra,art._trimmed(art.PLANTS+extra))
	for variant in [["wallnut","thorn_nut"],["sunflower","twin_sunflower"],["jalapeno","calm_jalapeno"]]:
		var vr := MintRun.new(catalog,613)
		vr.passives[variant[1]] = "gold"
		var name: String = looks.portrait(variant[0],vr)
		_trace("variant",name,looks.texture(variant[0],vr))
		_trace("plant",name,art._trimmed(art.PLANTS+name))
	for lanes in [false,true]:
		for back in [false,true]:
			for front in ["","double_pea","gatling_pea"]:
				var dr := MintRun.new(catalog,613)
				for id in ["threepeater" if lanes else "","split_pea" if back else "",front]:
					if id!="": dr.passives[id]=catalog.passives[id].rarities[0]
				var world := MintBattle.new(dr)
				var pea := world.add_plant("peashooter",Vector2i(2,2))
				MintPlantActions.update(pea,world,0.0)
				_trace("pea-seed",looks.portrait(pea.id,dr),looks.texture(pea.id,dr))
				_trace("pea-field",pea.art,art._trimmed(art.PLANTS+pea.art))
	for name in ["sunshine","status_frost","status_snowflake","status_flame","miner_mound","shovel","airdrop_dust","newspaper_shard"]:
		_trace("effect",name,art._trimmed(art.EFFECTS+name))
	for kind in ["pea","star","corn"]:
		for mode in (["normal","butter","popcorn"] if kind=="corn" else ["normal","fire","ice"]):
			var shot := MintProjectile.new(Vector2.ZERO,2,10.0)
			shot.type = kind
			shot.element = mode
			shot.corn_variant = mode
			var tex: Texture2D
			if kind=="corn": tex = MintCornArt.flight(mode)
			elif kind=="star" and mode!="normal": tex = MintProjectileEffects.star_texture(mode)
			else: tex = art._trimmed(art.EFFECTS+shot.art())
			_trace("flight",kind+":"+mode,tex)
	art.free()
	if not missing.is_empty(): return _fail(str(missing))
	var path := dest.path_join("players.tsv")
	if FileAccess.file_exists(path): return _fail("fresh output required")
	var f := FileAccess.open(path,FileAccess.WRITE)
	if not f: return _fail("write test result")
	f.store_string("\n".join(rows)+"\n")
	f.close()
	print("MOTION resolved ",rows.size()-1," live and variant lookups, ",checked.size()," unique resource regions ",counts)
	print("PASS: active catalog and combat resolver probes, opaque nonempty images; excluded dormant full-body and fallback PNGs")
	quit()
