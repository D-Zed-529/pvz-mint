extends RefCounted
## Street actors use Writer-referenced paint. Both expressions share a head;
## the continuous trouser cels keep their own registered hip and ankle joints.
static var RAW_BODY: Texture2D:
	get:
		if RAW_BODY == null: RAW_BODY = load("res://assets/combat/street_parts_clean.png")
		return RAW_BODY
static var INK: Texture2D:
	get:
		if INK == null: INK = load("res://assets/combat/street_writer_heads.png")
		return INK
static var DENIM: Texture2D:
	get:
		if DENIM == null: DENIM = load("res://assets/combat/street_writer_denim.png")
		return DENIM
const PORTRAITS := "res://assets/combat/street_portraits_clean.png"
const BODIES := ["zombie","conehead","buckethead","conehead_damaged","buckethead_damaged"]
const HEADS := {"conehead":1,"conehead_damaged":2,"buckethead":3,"buckethead_damaged":4}
const CELL := Vector2(400,488)
const HINGE := Vector2(269,426)
const TROUSER_CELL := Vector2(252,370)
const HIP := Vector2(176,77)
const TEXEL_RATIO := 0.60625
const PORTRAIT_CELL := Vector2(260,334)
static var thumbnails := {}

static func body() -> Texture2D:
	return RAW_BODY

static func paint(face: Sprite2D, crown: String, closed: bool) -> void:
	var at := CELL * Vector2(HEADS.get(crown.replace("_heavy","_damaged"),0),0 if closed else 1)
	face.texture = INK
	# A bare scalp needs no headroom for a cone. Avoid measuring that
	# transparent space as part of the body in the bestiary and the top lane.
	face.region_rect = Rect2(at,CELL) if not crown.is_empty() else Rect2(at+Vector2(32,132),Vector2(338,352))
	face.offset = face.region_rect.get_center() - (at+HINGE)
	face.scale = Vector2.ONE

static func face_sheet(_key: String) -> Texture2D:
	return INK

static func drape(leg: Sprite2D, base: Vector2, axis: Vector2, bow: float) -> Transform2D:
	# Bin the flex perpendicular to the leg rather than the time or stride.
	# Correct only along the leg axis: every hem stays registered on its
	# own ankle through the walk, the crouch and the fall. Subpixel motion
	# comes from the real gait, never from duplicating gameplay poses.
	var index := clampi(roundi(bow*0.25),0,47)
	var crop := Rect2(TROUSER_CELL * Vector2(index%8,index/8),TROUSER_CELL)
	if leg.region_rect != crop:
		leg.region_rect = crop
		leg.offset = TROUSER_CELL*0.5 - HIP
	var span := 2.0*sqrt(40000.0 - 16.0*index*index)
	var fit := Vector2(1.0,maxf(axis.length(),1.0)/span) / TEXEL_RATIO
	var cloth := Transform2D(axis.angle()-PI/2.0,fit,0.0,base)
	leg.transform = cloth
	return cloth

static func portrait(id: String) -> Texture2D:
	var key := "zombie" if id == "normal" else id
	var index := BODIES.find(key)
	if index == -1: return null
	if not thumbnails.has(key):
		if not ResourceLoader.exists(PORTRAITS): return null
		var tile := AtlasTexture.new()
		tile.atlas = load(PORTRAITS)
		tile.region = Rect2(Vector2(PORTRAIT_CELL.x * index,0), PORTRAIT_CELL)
		tile.filter_clip = true
		thumbnails[key] = tile
	return thumbnails[key]
