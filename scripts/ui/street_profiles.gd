extends RefCounted
## Immutable drawing profiles, never combat stats. Local positions use 1000 units per body height.
## Alternate bodies opt into this skeleton here. Armor thresholds remain in MintZombie.portrait().
const BODIES := {"normal":"", "conehead":"cone", "buckethead":"pail"}
const BARE_FINISH := {"relaxed_hand":0.84,"skin":Color(0.955,1.0,1.01)}
const CROWNS := {
	"cone":{"intact":"conehead", "worn":"conehead_damaged", "socket":Vector2(-40,-385),
		"height":0.405, "entry_angle":0.22, "entry_scale":0.10, "glint":Color("#ffcc7c")},
	"pail":{"intact":"buckethead", "worn":"buckethead_damaged", "socket":Vector2(-40,-338),
		"height":0.362, "entry_angle":0.04, "entry_scale":0.17, "glint":Color("#fff8dc")}
}
const TOOL := {"tile":"pickaxe", "grip":Vector2(-133,-5), "pivot":Vector2(-41,51),
	"scale":0.94, "held":-1.28, "lowered":-4.34, "wrist":-0.77, "tuck":Vector2(84,-96)}
# A pose overlay, not a fourth animation sheet. Legs and balance arms fade back into the walk.
const SUSPENDED := {"fade":0.38, "feet":[Vector2(-92,-38),Vector2(156,-96)],
	"hands":[Vector2(-422,-444),Vector2(-202,-493)], "swing":34.0, "toe":[0.17,-0.24]}

static func crown(id: String) -> Dictionary:
	return CROWNS.get(BODIES.get(id, ""), {})

static func helmet_key(actor: MintZombie) -> String:
	var key: String = BODIES.get(actor.id,"")
	if key.is_empty(): return ""
	var kit: Dictionary = CROWNS[key]
	var portrait := actor.portrait()
	# Add a distinct silhouette halfway through the existing worn phase.
	# The simulated portrait, damage, and complete armor-drop point stay unchanged.
	if portrait == kit.worn:
		var remaining := 0.625 if key == "cone" else 0.375
		return actor.id + "_heavy" if actor.life <= actor.max_life * remaining else portrait
	return portrait if portrait == kit.intact else ""
