extends Control
class_name MintAchievementBadge
## Compact Slay-the-Spire-2 inspired geometric medallion (diamond / square / pentagon / hexagon)
## with directional lit metallic bevels (bronze / silver / gold), engraved inner rim,
## crisp miniature game emblem, and strictly inset shape-aware accent glyphs.

signal badge_hovered(badge: MintAchievementBadge, entry: Dictionary)
signal badge_exited(badge: MintAchievementBadge)

const TIER_METALS := {
	"bronze": [Color("#f0be88"), Color("#c9884e"), Color("#784523")],
	"silver": [Color("#f2f6fc"), Color("#bac6d8"), Color("#5d6a7d")],
	"gold":   [Color("#fff2b3"), Color("#e8bc5e"), Color("#8c5e18")],
	"locked": [Color("#6e6b78"), Color("#4f4d59"), Color("#2c2a33")],
}

var entry: Dictionary = {}
var unlocked := true
var newly_earned := false
var _hovered := false
var _icon_tex: Texture2D

func setup(spec: Dictionary, is_unlocked := true, is_new := false, side := 40.0) -> void:
	entry = spec
	unlocked = is_unlocked
	newly_earned = is_new
	custom_minimum_size = Vector2(side, side)
	size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_HELP
	_icon_tex = _resolve_icon(spec)
	if not mouse_entered.is_connected(_on_enter):
		mouse_entered.connect(_on_enter)
		mouse_exited.connect(_on_exit)
	queue_redraw()

static func _resolve_icon(spec: Dictionary) -> Texture2D:
	var kind := String(spec.get("icon_kind", ""))
	var ref := String(spec.get("icon_ref", ""))
	match kind:
		"plant":
			return Library.plant_art(ref)
		"zombie":
			var portrait := "zombie" if ref == "normal" else ("dancing" if ref == "dancer" else ref)
			return MintZombieVisuals.preview(ref, portrait)
		"passive":
			return MintMaterials.compact_emblem("passive", ref)
		"item":
			return MintMaterials.compact_emblem("item", ref)
		"effect":
			if ResourceLoader.exists(ref, "Texture2D"):
				return load(ref) as Texture2D
	return null

func _on_enter() -> void:
	_hovered = true
	queue_redraw()
	badge_hovered.emit(self, entry)

func _on_exit() -> void:
	_hovered = false
	queue_redraw()
	badge_exited.emit(self)

func _polygon(shape: String, center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match shape:
		"diamond":
			pts = PackedVector2Array([
				center + Vector2(0, -r),
				center + Vector2(r * 0.94, 0),
				center + Vector2(0, r),
				center + Vector2(-r * 0.94, 0)
			])
		"square":
			var d := r * 0.79
			var c := r * 0.16
			pts = PackedVector2Array([
				center + Vector2(-d + c, -d), center + Vector2(d - c, -d),
				center + Vector2(d, -d + c), center + Vector2(d, d - c),
				center + Vector2(d - c, d), center + Vector2(-d + c, d),
				center + Vector2(-d, d - c), center + Vector2(-d, -d + c)
			])
		"pentagon":
			for i in 5:
				var a := -PI * 0.5 + float(i) * TAU / 5.0
				pts.append(center + Vector2(cos(a), sin(a)) * r)
		_: # hexagon
			for i in 6:
				var a := -PI * 0.5 + float(i) * TAU / 6.0
				pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts

static func _slash_offset(shape: String, r: float) -> float:
	# Strictly inset per-polygon diagonal half-span so stroke + outline stay inside the inner face.
	match shape:
		"diamond":
			return r * 0.28
		"pentagon":
			return r * 0.36
		"hexagon":
			return r * 0.39
		_: # square
			return r * 0.44

static func _accent_anchor(shape: String, center: Vector2, r: float) -> Vector2:
	# Strictly inset per-polygon coordinates guaranteed inside the inner face rim.
	match shape:
		"diamond":
			return center + Vector2(0.0, -r * 0.48)
		"pentagon":
			return center + Vector2(0.0, -r * 0.46)
		"square":
			return center + Vector2(r * 0.38, -r * 0.38)
		_: # hexagon
			return center + Vector2(r * 0.33, -r * 0.34)

func _draw_bevel_frame(outer: PackedVector2Array, inner: PackedVector2Array, palette: Array) -> void:
	var light_col: Color = palette[0]
	var mid_col: Color = palette[1]
	var dark_col: Color = palette[2]
	if newly_earned and unlocked:
		light_col = light_col.lightened(0.14)
		mid_col = mid_col.lightened(0.08)
	if _hovered:
		light_col = light_col.lightened(0.16)
		mid_col = mid_col.lightened(0.14)
		dark_col = dark_col.lightened(0.12)
	var light_dir := Vector2(-0.66, -0.75).normalized()
	var count := outer.size()
	for i in count:
		var j := (i + 1) % count
		var edge := outer[j] - outer[i]
		# Clockwise polygons have outward normal (+edge.y, -edge.x) in Y-down screen space.
		var outward := Vector2(edge.y, -edge.x).normalized()
		var lit := clampf(outward.dot(light_dir) * 0.5 + 0.5, 0.0, 1.0)
		var tone := dark_col.lerp(mid_col, lit * 2.0) if lit < 0.5 else mid_col.lerp(light_col, (lit - 0.5) * 2.0)
		draw_colored_polygon(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), tone)

