extends "res://tests/market_roundtrip.gd"
## Source checkout only. Read the existing art gate; never write it or substitute
## a successful probe for visual review. Unknown entries stay in the queue.
const INDEX := "res://docs/art-review/inventory.csv"
const PREFIX := "res://captures/art-review/"
var lib
var materials
var strikes
var cards := []
var preview := {}
var thumbnails := {}
var missing := []
var unclassified := []
var keys := {}
var regions := {}

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): return _fail("missing isolated directory")
	dest = args[0]
	if not _isolated(): return _fail("refused live profile")
	var source := FileAccess.open(INDEX,FileAccess.READ)
	if source==null: return _fail("inventory not found")
	var header := source.get_csv_line()
	var gate := header.find("验收")
	var evidence := header.find("当前证据")
	if gate<0 or evidence<0: return _fail("inventory schema")
	var path := dest.path_join("routes.tsv")
	if FileAccess.file_exists(path): return _fail("use a fresh output directory")
	var result := FileAccess.open(path,FileAccess.WRITE)
	if result==null: return _fail("temporary output")
	result.store_csv_line(["id","group","entry","primary","other","frame","listed_png","old_evidence"],"\t")
	lib = root.get_node("Library")
	materials = load("res://scripts/ui/materials.gd")
	strikes = load("res://scripts/ui/plant_strikes.gd")
	var run := MintRun.new(lib.catalog,610)
	var entries = load("res://scripts/ui/developer_entries.gd")
	for row in entries.zombies(run):
		preview[row.id] = row.art
		if row.has("thumbnail"): thumbnails[row.id] = row.thumbnail
	for shelf in [false,true]:
		var card = load("res://scenes/components/garden_card.tscn").instantiate()
		card.reward_listing = not shelf
		card.market_listing = shelf
		card.custom_minimum_size = Vector2(121,132) if shelf else Vector2(120,191)
		root.add_child(card)
		cards.append(card)
	var pending := 0
	var visited := {}
	var scanned := 0
	while source.get_position()<source.get_length():
		var row := source.get_csv_line()
		if row.size()==1 and row[0].is_empty(): continue
		if row.size()!=header.size() or visited.has(row[0]): return _fail("malformed/duplicate row: "+row[0])
		visited[row[0]] = true
		var ref := row[evidence]
		if ref.is_empty() or not ref.is_relative_path() or ".." in ref or not FileAccess.file_exists(PREFIX+ref): missing.append(row[0])
		if row[gate]=="达标待全局复查": continue
		pending += 1
		var route := _route(row[0])
		if route.size()!=6: return _fail(row[0])
		if not route[5].is_empty() and not ResourceLoader.exists("res://"+route[5]): missing.append(route[5])
		result.store_csv_line([row[0],route[0],route[1],route[2],route[3],route[4],route[5],ref],"\t")
		if route[2]!="": scanned += 1
	source.close()
	result.close()
	print("MOTION inventory ",visited.size()," rows; release review pending ",pending,"; routed textures ",scanned,"; unique textures/regions ",regions.size(),"; groups ",keys.size(),"; developer entries ",preview.size())
	print("MOTION no route yet ",unclassified,"; missing files/bad crops ",missing)
	if not missing.is_empty() or not unclassified.is_empty(): return _fail("unresolved source references, see temporary routes.tsv")
	print("PASS: read-only evidence and reference probe, not visual approval or a release pass")
	quit()

func _texture(tex: Texture2D) -> String:
	if tex==null or tex.get_width()<1 or tex.get_height()<1:
		missing.append("null texture")
		return ""
	var suffix := ""
	while tex is AtlasTexture:
		var tile := tex as AtlasTexture
		var box := tile.region
		if tile.atlas==null or not Rect2(Vector2.ZERO,tile.atlas.get_size()).encloses(box):
			missing.append("atlas "+str(box))
			return ""
		suffix = "@%d,%d,%d,%d"%[box.position.x,box.position.y,box.size.x,box.size.y]+suffix
		tex = tile.atlas
	var name := tex.resource_path.trim_prefix("res://")+suffix
	if tex.resource_path.is_empty():
		missing.append("unmapped dynamic texture")
		return ""
	regions[name] = true
	return name

func _record(group: String, method: String, first: String, other := "", finish := "", raw := "") -> Array:
	keys[group] = true
	return [group,method,first,other,finish,raw]

func _badge(kind: String, id: String, rarity := "", raw := "") -> Array:
	var art: Texture2D = materials.emblem(kind,id)
	var compact: Texture2D = materials.compact_emblem(kind,id)
	var finish := PackedStringArray()
	if not rarity.is_empty():
		var data: Dictionary = lib.catalog.passives[id]
		if rarity not in data.rarities: missing.append(id+":"+rarity)
		for card in cards:
			card.configure(id,rarity,art,data.name)
			if card.portrait.texture!=art: missing.append(id+":portrait")
			var style: String = card.visual
			finish.append(style+":"+_texture(card.surface.texture))
	return _record(kind+":"+id,"garden:normal+compact",_texture(art),_texture(compact),"|".join(finish),raw)

