extends RefCounted
## Presentation-only sampling for boss and selected older full-body costumes.
## Reuse the existing atlas and pivots with a small cached material set;
## never decode, redraw or upload a texture for a live actor.
const FINISH := preload("res://ui/shaders/boss_ink.gdshader")
const CEL := preload("res://ui/shaders/zombie_cel.gdshader")
const FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
const BOSSES := ["writer", "miner", "dancer", "winged", "gargantuar"]
const INK := 1
const WASH := 2
const SUPPORT_INK := 3
const PAINT := 4
const SMALL := 5
const SOURCE_STYLE := {
	"writer_walk_porch.png": WASH,
	"writer_ink_pose.png": INK,
	"writer_reaction.png": INK,
	"miner_emerge.png": INK,
	"miner_stride.png": INK,
	"miner_swing.png": INK,
	"miner_rest.png": INK,
	"disco_lead.png": INK,
	"disco_finale.png": INK,
	"disco_door.png": INK,
	"aviator_flight.png": WASH,
	"aviator_wing_transfer.png": WASH,
	"aviator_porch.png": WASH,
	"aviator_landing.png": INK,
	"giant_iron_hammer.png": INK,
	"giant_stride.png": INK,
	"giant_hammer_low.png": INK,
	"giant_hammer_strike.png": INK,
	"giant_grounded_defeat.png": INK,
	"giant_iron_door.png": INK,
	"boss_threshold.png": INK
}
# Only reviewed noisy sources; hats and layered street costumes own their own finish.
const SUPPORT_SOURCES := [
	"imp_stride_mend.png",
	"imp_transfer.png",
	"imp_contact_exit.png",
	"imp_threshold_steps.png",
	"exploder_stride_clean.png",
	"exploder_porch.png",
	"exploder_door_contact.png",
	"helper_stride.png",
	"fitted_worker_walk.png",
	"fitted_worker_worn.png",
	"worker_grounded_contact.png",
	"bucket_worker_grounded.png",
	"cone_worker_grounded.png",
	"armored_workers_passing.png",
	"reader_worker_transfer.png",
	"fitted_newspaper.png",
	"fitted_newspaper_turn.png",
	"fitted_newspaper_pivot.png",
	"fitted_newspaper_passing.png",
	"reader_rest.png",
	"football_run.png",
	"football_push.png",
	"football_bite.png",
	"football_brace.png",
	"football_tackle.png",
	"football_snap.png",
	"football_porch.png",
	"football_door_contact.png",
	"vaulter_run.png",
	"vaulter_braced.png",
	"vaulter_jump.png",
	"vaulter_vault_transitions.png",
	"vaulter_porch.png",
	"vaulter_pole_turn.png",
	"vaulter_empty_threshold.png",
	"disco_crew.png",
	"disco_crew_counterstep.png",
	"disco_crew_door_contact.png",
	"field_meal.png"
]
const REDRAWN_SUPPORT := [
	"imp_stride_mend.png", "disco_crew_counterstep.png", "helper_stride.png",
	"exploder_stride_clean.png", "disco_crew.png", "imp_transfer.png"
]
const SUPPORT_UNITS := ["newspaper", "football", "imp", "exploder", "pole_vault", "backup_dancer", "worker", "worker_grounded"]
const SMALL_SOURCES := ["mint_imp_walk.png", "mint_imp_eat.png", "mint_imp_exit.png"]
static var route_cache: Dictionary[String, int] = {}
static var surfaces: Dictionary[Vector2i, ShaderMaterial] = {}

static func style_for(tex: Texture2D) -> int:
	while tex is AtlasTexture:
		tex = tex.atlas
	if tex == null or tex.resource_path.is_empty(): return 0
	var path := tex.resource_path
	if not route_cache.has(path):
		var name := path.get_file()
		var style := int(SOURCE_STYLE.get(name, 0))
		if name in SMALL_SOURCES: style = SMALL
		elif name in REDRAWN_SUPPORT or name.begins_with("mint_football_"): style = PAINT
		elif name in SUPPORT_SOURCES: style = SUPPORT_INK
		route_cache[path] = style
	return route_cache[path]

static func ink(canvas: CanvasItem, tex: Texture2D, flash: float = 0.0, actor := false) -> bool:
	var style := style_for(tex)
	if style == 0 and actor: style = PAINT
	if style == PAINT or style == SMALL:
		var paint := cel(flash, style)
		if canvas.material != paint:
			clear(canvas)
			canvas.material = paint
		return true
	if style == 0:
		# Miner's moving earth and an unselected folio keep their own sampling.
		clear(canvas)
		return false
	var key := Vector2i(style, roundi(flash * 20.0))
	if not surfaces.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = FINISH
		surface.set_shader_parameter("cutoff", 0.19 if style == WASH else 0.11)
		if style == SUPPORT_INK: surface.set_shader_parameter("interior_weight", 0.52)
		surface.set_shader_parameter("flash", key.y / 20.0)
		surfaces[key] = surface
	var material: ShaderMaterial = surfaces[key]
	if canvas.material != material: canvas.material = material
	if canvas.texture_filter != FILTER: canvas.texture_filter = FILTER
	return true

# The redrawn and skinned figures use a single sample. Preserve their own
# filter and alpha coverage rather than running the older atlas cleanup.
static func cel(flash: float = 0.0, style := PAINT) -> ShaderMaterial:
	var key := Vector2i(style, roundi(flash * 20.0))
	if not surfaces.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = CEL
		if style == SMALL: surface.set_shader_parameter("small_cel", true)
		surface.set_shader_parameter("flash", key.y / 20.0)
		surfaces[key] = surface
	return surfaces[key]

static func painted(canvas: CanvasItem) -> bool:
	return canvas.material is ShaderMaterial and (canvas.material.shader == FINISH or canvas.material.shader == CEL)

static func clear(canvas: CanvasItem) -> void:
	if not canvas.material is ShaderMaterial: return
	if canvas.material.shader == CEL:
		canvas.material = null
	elif canvas.material.shader == FINISH:
		canvas.material = null
		canvas.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
