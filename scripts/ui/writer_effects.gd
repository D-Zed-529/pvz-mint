extends Node2D
class_name MintWriterEffects
## The battle clock drives all three phases, so pause and pre-impact saves resume in place.

const PEN := preload("res://assets/effects/writer_pen_hand.png")
const INK_MARKS := preload("res://assets/effects/writer_ink_marks.png")
const INK_PRESS := Rect2(196, 294, 708, 219)
const INK_FLICK := Rect2(1189, 243, 829, 268)
const PEN_SIZE := Vector2(638, 530)
const NIB := Vector2(0.009, 0.992)
const GARDEN_THEME := preload("res://ui/garden_theme.tres")
var world: MintBattle
var projection: MintLawnProjection
var edits: Array[Dictionary] = []
var fragments: Array[Dictionary] = []

func sync() -> void:
	var was_visible := visible
	edits.clear()
	for zombie in world.zombies:
		if zombie.id == "writer" and zombie.action_at >= 0.0 and zombie.action_row >= 0 and zombie.life > 0.0:
			edits.append({"at": zombie.action_at, "row": zombie.action_row, "col": zombie.action_col,
				"author_x": zombie.bounds(world.lawn).get_center().x})
	if not world.writer_prelude.is_empty():
		var pending := world.writer_prelude.duplicate()
		pending.author_x = world.lawn.rect.end.x
		edits.append(pending)
	for i in range(fragments.size() - 1, -1, -1):
		if world.now - fragments[i].at >= world.t.WRITER_CRUMBLE_TIME: fragments.remove_at(i)
	visible = not edits.is_empty() or not fragments.is_empty()
	if visible or was_visible: queue_redraw()

func shatter(sprite: Texture2D, pose: Transform2D, start: float, seed_value: int) -> void:
	var texture := sprite
	var area := Rect2(Vector2.ZERO, sprite.get_size())
	if sprite is AtlasTexture:
		texture = sprite.atlas
		area = sprite.region
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var unit := area.size / 4.0
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	for y in 4:
		for x in 4:
			var top := Vector2(x, y) * unit
			var center := top + unit * 0.5
			points = PackedVector2Array()
			uv = PackedVector2Array()
			for vertex: Vector2 in [
				Vector2(rng.randf_range(0.02, 0.18), rng.randf_range(0.01, 0.13)),
				Vector2(0.99, rng.randf_range(0.0, 0.08)),
				Vector2(rng.randf_range(0.87, 0.99), rng.randf_range(0.81, 0.99)),
				Vector2(rng.randf_range(0.0, 0.16), 0.98)
			]:
				var sample := top + unit * vertex
				points.append(pose.basis_xform(sample - center))
				uv.append((area.position + sample) / texture.get_size())
			fragments.append({"at": start, "texture": texture, "shape": points, "uv": uv,
				"center": pose * (center - area.size * 0.5), "drift": (x - 1.5) * 25 + rng.randf_range(-12, 12),
				"lift": rng.randf_range(20, 46) - y * 3, "turn": rng.randf_range(0.8, 2.45) * (-1 if x % 2 == 0 else 1)})

func _draw() -> void:
	if world == null: return
	var prep: float = world.t.WRITER_WRITE_TIME
	var draw_time: float = world.t.WRITER_INK_TIME
	var crumble: float = world.t.WRITER_CRUMBLE_TIME
	var matte := 0.0
	for writer in edits:
		var elapsed := world.now - float(writer.at)
		var fade := 1.0 - clampf((elapsed - prep - draw_time) / crumble, 0, 1)
		matte = maxf(matte, (0.17 if elapsed < prep else 0.27) * fade)
	if matte > 0.0:
		draw_rect(get_viewport_rect(), Color(0.12, 0.06, 0.047, matte))
	for piece in fragments:
		var p := clampf((world.now - float(piece.at)) / crumble, 0, 1)
		var center: Vector2 = piece.center + Vector2(piece.drift * p, -piece.lift * p + 64.0 * p * p)
		draw_set_transform(center, piece.turn * p, Vector2.ONE * (1.0 - 0.36 * p))
		draw_polygon(piece.shape, PackedColorArray([Color(1, 1, 1, 1 - pow(p, 1.25))]), piece.uv, piece.texture)
	draw_set_transform(Vector2.ZERO)
	for writer in edits:
		var age := world.now - float(writer.at)
		var box := _target_box(int(writer.row), int(writer.col))
		if age < prep + draw_time:
			draw_rect(box, Color(0.45, 0.15, 0.05, 0.13 if age < prep else 0.06))
		_draw_edit(writer, prep, draw_time, crumble)
	# Readable over the painted hand until the stroke commits, including at board edges.
	for writer in edits:
		var age := world.now - float(writer.at)
		if age < prep + draw_time:
			_target_marks(_target_box(int(writer.row), int(writer.col)), int(writer.col) < 0, age, prep, draw_time)

