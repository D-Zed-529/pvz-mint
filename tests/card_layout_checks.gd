extends SceneTree
## Check real catalog editions with the same scene, theme and minimum sizes as the shop and reward rack.
const CARD := preload("res://scenes/components/garden_card.tscn")
const THEME := preload("res://ui/garden_theme.tres")

func _initialize() -> void:
	call_deferred("_check")

func _sample(market: bool) -> MintCard:
	var card: MintCard = CARD.instantiate()
	card.theme = THEME
	card.market_listing = market
	card.coin_line = market
	card.custom_minimum_size = MintShopTrim.STOCK_SIZE if market else Vector2(120, 191)
	card.size = card.custom_minimum_size
	root.add_child(card)
	return card

func _fits(label: Label, size: Vector2) -> bool:
	var font := label.get_theme_font("font")
	var width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	return width <= label.size.x and Rect2(Vector2.ZERO, size).encloses(label.get_rect())

func _check() -> void:
	var catalog := MintCatalog.from_baseline()
	# Library is an autoload; resolve the emblem helper after SceneTree initialization.
	var materials := load("res://scripts/ui/materials.gd") as GDScript
	var shop := _sample(true)
	var reward := _sample(false)
	var total := 0
	var frames := {}
	var args := OS.get_cmdline_user_args()
	var probe: FileAccess
	if args.has("mark-scan"):
		probe = FileAccess.open(args[0].path_join("marks.csv"),FileAccess.WRITE)
		if probe == null: return _fail("cannot record seal footprints")
		probe.store_csv_line(["id","state","solid_overlap"])
	var marked := [0,0]
	for kind: String in ["passive", "item"]:
		var records: Dictionary = catalog.passives if kind == "passive" else catalog.items
		for id: String in records:
			var entry: Dictionary = records[id]
			var icon: Texture2D = materials.emblem(kind, id)
			if icon == null: return _fail("missing emblem " + id)
			for rarity: String in entry.rarities:
				for card: MintCard in [shop, reward]:
					if card == reward and kind == "item": continue
					card.locked = false
					card.sold = false
					card.coin_line = card == shop
					card.configure(id, rarity, icon, entry.name, "999" if card == shop else MintGardenFinish.RANK[rarity])
					var key := rarity
					if card.surface.texture != MintRarityFrame.texture(rarity): return _fail("not the shared rank frame: " + id)
					if frames.has(key) and frames[key] != card.surface.texture: return _fail("duplicate frame " + key)
					frames[key] = card.surface.texture
					if card.portrait.texture != icon or not _fits(card.caption, card.size) or not _fits(card.footer, card.size):
						return _fail("clipped card %s / %s / shop=%s" % [id, rarity, card == shop])
					if card.portrait.get_rect().end.y > card.caption.position.y or card.caption.get_rect().end.y > card.footer.position.y:
						return _fail("portrait or title overlap " + id)
					if card == shop:
						if not card.coin_mark.visible or card.coin_mark.get_rect().end.x > card.footer.position.x:
							return _fail("coin overlaps price " + id)
						card.locked = true
						card.style()
						if not card.seal.visible or not Rect2(Vector2.ZERO, card.size).encloses(card.seal.get_rect()):
							return _fail("lock outside frame " + id)
						if probe:
							var area := preload("res://tests/card_mark_probe.gd").solid_overlap(card)
							if area < 0: return _fail("missing lock footprint " + id)
							if area > 0: marked[0] += 1
							probe.store_csv_line(["card:"+kind+":"+id+":"+rarity,"lock",str(area)])
						card.sold = true
						card.coin_line = false
						card.configure(id, rarity, icon, entry.name)
						if card.footer.visible or card.coin_mark.visible or not card.seal.visible or not _fits(card.stamp, card.size):
							return _fail("sold mark or price " + id)
					elif probe:
						card.selected = true
						card.style()
						var area := preload("res://tests/card_mark_probe.gd").solid_overlap(card)
						if area < 0 or not card.seal.visible: return _fail("missing selection " + id)
						if area > 0: marked[1] += 1
						probe.store_csv_line(["card:"+kind+":"+id+":"+rarity,"select",str(area)])
						card.selected = false
					total += 1
	if probe:
		probe.close()
		print("MOTION editions with solid overlap (lock, select) ",marked)
		if marked.max() != 0: return _fail("settled marks cover emblem artwork; see marks.csv")
	if frames.size() != 4: return _fail("expected four tier textures")
	var unique: Array = []
	for texture: Texture2D in frames.values():
		if texture in unique: return _fail("two rarities share the same paint")
		unique.append(texture)
	print("PASS: %d shop/reward layouts, four shared tier frames, prices, lock and sold states" % total)
	quit()

func _fail(detail: String) -> void:
	printerr("FAIL: " + detail)
	quit(1)
