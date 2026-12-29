extends MintCard
class_name MintRosterSlot

signal swapped(plant: String, index: int)

var index := 0
var drop_preview: TextureRect
var place: Label
var incoming: TextureRect

func _ready() -> void:
	super._ready()
	drop_preview = MintBattleMaterials.picture(self, preload("res://assets/combat/field_marker.svg"), Rect2(Vector2.ZERO, custom_minimum_size))
	drop_preview.stretch_mode = TextureRect.STRETCH_SCALE
	incoming = MintBattleMaterials.picture(drop_preview, null, Rect2(12, 7, 57, 37))
	var tab := MintBattleMaterials.picture(drop_preview, MintCoinReadout.RECEIPT, Rect2(6, 45, 69, 23))
	place = MintBattleMaterials.label(tab, Rect2(0, 0, 69, 23), 13, Color("#fff7c4"), HORIZONTAL_ALIGNMENT_CENTER)
	drop_preview.hide()

func _process(_delta: float) -> void:
	var viewport := get_viewport()
	var hovered := viewport.gui_get_hovered_control()
	var target := viewport.gui_is_dragging() and hovered == self
	if target == drop_preview.visible: return
	drop_preview.visible = target
	portrait.visible = not target
	stamp.visible = not target
	surface.modulate = Color(0.55, 0.64, 0.41) if target else Color.WHITE
	if viewport.gui_is_dragging():
		var data: Dictionary = viewport.gui_get_drag_data()
		data.ghost.visible = not hovered is MintRosterSlot
		if target: incoming.texture = Library.plant_art(data.plant)
	if target:
		drop_preview.scale = Vector2.ONE * 0.86
		drop_preview.pivot_offset = size * 0.5
		drop_preview.create_tween().tween_property(drop_preview, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("plant")

func _drop_data(_at: Vector2, data: Variant) -> void:
	swapped.emit(data.plant, index)