func _target_box(row: int, col: int) -> Rect2:
	var tile := world.lawn.cell_rect(Vector2i(maxi(0, col), row))
	if col < 0: tile.size.x = world.lawn.rect.size.x
	return projection.area(tile).grow(-6.0)

func _draw_edit(edit: Dictionary, prep: float, draw_time: float, duration: float) -> void:
	var field := world.lawn.rect
	var row := int(edit.row)
	var col := int(edit.col)
	var tile := world.lawn.cell_rect(Vector2i(maxi(0, col), row))
	var mid := tile.get_center() - Vector2(0, 2)
	var elapsed := world.now - float(edit.at)
	if elapsed < prep: return
	var p := clampf((elapsed - prep) / draw_time, 0, 1)
	var crumble := clampf((elapsed - prep - draw_time) / duration, 0, 1)
	var opacity := 0.98 * (1.0 - crumble)
	var tip: Vector2
	var whole_row := col < 0
	var regrip := 0.0
	if whole_row:
		var start := projection.point(Vector2(field.position.x + 12, mid.y + 3))
		var end := projection.point(Vector2(field.end.x - 10, mid.y - 2))
		var travel := smoothstep(0.0, 1.0, p)
		tip = _ink(start, end, travel, 23, opacity, true)
		_row_imprints(start, end, p, opacity)
	else:
		var from_a := projection.point(mid + Vector2(-33, -30))
		var end_a := projection.point(mid + Vector2(32, 28))
		var from_b := projection.point(mid + Vector2(31, -34))
		var end_b := projection.point(mid + Vector2(-32, 31))
		var first := smoothstep(0.0, 1.0, minf(1.0, p / 0.44))
		tip = _ink(from_a, end_a, first, 16, opacity)
		_single_imprint(from_a, end_a, first, opacity)
		if p >= 0.57:
			var second := smoothstep(0.0, 1.0, (p - 0.57) / 0.43)
			tip = _ink(from_b, end_b, second, 15, opacity)
			_single_imprint(from_b, end_b, second, opacity)
		elif p > 0.44:
			var lift := (p - 0.44) / 0.13
			regrip = sin(lift * PI)
			tip = end_a.lerp(from_b, smoothstep(0.0, 1.0, lift)) + Vector2(7, -18) * regrip
	var screen_mid := projection.point(mid)
	# Aim the sleeve away from the author; pivot on the nib, not the wrist.
	var mirrored := not whole_row and mid.x <= float(edit.author_x)
	var inverted := row <= 2 if whole_row else screen_mid.y < 255
	var hand_alpha := minf(1, 0.32 + 10 * p) * maxf(0, 1 - crumble * 3.7)
	var angle := 0.0
	var depth := 1.0
	if whole_row:
		var rise := smoothstep(0.0, 0.43, crumble)
		var wrist := lerpf(0.10, -0.54, smoothstep(0.42, 1.0, p))
		angle = (wrist - 0.31 * rise) * (-1.0 if inverted else 1.0)
		hand_alpha = smoothstep(0.0, 0.075, p) * (1.0 - smoothstep(0.0, 0.45, crumble))
		tip += Vector2(23.0, 94.0 if inverted else -94.0) * rise
	else:
		var exit_motion := smoothstep(0.0, 0.53, crumble)
		var side := -1.0 if mirrored else 1.0
		var up := 1.0 if inverted else -1.0
		var stance := lerpf(-0.22, -0.35, smoothstep(0.48, 0.67, p)) - 0.11 * regrip
		var clearance := absf(screen_mid.x - projection.point(Vector2(float(edit.author_x), mid.y)).x)
		stance += (0.58 + 0.16 * regrip) * (1.0 - smoothstep(100.0, 200.0, clearance))
		angle = (stance - 0.26 * exit_motion) * side * -up
		hand_alpha = smoothstep(0.0, 0.082, p) * (1.0 - smoothstep(0.07, 0.56, crumble))
		tip += Vector2(side * 34.0, up * 130.0) * exit_motion
		depth = lerpf(1.0, 0.91, exit_motion)
	if hand_alpha > 0.0:
		# Keep the nib on the stroke. The sleeve is a translucent projection:
		# enemies, pickups and plants behind it keep moving during the edit.
		depth *= 0.70 if whole_row else 0.59
		draw_set_transform(tip, angle, Vector2(-1 if mirrored else 1, -1 if inverted else 1) * depth)
		var nib := PEN_SIZE * NIB
		var edges := [0.0, 0.14, 0.35, 0.65, 1.0]
		var ink := [1.0, 1.0, 0.64, 0.34, 0.0]
		for i in edges.size() - 1:
			var left: float = edges[i]
			var right: float = edges[i + 1]
			var a := Color(1, 1, 1, ink[i] * hand_alpha)
			var b := Color(1, 1, 1, ink[i + 1] * hand_alpha)
			var uv := PackedVector2Array([Vector2(left, 0), Vector2(right, 0), Vector2(right, 1), Vector2(left, 1)])
			var quad := Transform2D(0.0, PEN_SIZE, 0.0, -nib) * uv
			draw_polygon(quad, PackedColorArray([a, b, b, a]), uv, PEN)
		draw_set_transform(Vector2.ZERO)

