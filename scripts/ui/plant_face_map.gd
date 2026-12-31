extends RefCounted
## Landmarks in 250 x 250 crop coordinates, before the stem deformation.
## Each head has one or two visible eye ellipses and an optional jaw pivot.
## Use separate landmarks for the rear shooter and each stage of a mushroom.
const HEADS := {
	"sunflower":[[Vector4(113,88,11,17),Vector4(170,85,10,16),Vector2(141,114)]],
	"sunflower_barrage":[[Vector4(113,98,10,10),Vector4(169,95,10,10),Vector2(135,120)]],
	"sunflower_twin":[[Vector4(63,63,8,12),Vector4(93,53,7,11),Vector2(81,75)],
		[Vector4(163,90,7,12),Vector4(192,95,7,12),Vector2(174,108)]],
	"sunflower_twin_barrage":[[Vector4(65,69,6,7),Vector4(93,63,5,7)],[Vector4(160,95,6,7),Vector4(189,101,6,7)]],
	"peashooter":[[Vector4(157,70,11,16),Vector4(184,64,7,11)]],
	"peashooter_double":[[Vector4(159,75,10,14),Vector4(187,67,7,10)]],
	"peashooter_gatling":[[Vector4(147,74,11,13),Vector4(171,60,6,8)]],
	"peashooter_split":[[Vector4(192,68,7,12),Vector4(212,61,6,9)],[Vector4(47,75,6,11)]],
	"peashooter_double_split":[[Vector4(186,66,7,12),Vector4(205,56,5,8)],[Vector4(43,80,6,10)]],
	"peashooter_gatling_split":[[Vector4(190,63,7,12),Vector4(207,53,5,8)],[Vector4(41,79,6,11)]],
	"peashooter_threepeater":[[Vector4(156,49,8,11),Vector4(175,44,4,7)],
		[Vector4(78,125,6,8),Vector4(93,121,4,6)],[Vector4(200,133,6,8),Vector4(215,130,4,6)]],
	"peashooter_threepeater_double":[[Vector4(151,49,8,11),Vector4(170,44,4,6)],
		[Vector4(73,126,6,8),Vector4(88,121,4,5)],[Vector4(195,134,6,8),Vector4(210,130,4,6)]],
	"peashooter_threepeater_gatling":[[Vector4(138,61,7,9),Vector4(154,54,4,6)],
		[Vector4(70,138,5,7)],[Vector4(201,142,5,7)]],
	"peashooter_threepeater_split":[[Vector4(175,36,5,8),Vector4(188,31,4,5)],
		[Vector4(211,103,5,7),Vector4(222,99,3,5)],[Vector4(199,164,6,7),Vector4(211,160,3,5)],
		[Vector4(37,81,5,8),Vector4(27,77,3,5)]],
	"peashooter_threepeater_double_split":[[Vector4(179,35,6,7),Vector4(193,30,4,5)],
		[Vector4(202,101,5,7),Vector4(214,98,3,4)],[Vector4(196,159,5,7),Vector4(209,156,4,5)],
		[Vector4(38,79,5,8),Vector4(27,76,3,5)]],
	"peashooter_threepeater_gatling_split":[[Vector4(160,38,6,7),Vector4(173,33,3,5)],
		[Vector4(205,103,5,7),Vector4(217,99,3,5)],[Vector4(185,165,5,7),Vector4(197,161,3,5)],
		[Vector4(37,81,5,8),Vector4(27,77,3,5)]],
	"wallnut":[[Vector4(118,94,26,25),Vector4(184,90,21,23),Vector2(157,132)]],
	"wallnut_thorn":[[Vector4(117,107,21,23),Vector4(171,104,16,20),Vector2(149,143)]],
	"wallnut_tall":[[Vector4(136,86,23,15),Vector4(197,80,19,13),Vector2(181,104)]],
	"wallnut_tall_thorn":[[Vector4(136,86,23,15),Vector4(197,80,19,13),Vector2(181,104)]],
	"corn_thrower":[[Vector4(186,158,6,12),Vector4(204,156,5,10)]],
	"watermelon":[[Vector4(176,172,5,9),Vector4(193,169,4,8)]],
	"starfruit":[[Vector4(131,85,12,21),Vector4(165,75,10,19),Vector2(159,109)]],
	"coffee_shroom":[[Vector4(163,171,7,15)]],
	"coffee_scaredy":[[Vector4(165,109,12,13),Vector4(192,102,9,11)]],
	"coffee_scaredy_hide":[[Vector4(144,212,10,17),Vector4(187,197,8,16)]],
	"coffee_fume":[[Vector4(149,198,5,9),Vector4(184,190,4,9)]],
	"coffee_gloom":[[Vector4(86,70,22,18),Vector4(159,71,22,17)]],
	"potato_mine":[[Vector4(124,153,7,12),Vector4(163,148,8,11),Vector2(148,188)]],
	"potato_mine_buried":[[Vector4(115,185,8,13),Vector4(158,180,7,13)]],
	"squash":[[Vector4(132,113,6,7),Vector4(174,109,6,7)]],
	"spikeweed":[[Vector4(105,192,6,10),Vector4(145,192,6,10)]],
	"garlic":[[Vector4(129,133,7,6),Vector4(175,129,6,6)]],
	"cherry_bomb":[[Vector4(77,171,6,5),Vector4(112,170,6,6)],[Vector4(185,165,6,6),Vector4(212,157,5,6)]],
	"jalapeno":[[Vector4(130,127,14,6),Vector4(184,126,9,5)]],
	"jalapeno_calm":[[Vector4(146,109,12,5),Vector4(202,107,8,5)]]
}
const SKIN := {
	"sunflower":Color("#b6602c"),"wallnut":Color("#dd9336"),"corn_thrower":Color("#efa728"),
	"starfruit":Color("#f9b52d"),"watermelon":Color("#789c2a"),"coffee_shroom":Color("#acc78c"),
	"coffee_scaredy_hide":Color("#75447d"),"coffee_gloom":Color("#9c5c9c"),
	"potato_mine":Color("#cd8531"),"potato_mine_buried":Color("#9b5c24"),
	"squash":Color("#a8bd44"),"spikeweed":Color("#607342"),"garlic":Color("#e4c89d"),
	"cherry_bomb":Color("#be2820"),"jalapeno":Color("#d63017"),"jalapeno_calm":Color("#2c96d9")
}
const ELEMENT := {"ice":Color("#428ac1"),"fire":Color("#c24c23"),"alloy":Color("#8b968e")}
const LEAF := Color("#759627")

static func tint(key: String, plant_id: String, element: String) -> Color:
	return ELEMENT.get(element, SKIN.get(key,SKIN.get(plant_id,LEAF)))
