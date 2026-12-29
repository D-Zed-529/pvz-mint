extends Node2D
class_name MintWalkerFamilyRig
## Zero-distortion hand-painted dual-keyframe sprite rig for the ordinary walker family:
## normal, conehead (intact/damaged), buckethead (intact/damaged), and 3 miner helpers with pickaxe.
## Uses smooth asymmetric crossfade + lead-in anticipation so walk <-> eat never snaps abruptly.

const WALK_NORMAL := preload("res://assets/combat/walker_normal_master.png")
const WALK_CONE := preload("res://assets/combat/walker_cone_master.png")
const WALK_CONE_WORN := preload("res://assets/combat/walker_cone_damaged_master.png")
const WALK_BUCKET := preload("res://assets/combat/walker_bucket_master.png")
const WALK_BUCKET_WORN := preload("res://assets/combat/walker_bucket_damaged_master.png")

const EAT_NORMAL := preload("res://assets/combat/walker_normal_eat_master.png")
const HAT_CONE := preload("res://assets/combat/walker_hat_cone.png")
const HAT_CONE_WORN := preload("res://assets/combat/walker_hat_cone_damaged.png")
const HAT_BUCKET := preload("res://assets/combat/walker_hat_bucket.png")
const HAT_BUCKET_WORN := preload("res://assets/combat/walker_hat_bucket_damaged.png")

const PICK_TEX := preload("res://assets/combat/miner_pickaxe_painted.png")

const GROUND := Vector2(430.0, 956.0)
const ART_HEIGHT := 710.0
const ENTER_MS := 120.0
const EXIT_MS := 120.0

var walk_sprite := Sprite2D.new()
var eat_group := Node2D.new()
var eat_sprite := Sprite2D.new()
var hat_sprite := Sprite2D.new()
var pick_sprite := Sprite2D.new()

var has_pick := false
var current_key := ""
var eat_blend := 0.0
var stride_phase := 0.0
var eat_phase := 0.0
var fall_started := false
var fall_base_rot := 0.0
var fall_base_pos := Vector2.ZERO

func _ready() -> void:
	walk_sprite.name = "WalkBody"
	walk_sprite.centered = false
	walk_sprite.position = -GROUND
	walk_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(walk_sprite)

	eat_group.name = "EatLayer"
	eat_group.visible = false
	add_child(eat_group)

	eat_sprite.name = "EatBody"
	eat_sprite.centered = false
	eat_sprite.position = -GROUND
	eat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	eat_sprite.texture = EAT_NORMAL
	eat_group.add_child(eat_sprite)

	hat_sprite.name = "EatHeadgear"
	hat_sprite.centered = false
	hat_sprite.position = -GROUND
	hat_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hat_sprite.visible = false
	eat_group.add_child(hat_sprite)

	pick_sprite.name = "MinerPickaxe"
	pick_sprite.texture = PICK_TEX
	pick_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pick_sprite.flip_h = true
	pick_sprite.offset = Vector2(PICK_TEX.get_width() * 0.26, 2.0)
	pick_sprite.scale = Vector2.ONE * 0.90
	pick_sprite.z_index = 1
	pick_sprite.visible = has_pick
	add_child(pick_sprite)

	_apply_visual()

func set_variant(crown_key: String, worker: bool) -> void:
	has_pick = worker
	pick_sprite.visible = worker
	if crown_key != current_key:
		current_key = crown_key
		_apply_visual()

func _apply_visual() -> void:
	var walk_tex: Texture2D = WALK_NORMAL
	var hat_tex: Texture2D = null
	if current_key == "conehead":
		walk_tex = WALK_CONE
		hat_tex = HAT_CONE
	elif current_key.begins_with("conehead"):
		walk_tex = WALK_CONE_WORN
		hat_tex = HAT_CONE_WORN
	elif current_key == "buckethead":
		walk_tex = WALK_BUCKET
		hat_tex = HAT_BUCKET
	elif current_key.begins_with("buckethead"):
		walk_tex = WALK_BUCKET_WORN
		hat_tex = HAT_BUCKET_WORN
	walk_sprite.texture = walk_tex
	hat_sprite.texture = hat_tex
	hat_sprite.visible = hat_tex != null