func _target_marks(box: Rect2, whole_row: bool, elapsed: float, prep: float, draw_time: float) -> void:
	var progress := clampf((elapsed - prep) / draw_time, 0.0, 1.0)
	var opacity := (0.9 + 0.10 * sin(elapsed / 135.0)) * (1.0 - 0.26 * progress)
	var tone := Color(1.0, 0.79, 0.40, opacity)
	var ink := Color(0.18, 0.09, 0.04, opacity)
	for side: float in [box.position.x, box.end.x]:
		for edge: float in [box.position.y, box.end.y]:
			var at := Vector2(side, edge)
			var bend := Vector2(15 if side == box.position.x else -15, 13 if edge == box.position.y else -13)
			var corner := PackedVector2Array([at + Vector2(bend.x, 0), at, at + Vector2(0, bend.y)])
			draw_polyline(corner, ink, 5.0, true)
			draw_polyline(corner, tone, 2.5, true)
	if whole_row:
		for y: float in [box.position.y, box.end.y]:
			var top := is_equal_approx(y, box.position.y)
			var inset := 0.0 if top else 3.0
			draw_line(Vector2(box.position.x + 15.0, y + inset), Vector2(box.end.x - 15.0, y + inset),
				Color(tone, (0.32 if top else 0.37) * opacity), 1.35, true)
	var label := "整行" if whole_row else "单株"
	var tag := Rect2(Vector2(box.position.x + 9.0, box.end.y - 24.0), Vector2(47.0, 21.0))
	draw_texture_rect(MintBattleMaterials.art("readout"), tag, false, Color(0.9, 0.82, 0.68, opacity))
	draw_string(GARDEN_THEME.default_font, tag.position + Vector2(10.0, 15.0), label,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(1.0, 0.91, 0.66, opacity))

