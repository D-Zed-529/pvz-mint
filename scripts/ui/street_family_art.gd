extends RefCounted
## Authored complete cels for the street family. The 'loose' art is read only
## as release data and rendered only after the model sheds equipment.
const ROOT := "res://assets/combat/street341/"
const CROWNS := preload("res://assets/combat/street341/loose_crowns.png")
const PICK := preload("res://assets/combat/street341/loose_pick.png")
const CROWN_CELL := Vector2i(160, 192)
const CROWN_AT := Vector2(54, -66)
const HEADS := {"conehead": 0, "conehead_damaged": 1, "buckethead": 2, "buckethead_damaged": 3,
	"conehead_heavy": 4, "buckethead_heavy": 5}
const PORTRAIT_FILE := ROOT + "street_portraits.png"
const PORTRAIT_CELL := Vector2(264, 408)
const PORTRAITS := ["conehead", "conehead_damaged", "buckethead", "buckethead_damaged",
	"worker_normal", "worker_conehead", "worker_conehead_damaged", "worker_buckethead", "worker_buckethead_damaged"]
const PICK_PIVOT := Vector2(149, 17)
const PICK_TURN := PI * 18.4 / 180.0
const GRIP := Vector2(193, 255)
const RASTER_SCALE := Vector2(264.0 / 184.0, 408.0 / 288.0)
const RASTER_CELL := Vector2i(184, 288)
const RASTER_ORIGIN := Vector2(0, -52)
const PLANTED_CELS := [2, 14, 18, 30]
static var portraits := {}
static var trims := {}
static var chips := {}
static var crown_image: Image
static var sheets := {}
static var recent: Array[String] = []

static func outfit_index(worker: bool, key: String) -> int:
	if key.ends_with("_heavy"):
		return (12 if worker else 10) + int(key.begins_with("buckethead"))
	if worker: return 5 + int(HEADS[key]) if HEADS.has(key) else 4
	return int(HEADS[key]) if HEADS.has(key) else 9

static func atlas_key(outfit: int, band: String) -> String:
	return ROOT + "street_%d_%s.png" % [outfit, band]

static func atlas(outfit: int, band: String) -> Texture2D:
	var path := atlas_key(outfit, band)
	recent.erase(path)
	recent.push_back(path)
	if not sheets.has(path):
		var result: Texture2D
		var status := ResourceLoader.load_threaded_get_status(path)
		if status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			result = ResourceLoader.load_threaded_get(path)
		else: result = load(path)
		sheets[path] = result
	while recent.size() > 17:
		sheets.erase(recent.pop_front())
	return sheets[path]

static func warm(outfit: int, band: String) -> void:
	var path := atlas_key(outfit, band)
	if not sheets.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path, "Texture2D")

static func portrait(key: String) -> AtlasTexture:
	var index := PORTRAITS.find(key)
	if index < 0 or not ResourceLoader.exists(PORTRAIT_FILE): return null
	if not portraits.has(key):
		var tile := AtlasTexture.new()
		tile.atlas = load(PORTRAIT_FILE)
		tile.region = Rect2(Vector2(index * PORTRAIT_CELL.x, 0), PORTRAIT_CELL)
		tile.filter_clip = true
		portraits[key] = tile
	return portraits[key]

static func _atlas_image() -> Image:
	if crown_image == null: crown_image = CROWNS.get_image()
	return crown_image

static func helmet(key: String) -> AtlasTexture:
	if not HEADS.has(key): return null
	if not trims.has(key):
		var box := Rect2i(Vector2i(HEADS[key] * CROWN_CELL.x, 0), CROWN_CELL)
		var used := _atlas_image().get_region(box).get_used_rect()
		var texture := AtlasTexture.new()
		texture.atlas = CROWNS
		texture.region = Rect2(box.position + used.position, used.size)
		texture.filter_clip = true
		trims[key] = texture
	return trims[key]

static func center(key: String) -> Vector2:
	var texture := helmet(key)
	var origin := Vector2(HEADS[key] * CROWN_CELL.x, 0)
	return CROWN_AT + texture.region.get_center() - origin

static func same_crown(texture: Texture2D) -> bool:
	return texture is AtlasTexture and texture.atlas == CROWNS

static func chip(key: String) -> ImageTexture:
	var worn := key.trim_suffix("_damaged") + ("_heavy" if key.ends_with("_damaged") else "_damaged")
	if not HEADS.has(key) or not HEADS.has(worn): return null
	if not chips.has(key):
		var source := _atlas_image().get_region(Rect2i(Vector2i(HEADS[key] * CROWN_CELL.x, 0), CROWN_CELL))
		var rest := _atlas_image().get_region(Rect2i(Vector2i(HEADS[worn] * CROWN_CELL.x, 0), CROWN_CELL))
		var shard := Image.create_empty(CROWN_CELL.x, CROWN_CELL.y, false, Image.FORMAT_RGBA8)
		for y in CROWN_CELL.y:
			# The bucket bail swings intact; only the torn metal shell chips.
			if key.begins_with("buckethead") and y > 131: continue
			for x in CROWN_CELL.x:
				var ink := source.get_pixel(x, y)
				ink.a = clampf(ink.a - rest.get_pixel(x, y).a, 0.0, 1.0)
				if ink.a > 0.055: shard.set_pixel(x, y, ink)
		var box := shard.get_used_rect()
		if box.size.x < 3 or box.size.y < 4: return null
		shard = shard.get_region(box)
		shard.generate_mipmaps()
		chips[key] = ImageTexture.create_from_image(shard)
	return chips[key]