func _route(key: String) -> Array:
	var fields := key.split(":")
	var id := fields[-1]
	match fields[0]:
		"card":
			if fields[1]=="passive": return _badge("passive",fields[2],id)
		"passive","item": return _badge(fields[0],id)
		"plant-src":
			return _record("plant:"+id,"Library.plant_art",_texture(lib.plant_art(id)),"","","assets/portraits_v2/plants/"+id+".png")
		"zombie-src":
			var pose: Texture2D
			match id:
				"winged": pose = MintWingedArt.beats()[0].texture
				"writer_writing": pose = MintBossStoryArt.writer_mark(true).texture
				"pole_vault_no_pole": pose = MintVaulterArt.stride(true,0.0).texture
				"imp": pose = MintZombieVisuals.imp_walk()[0].texture
				"exploder": pose = MintZombieVisuals.exploder_walk()[0].texture
				"gargantuar": pose = MintZombieVisuals.giant_step(0)
			if pose!=null:
				var group := id.trim_suffix("_no_pole").trim_suffix("_writing")
				return _record("body:"+group,"battle sample + Library fallback",_texture(pose),_texture(lib.zombie_art(id)),"","assets/portraits_v2/zombies/"+id+".png")
		"effect-src":
			var raw := "assets/effects/"+id+".png"
			if id.begins_with("item_"): return _badge("item",id.trim_prefix("item_"),"",raw)
			match id:
				"jalapeno_ice","jalapeno_fire":
					return _record("fx:pepper","lane_payloads",_texture(MintLanePayloads.ATLAS),_texture(MintLanePayloads.VARIANTS),"",raw)
				"lawn_mower":
					var board = load("res://scripts/ui/battle_art.gd")
					return _record("fx:mower","mower_views",_texture(board.MOWER_ATLAS),_texture(board.MOWER_CLIPPINGS),"",raw)
				"newspaper_shard": return _record("body:newspaper","effect + debris",_texture(lib.effect_art(id)),_texture(MintNewspaperDebris.STOCK),"",raw)
				"squash_impact":
					return _record("fx:squash","plant_strikes",_texture(strikes.SQUASH_TURF),_texture(lib.plant_art("squash")),"",raw)
	match key:
		"ui:dev-zombies": return _record("ui:dev-zombies","developer_entries list + detail",_texture(thumbnails.get("winged",preview.winged)),_texture(preview.winged))
		"ui:shop","ui:shop-long": return _record("ui:shop","shop_view: interaction review","")
		"motion:breach": return _record("ui:breach","breach_actor: sequence review","")
		"motion:thorn-wear": return _record("plant:thorn","guard wear 1",_texture(MintPlantCombatArt.guard_pose(1,1)))
		"motion:pumpkin-wear": return _record("plant:pumpkin","shell wear 1",_texture(MintPlantCombatArt.pumpkin_pose(1)))
		"motion:plant:corn_thrower": return _record("plant:corn","plant + flight",_texture(lib.plant_art(id)),_texture(MintCornArt.flight("butter")))
		"zombie:normal": return _record("body:normal","street parts + dev",_texture(MintWalkerVisual.StreetRig.PARTS),_texture(preview.normal))
		"zombie-state:newspaper_angry": return _record("body:newspaper","rage walk + passing",_texture(MintFittedWalkerArt.frames(id)[0].texture),_texture(MintFittedWalkerArt.frames(id)[1].texture))
		"motion:pole-vault","motion:zombie:pole_vault": return _record("body:pole_vault","jump + spent stride",_texture(MintVaulterArt.vault(0.15).texture),_texture(MintVaulterArt.stride(true,0.0).texture))
		"motion:zombie:worker_normal","motion:zombie:worker_conehead","motion:zombie:worker_buckethead": return _record("body:worker","dev + lowered tool",_texture(preview[id]),_texture(MintWalkerVisual.StreetRig.PARTS))
		"effect-motion:star-ice": return _record("fx:ice","flight + break",_texture(MintProjectileEffects.star_texture("ice")),_texture(MintProjectileEffects.ICE_CRACK))
		"effect-motion:corn-butter-contact": return _record("plant:corn","flight + helmet",_texture(MintCornArt.flight("butter")),_texture(MintCornArt.tile("butter")))
		"effect-motion:mine": return _record("fx:mine","ground shards",_texture(strikes.MINE_TURF))
	unclassified.append(key)
	return _record("unmapped:"+key,"manual review","")