func _row_imprints(start: Vector2, end: Vector2, phase: float, opacity: float) -> void:
	# Keep both painted stains in the target lane, including the ends of the board.
	var press := smoothstep(0.018, 0.14, phase)
	var head := Vector2(34.0 + 12.0 * press, 15.0)
	if press > 0.0:
		draw_texture_rect_region(INK_MARKS, Rect2(start + Vector2(-8.0, -6.0), head),
			INK_PRESS, Color(1, 1, 1, 0.81 * press * opacity), false, true)
	var release := smoothstep(0.80, 0.99, phase)
	if release > 0.0:
		var span := Vector2(64.0, 21.0)
		draw_texture_rect_region(INK_MARKS, Rect2(end + Vector2(-61.0, -14.0), span),
			INK_FLICK, Color(1, 1, 1, 0.79 * release * opacity), false, true)

func _single_imprint(start: Vector2, end: Vector2, phase: float, opacity: float) -> void:
	var press := smoothstep(0.06, 0.25, phase)
	var direction := start.angle_to_point(end)
	if press > 0.0:
		draw_set_transform(start, direction)
		draw_texture_rect_region(INK_MARKS, Rect2(-3, -4, 20, 9), INK_PRESS, Color(1, 1, 1, 0.64 * press * opacity), false, true)
	var release := smoothstep(0.77, 0.98, phase)
	if release > 0.0:
		draw_set_transform(end, direction)
		draw_texture_rect_region(INK_MARKS, Rect2(-25, -5, 28, 10), INK_FLICK, Color(1, 1, 1, 0.66 * release * opacity), false, true)
	draw_set_transform(Vector2.ZERO)

func _ink(start: Vector2, end: Vector2, progress: float, width: float, opacity: float, whole_row := false) -> Vector2:
	if progress <= 0: return start
	var span := end - start
	var normal := span.orthogonal().normalized()
	var steps := maxi(2, floori(span.length() * progress / 9))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var wet := PackedVector2Array()
	var middle := PackedVector2Array()
	var tip := start
	for i in steps + 1:
		var t := progress * i / steps
		var tremor := sin(t * PI) * minf(5, span.length() * 0.028) + sin(t * 28.5) * 1.45 + sin(t * 65) * 0.5
		if whole_row: tremor += 10.0 * sin(t * TAU) * sin(t * PI)
		tip = start + span * t + normal * tremor
		var pencil := (0.07 + 0.93 * pow(maxf(0, sin(PI * t)), 0.65)) * (1.0 + 0.18 * sin(t * 53))
		if whole_row: pencil *= lerpf(1.25, 0.78, t) * (0.88 + 0.12 * sin(t * 13.0))
		var radius := width * pencil * 0.5
		left.append(tip + normal * radius)
		right.append(tip - normal * (radius * 0.84 + 0.5))
		wet.append(tip - normal * radius * 0.6)
		middle.append(tip + normal * radius * 0.25)
	right.reverse()
	middle.reverse()
	var body := Color(0.32, 0.052, 0.10, opacity) if whole_row else Color(0.40, 0.067, 0.11, opacity)
	var gloss := Color(0.55, 0.105, 0.16, opacity) if whole_row else Color(0.80, 0.17, 0.13, opacity)
	draw_colored_polygon(left + right, body)
	draw_colored_polygon(wet + middle, gloss)
	if not whole_row:
		draw_polyline(left, Color(0.23, 0.04, 0.045, opacity), 1.6, true)
		draw_polyline(right, Color(0.99, 0.60, 0.32, 0.66 * opacity), 1.15, true)
	if whole_row:
		draw_polyline(left, body, 1.15, true)
		draw_polyline(right, body, 1.15, true)
		draw_polyline(wet, Color(0.76, 0.34, 0.36, opacity * 0.33), 0.65, true)
	for fraction in [0.24, 0.56, 0.79]:
		var index := int(fraction * steps / progress)
		if index >= 1 and index + 2 < wet.size():
			var shine := Color(0.81, 0.38, 0.40, opacity * 0.69) if whole_row else Color(0.95, 0.43, 0.29, opacity * 0.7)
			draw_line(wet[index], wet[index].lerp(wet[index + 2], 0.62), shine, 1, true)
	return tip
