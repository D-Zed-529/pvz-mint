extends RefCounted
## The battle owns the lethal cause and retires the enemy immediately. These
## cels own only the two ordinary-zombie aftermaths, sampled on that clock.
const Paint := preload("res://scripts/ui/ordinary_exit_art.gd")
const SHADE := preload("res://assets/combat/ground_shadow.svg")
const SOOT := preload("res://ui/shaders/ordinary_soot.gdshader")
const DIRECT_SHOTS := ["pea", "corn", "watermelon", "thorn_burst"]
const CELL := Vector2i(360, 376)
const SOLE := Vector2(179, 348)
const BODY_SPAN := 320.0
const HEAD_RECT := Rect2(2520, 1128, 104, 112)
const HEAD_IN_COAT := Vector2(118, 72)
const COAL_START := 8
const COAL_CELS := 22
const COAL_STEP := 62.0
const HEAD_CONTACT_MS := 320.0
const HEAD_SETTLE_MS := 432.0
const FOLD_MS := [0.0, 47.0, 91.0, 135.0, 179.0, 225.0, 273.0, 317.0]

class HeadDrop extends Node2D:
	var head: Sprite2D
	var body: Sprite2D
	var dust_shadow: Sprite2D
	var start_point := Vector2.ZERO
	var first_angle := 0.0
	var ground := 0.0
	var elapsed := 0.0
	var grounded := false
	var body_cel := -1

	func start(actor: Node2D, rig: MintWalkerVisual, span: float, tint: Color) -> void:
		var zoom := span / BODY_SPAN
		start_point = Vector2(-58.0, -266.0) * zoom
		if rig != null and rig.street != null and rig.street.ordinary != null:
			var ordinary := rig.street.ordinary
			if ordinary.upper.visible:
				start_point = actor.to_local(ordinary.upper.to_global(ordinary.upper.get_rect().position + HEAD_IN_COAT / ordinary.upper.scale))
				first_angle = ordinary.rotation
			rig.hide()
		elif rig != null:
			rig.hide()
		ground = -51.0 * zoom
		body = Paint.sprite(Paint.tile(0), zoom, Vector2(CELL) * 0.5 - SOLE)
		dust_shadow = Sprite2D.new()
		dust_shadow.texture = SHADE
		dust_shadow.scale = Vector2(32.0, 9.0) / dust_shadow.texture.get_size() * (span / 111.0)
		head = Paint.sprite(HEAD_RECT, zoom)
		head.modulate = tint
		body.modulate = tint
		actor.add_child(self)
		add_child(dust_shadow)
		add_child(body)
		add_child(head)
		advance(0.0)

	func advance(age: float) -> void:
		elapsed = age
		var air := clampf(age / HEAD_CONTACT_MS, 0.0, 1.0)
		var settle := clampf(inverse_lerp(HEAD_CONTACT_MS, HEAD_SETTLE_MS, age), 0.0, 1.0)
		var spin := smoothstep(0.0, 1.0, air)
		var skip := sin(PI * settle) if settle < 1.0 else 0.0
		# The head settles forward while the jacket folds backward, so the
		# two silhouettes stay separate. A small secondary bounce stays low.
		head.position = Vector2(start_point.x + 5.0 * sin(PI * air) - 51.0 * spin - 11.0 * settle,
			lerpf(start_point.y, ground, air * air) - 5.5 * sin(PI * air) - 4.0 * skip)
		head.rotation = lerpf(first_angle, -0.93, spin) - 0.24 * settle
		grounded = age >= HEAD_SETTLE_MS
		dust_shadow.position = Vector2(head.position.x + 2.0, 2.5)
		dust_shadow.modulate.a = lerpf(0.26, 0.76, air) * (1.0 - smoothstep(431.0, 530.0, age))
		var pose := 0
		while pose < 7 and age >= FOLD_MS[pose + 1]: pose += 1
		if body_cel != pose:
			body_cel = pose
			body.region_rect = Paint.tile(pose)
		body.position.x = 5.0 * smoothstep(106.0, 305.0, age)
		body.modulate.a = 1.0 - smoothstep(320.0, 515.0, age)
		head.modulate.a = 1.0 - smoothstep(451.0, 530.0, age)

class Coal extends "res://scripts/ui/ash_fall.gd":
	var dust: Sprite2D
	var dust_cel := -1

	func start(actor: Node2D, span: float) -> void:
		super.start(actor, span)
		charred.shader = SOOT
		charred.set_shader_parameter("foot", actor.global_position.y)
		charred.set_shader_parameter("span", span)
		charred.set_shader_parameter("heat", 0.35)
		dust = Paint.sprite(Paint.tile(COAL_START), span / BODY_SPAN, Vector2(CELL) * 0.5 - SOLE)
		add_child(dust)
		advance(0.0)

	func advance(age: float) -> void:
		elapsed = age
		charred.set_shader_parameter("progress", smoothstep(260.0, 985.0, age))
		charred.set_shader_parameter("heat", 1.0 - smoothstep(60.0, 240.0, age))
		var cel := mini(COAL_CELS - 1, floori(age / COAL_STEP))
		if cel != dust_cel:
			dust_cel = cel
			dust.region_rect = Paint.tile(COAL_START + cel)
		dust.modulate.a = 1.0 - smoothstep(1220.0, END_MS, age)

	func _draw() -> void:
		pass