func _draw() -> void:
	if entry.is_empty(): return
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.47
	var s := clampf(r / 18.0, 0.72, 1.85)
	var shape := String(entry.get("shape", "hexagon"))
	var tier := String(entry.get("tier", "silver")) if unlocked else "locked"
	var palette: Array = TIER_METALS.get(tier, TIER_METALS["silver"])
	var base_tint: Color = entry.get("tint", Color("#3b4b3e"))
	if not unlocked:
		base_tint = Color("#24242b")
	elif _hovered:
		base_tint = base_tint.lightened(0.16)

	# Drop shadow
	var shadow := _polygon(shape, center + Vector2(1.0, 2.2), r)
	draw_colored_polygon(shadow, Color(0.03, 0.02, 0.07, 0.58))

	# Outer beveled metallic frame (directional top-left specular to bottom-right shadow)
	var outer := _polygon(shape, center, r)
	var inner_rim := _polygon(shape, center, r * 0.85)
	draw_colored_polygon(outer, palette[1])
	_draw_bevel_frame(outer, inner_rim, palette)

	# Recessed dark channel & tinted medallion face
	draw_colored_polygon(inner_rim, Color("#15111b") if unlocked else Color("#141319"))
	var face := _polygon(shape, center, r * 0.79)
	draw_colored_polygon(face, base_tint.darkened(0.18))
	var core := _polygon(shape, center + Vector2(0, -r * 0.03), r * 0.71)
	draw_colored_polygon(core, base_tint)

	# Upper diagonal specular glaze
	var top_glint := _polygon(shape, center + Vector2(-r * 0.04, -r * 0.14), r * 0.46)
	draw_colored_polygon(top_glint, Color(1.0, 0.97, 0.88, 0.13 if unlocked else 0.04))

	# Engraved inner metallic hairline & outer dark contour
	var inner_line := face.duplicate()
	inner_line.append(face[0])
	draw_polyline(inner_line, Color(palette[0], 0.42 if unlocked else 0.20), maxf(0.85, 0.95 * s), true)
	var closed := outer.duplicate()
	closed.append(outer[0])
	draw_polyline(closed, Color("#24170c") if unlocked else Color("#1d1b24"), maxf(1.0, 1.15 * s), true)

	# Miniature center icon (shift subtly downward when apex accent is present)
	var accent := String(entry.get("accent", ""))
	var has_apex_accent := unlocked and accent != "" and accent != "slash" and shape in ["diamond", "pentagon"]
	if _icon_tex != null:
		var icon_side := r * (1.00 if has_apex_accent else 1.12)
		var tex_sz := _icon_tex.get_size()
		var fit := minf(icon_side / maxf(1.0, tex_sz.x), icon_side / maxf(1.0, tex_sz.y))
		var draw_sz := tex_sz * fit
		var icon_center := center + (Vector2(0.0, r * 0.10) if has_apex_accent else Vector2.ZERO)
		var icon_rect := Rect2(icon_center - draw_sz * 0.5, draw_sz)
		var icon_mod := Color.WHITE if unlocked else Color(0.45, 0.45, 0.50, 0.52)
		draw_texture_rect(_icon_tex, icon_rect, false, icon_mod)

	# Thematic geometric micro-accent overlay (100% strictly inside medallion boundary)
	if accent == "slash":
		var off := _slash_offset(shape, r)
		var p0 := center + Vector2(-off, -off)
		var p1 := center + Vector2(off, off)
		var bg_w := 3.6 * s
		var fg_w := 1.9 * s
		var bg_col := Color(0.11, 0.03, 0.03, 0.80)
		var col := Color("#f26152", 0.94) if unlocked else Color("#6e4c4a", 0.55)
		draw_line(p0, p1, bg_col, bg_w, true)
		draw_circle(p0, bg_w * 0.5, bg_col, true, -1.0, true)
		draw_circle(p1, bg_w * 0.5, bg_col, true, -1.0, true)
		draw_line(p0, p1, col, fg_w, true)
		draw_circle(p0, fg_w * 0.5, col, true, -1.0, true)
		draw_circle(p1, fg_w * 0.5, col, true, -1.0, true)
	elif unlocked and accent != "":
		var anchor := _accent_anchor(shape, center, r)
		# Tiny dark recessed bezel coin behind the micro-glyph so it pops cleanly at 38px
		draw_circle(anchor, 3.6 * s, Color(0.08, 0.06, 0.12, 0.82), true, -1.0, true)
		draw_arc(anchor, 3.6 * s, 0.0, TAU, 16, Color(palette[0], 0.55), maxf(0.7, 0.75 * s), true)
		match accent:
			"flame":
				draw_circle(anchor + Vector2(0.0, 0.4 * s), 2.3 * s, Color("#ff7e29"), true, -1.0, true)
				draw_colored_polygon(PackedVector2Array([
					anchor + Vector2(0.0, -2.8 * s),
					anchor + Vector2(2.0 * s, 0.5 * s),
					anchor + Vector2(-2.0 * s, 0.5 * s)
				]), Color("#ff9838"))
				draw_circle(anchor + Vector2(0.0, 0.2 * s), 1.15 * s, Color("#fff3b0"), true, -1.0, true)
			"ice":
				draw_colored_polygon(PackedVector2Array([
					anchor + Vector2(0.0, -2.7 * s), anchor + Vector2(2.3 * s, 0.0),
					anchor + Vector2(0.0, 2.7 * s), anchor + Vector2(-2.3 * s, 0.0)
				]), Color("#8ee6ff"))
				draw_circle(anchor, 0.9 * s, Color("#ffffff"), true, -1.0, true)
			"bolt":
				draw_polyline(PackedVector2Array([
					anchor + Vector2(1.0 * s, -2.6 * s), anchor + Vector2(-1.2 * s, 0.1 * s),
					anchor + Vector2(0.9 * s, 0.2 * s), anchor + Vector2(-1.0 * s, 2.6 * s)
				]), Color("#ffe66b"), maxf(1.4, 1.55 * s), true)
			"crown":
				draw_colored_polygon(PackedVector2Array([
					anchor + Vector2(-2.5 * s, 1.7 * s), anchor + Vector2(-2.2 * s, -1.5 * s),
					anchor + Vector2(-0.8 * s, 0.2 * s), anchor + Vector2(0.0, -2.3 * s),
					anchor + Vector2(0.8 * s, 0.2 * s), anchor + Vector2(2.2 * s, -1.5 * s),
					anchor + Vector2(2.5 * s, 1.7 * s)
				]), Color("#ffe066"))
			"spark":
				draw_colored_polygon(PackedVector2Array([
					anchor + Vector2(0.0, -2.7 * s), anchor + Vector2(0.8 * s, -0.8 * s),
					anchor + Vector2(2.7 * s, 0.0), anchor + Vector2(0.8 * s, 0.8 * s),
					anchor + Vector2(0.0, 2.7 * s), anchor + Vector2(-0.8 * s, 0.8 * s),
					anchor + Vector2(-2.7 * s, 0.0), anchor + Vector2(-0.8 * s, -0.8 * s)
				]), Color("#fff09c"))