func seed_phase(phase: float) -> void:
	stride_phase = fposmod(phase, 1.0)
	eat_phase = fposmod(phase * 1.37, 1.0)

func draw_pose(travel: float, biting: bool, hit: float, suspended: float, sway: float, dt: float) -> void:
	var base_scale := 1000.0 / ART_HEIGHT
	var step_dt := clampf(dt, 0.0, 50.0)
	if suspended > 0.01:
		eat_blend = move_toward(eat_blend, 0.0, step_dt / EXIT_MS)
		walk_sprite.visible = true
		walk_sprite.modulate.a = 1.0
		eat_group.visible = false
		position = Vector2.ZERO
		scale = Vector2.ONE * base_scale
		rotation = sway * 0.002 * suspended
		if has_pick:
			pick_sprite.position = Vector2(-58.0, -242.0)
			pick_sprite.rotation = 0.45
		return

	# Smooth asymmetric transition into and out of the eating keyframe (no 0ms snap!)
	var rate := (1.0 / ENTER_MS) if biting else (1.0 / EXIT_MS)
	eat_blend = move_toward(eat_blend, 1.0 if biting else 0.0, step_dt * rate)
	var b := smoothstep(0.0, 1.0, eat_blend)

	# Keep torso solid during the crossfade so grass never ghosts through the middle.
	var walk_alpha := 1.0 - smoothstep(0.0, 0.65, b)
	var eat_alpha := smoothstep(0.0, 0.65, b)
	walk_sprite.visible = walk_alpha > 0.01
	walk_sprite.modulate.a = walk_alpha
	eat_group.visible = eat_alpha > 0.01
	eat_group.modulate.a = eat_alpha

	# Advance walk motion gently while moving or exiting eat
	stride_phase = fposmod(stride_phase + travel / 245.0, 1.0)
	var step := absf(sin(TAU * stride_phase))
	var tilt := sin(TAU * stride_phase)

	# Advance soft chewing/nodding cycle only while eating or transitioning in
	eat_phase = fposmod(eat_phase + step_dt * 0.0018, 1.0)
	var chomp := sin(TAU * eat_phase)
	var lunge := 0.5 + 0.5 * chomp

	# Blend position, tilt, and subtle squash-stretch seamlessly across walk <-> eat
	var walk_pos := Vector2(0.0, -step * 14.0)
	var walk_rot := tilt * 0.032
	var walk_scl := Vector2(1.0 + step * 0.015, 1.0 - step * 0.018)

	# Brief gentle wind-up dip near the start of entering eat (b ~ 0.3), then relaxed chew rhythm
	var windup := sin(b * PI) * 8.0
	var eat_pos := Vector2(-lunge * 8.0 + windup * 0.4, -absf(chomp) * 4.0 + windup * 0.5)
	var eat_rot := -0.022 * lunge + 0.012 * windup * 0.1
	var eat_scl := Vector2(1.0 + lunge * 0.014, 1.0 - lunge * 0.015)

	position = walk_pos.lerp(eat_pos, b)
	rotation = lerpf(walk_rot, eat_rot, b) + 0.042 * hit
	scale = walk_scl.lerp(eat_scl, b) * base_scale

	if has_pick:
		var p_walk := Vector2(-58.0, -242.0) + Vector2(tilt * 6.0, 0.0)
		var r_walk := 0.24 - tilt * 0.08
		var p_eat := Vector2(-148.0, -340.0) + Vector2(-lunge * 7.0, -lunge * 5.0)
		var r_eat := 0.40 + lunge * 0.16
		pick_sprite.position = p_walk.lerp(p_eat, b)
		pick_sprite.rotation = lerpf(r_walk, r_eat, b)

func begin_fall() -> void:
	if fall_started: return
	fall_started = true
	fall_base_rot = rotation
	fall_base_pos = position

func fall(age: float) -> void:
	if not fall_started: begin_fall()
	var t := smoothstep(10.0, 320.0, age)
	var bounce := sin(PI * smoothstep(280.0, 410.0, age))
	rotation = lerpf(fall_base_rot, 1.48, t) - 0.06 * bounce
	position = fall_base_pos + Vector2(95.0 * t, -18.0 * bounce)
	if has_pick:
		pick_sprite.rotation = 0.35 + 0.85 * t
