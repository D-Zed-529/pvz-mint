extends RefCounted
## Cut lines measured on each original cell scaled to 400 high. Overlap the
## cuffs and collar so the ink stays closed as the joints rotate. The clean
## profile leg supplies both sides, with the far one shaded by the torso.
const Cels := preload("res://scripts/ui/source_cels.gd")
const Dog := preload("res://scripts/ui/wild_dog_art.gd")

# Hip centre, neck, crown, standing height in drawing units, hip spacing.
static func _body(texture: Texture2D, hip: Vector2, neck: Vector2, top: Vector2,
		height: float, separation: float, shirt: Array, face: Array) -> Dictionary:
	return { "texture":texture, "center":hip, "neck":neck, "top":top, "height":height,
		"separation":separation, "shirt":shirt, "face":face }

# Boot sole lies 'depth' below the ankle after levelling the painted heel.
static func _leg(hip: Vector2, knee: Vector2, ankle: Vector2, depth: float,
		level: float, upper: Array, lower: Array, boot: Array) -> Dictionary:
	return { "hip":hip, "knee":knee, "ankle":ankle, "depth":depth, "level":level,
		"upper":upper, "lower":lower, "boot":boot }

static func pattern(key: String) -> Dictionary:
	match key:
		"exploder": return _exploder()
		"pole_vault", "pole_vault_no_pole": return _vaulter(key == "pole_vault_no_pole")
		"newspaper", "newspaper_angry": return _reader(key)
		"dancing", "backup_dancer": return _dance(key)
		"miner": return _miner()
		"writer": return _writer()
		"gargantuar": return _giant()
		"imp": return _imp()
		"wild_dog": return _dog()
	return {}

static func _exploder() -> Dictionary:
	var p := _body(MintZombieVisuals.exploder_walk()[0].texture, Vector2(194,224), Vector2(130,113), Vector2(102,31), 400, 19,
		[107,128, 116,97, 146,94, 182,48, 222,54, 195,114, 204,144, 224,156, 283,184, 277,215, 250,249, 226,234, 203,245, 171,235, 120,228, 108,179, 124,136],
		[31,0, 172,0, 165,63, 151,100, 124,127, 104,147, 75,145, 58,111, 33,109])
	p.leg = _leg(Vector2(161,247), Vector2(110,278), Vector2(94,344), 49, -0.05,
		[73,236, 133,227, 174,224, 185,256, 137,278, 110,301, 70,284],
		[41,279, 86,269, 114,259, 146,284, 138,340, 107,351, 66,342, 41,320],
		[0,335, 53,341, 81,335, 104,341, 128,344, 131,400, 0,400])
	p.arms = [
		[Vector2(136,147), -0.19, [0,104, 65,111, 77,148, 101,155, 128,122, 145,152, 111,185, 112,216, 0,216]],
		[Vector2(206,130), 0.32, [185,109, 224,93, 355,106, 355,282, 279,276, 293,192, 252,167, 216,156, 199,146]]]
	return p

static func _vaulter(spent: bool) -> Dictionary:
	var legs: Texture2D = MintVaulterArt.steps(true)[0].texture
	var p: Dictionary
	if spent:
		p = _body(legs, Vector2(194,221), Vector2(146,134), Vector2(107,20), 389, 16,
			[117,133, 153,114, 176,144, 190,159, 212,163, 220,203, 248,243, 216,267, 147,232, 161,181],
			[29,0, 258,0, 247,123, 187,118, 155,119, 132,155, 71,157])
		p.arms = [
			[Vector2(143,148), -0.41, [0,141, 73,141, 94,164, 113,177, 131,146, 160,152, 138,224, 0,221]],
			[Vector2(178,144), 0.48, [159,128, 193,118, 305,128, 334,233, 249,230, 226,165, 170,160, 157,150]]]
	else:
		p = _body(MintVaulterArt.steps(false)[0].texture, Vector2(272,224), Vector2(222,141), Vector2(207,23), 395, 17,
			[0,0, 30,0, 141,137, 168,144, 192,156, 209,127, 280,115, 340,174, 337,265, 289,264, 276,254, 256,270, 209,238, 170,248, 105,199, 0,54],
			[107,0, 360,0, 360,122, 285,119, 238,120, 212,162, 155,160, 132,127])
		# Hands, shaft and forearms form one rigid chain. A separate cut
		# for the lower tip keeps both legs free to pass behind it.
		p.item = [177,215, 205,218, 225,240, 246,268, 289,320, 271,343, 253,321, 199,254, 185,241]
	p.leg_texture = legs
	p.leg = _leg(Vector2(168,245),Vector2(121,269),Vector2(84,348),40,-0.38,
		[83,264, 139,237, 170,230, 193,253, 174,265, 134,292, 97,289],
		[70,322, 110,261, 126,259, 143,280, 101,357, 70,346],
		[0,309, 53,322, 99,344, 120,360, 114,400, 0,400])
	return p

static func _reader(key: String) -> Dictionary:
	var paper: Texture2D = MintFittedWalkerArt.frames("newspaper")[0].texture
	var p: Dictionary
	if key == "newspaper":
		p = _body(paper, Vector2(167,256), Vector2(159,141), Vector2(130,44), 367, 18,
			[0,130, 93,156, 139,145, 179,131, 265,151, 273,238, 205,273, 121,281, 106,258, 58,242, 0,223],
			[29,0, 251,0, 249,127, 187,146, 98,165, 55,138])
	else:
		p = _body(MintFittedWalkerArt.frames(key)[0].texture, Vector2(164,243), Vector2(145,156), Vector2(120,45), 352, 18,
			[87,168, 156,117, 187,132, 202,186, 237,228, 181,274, 97,253, 98,211, 86,201],
			[18,0, 241,0, 220,121, 165,148, 133,169, 80,170, 63,146])
		p.arms = [[Vector2(195,157),0.51,[163,143, 190,125, 295,124, 296,246, 232,237, 236,202, 218,168, 171,182]],
			[Vector2(101,185),-0.37,[0,145, 67,152, 78,177, 107,170, 117,203, 88,239, 0,230]]]
	p.leg_texture = paper
	p.leg = _leg(Vector2(137,267),Vector2(111,297),Vector2(102,348),44,-0.15,
		[53,273, 96,252, 157,248, 169,287, 128,323, 68,319],
		[58,299, 99,282, 133,298, 146,357, 126,364, 49,344],
		[4,340, 72,341, 123,359, 132,389, 117,396, 17,396])
	return p

static func _dance(key: String) -> Dictionary:
	var p: Dictionary
	if key == "dancing":
		p = _body(MintFittedWalkerArt.frames(key)[0].texture,Vector2(150,230),Vector2(161,137),Vector2(173,13),400,13,
			[61,137, 106,126, 189,124, 250,173, 245,213, 185,179, 230,242, 195,258, 110,246, 99,218, 53,184],
			[64,0, 276,0, 275,145, 182,138, 159,163, 117,140, 89,118])
		p.arms = [[Vector2(212,168),0.38,[185,153, 216,146, 314,180, 314,290, 250,291, 224,203, 188,179]]]
		p.leg = _leg(Vector2(149,230),Vector2(114,278),Vector2(75,353),45,-0.12,
			[64,264, 123,234, 149,226, 163,242, 138,268, 123,292, 91,288, 74,276],
			[12,332, 92,269, 132,275, 110,383, 95,378, 46,345, 27,347],
			[0,343, 42,343, 95,371, 97,400, 0,400])
	else:
		p = _body(MintFittedWalkerArt.crew_walk(0).texture,Vector2(161,223),Vector2(144,127),Vector2(139,10),400,13,
			[0,123, 66,123, 122,154, 168,114, 191,149, 195,220, 181,243, 135,233, 125,206, 76,226, 0,193],
			[36,0, 234,0, 238,123, 166,125, 127,154, 63,143])
		p.arms = [[Vector2(196,152),0.43,[174,128, 225,124, 289,183, 289,290, 233,290, 216,215, 184,172]]]
		p.leg = _leg(Vector2(166,228),Vector2(111,277),Vector2(68,351),43,-0.20,
			[70,254, 145,216, 190,210, 172,250, 143,266, 121,294, 73,278],
			[20,324, 86,271, 138,271, 114,380, 88,365, 51,340, 22,340],
			[0,328, 42,330, 90,364, 104,400, 0,400])
	return p

static func _miner() -> Dictionary:
	var p := _body(MintBossStoryArt.miner_stride(13.0).texture,Vector2(164,246),Vector2(213,127),Vector2(244,26),418,19,
		[16,0, 210,0, 210,70, 248,120, 235,160, 285,177, 277,242, 226,234, 224,250, 168,276, 119,281, 102,242, 78,252, 0,257],
		[195,0, 345,0, 325,110, 302,150, 249,162, 211,143, 184,96])
	p.arms = [[Vector2(265,196),0.36,[247,173, 296,158, 308,116, 384,122, 384,247, 263,251, 248,229]]]
	p.leg = _leg(Vector2(190,258),Vector2(246,290),Vector2(285,339),45,0.65,
		[164,268, 199,241, 266,260, 278,302, 224,324, 168,299],
		[208,291, 245,259, 300,298, 256,349, 225,360],
		[242,357, 295,304, 371,272, 383,346, 317,400, 261,400])
	p.right = true
	return p

static func _writer() -> Dictionary:
	var p := _body(MintBossStoryArt.writer_walk()[0].texture, Vector2(176,251),Vector2(173,131),Vector2(147,27),402,16,
		[41,127, 111,152, 154,142, 205,104, 269,113, 279,232, 325,238, 327,330, 252,329, 212,270, 182,252, 133,267, 87,296, 104,222, 36,212],
		[60,0, 269,0, 268,87, 207,112, 179,139, 153,154, 118,157, 78,133])
	p.leg = _leg(Vector2(191,259),Vector2(224,301),Vector2(254,350),42,0.55,
		[169,278, 197,250, 231,275, 252,307, 216,330, 187,312],
		[196,303, 229,279, 251,314, 283,321, 278,353, 229,369],
		[210,364, 252,351, 279,328, 321,338, 308,400, 211,400])
	return p

static func _giant() -> Dictionary:
	var p := _body(MintZombieVisuals.giant_step(2),Vector2(268,218),Vector2(232,152),Vector2(198,70),392,19,
		[0,0, 167,0, 173,113, 226,155, 247,76, 316,46, 366,94, 321,214, 304,238, 292,256, 258,252, 242,245, 215,221, 177,230, 158,270, 151,280, 139,282, 133,277, 100,245, 0,208],
		[146,41, 219,27, 268,60, 246,108, 235,159, 221,167, 169,164, 158,134])
	p.arms = [[Vector2(305,143),0.14,[268,110, 308,92, 398,130, 400,310, 307,319, 295,270, 327,217, 288,184, 263,174]]]
	# The fist occludes the right hip in the master. Sample uninterrupted
	# trouser cloth from below the belt for the two hidden hip surfaces.
	p.lining = [259,252, 285,247, 296,254, 291,278, 273,277, 267,267]
	p.leg = _leg(Vector2(276,231),Vector2(293,281),Vector2(313,340),50,0.03,
		[237,235, 271,228, 311,235, 297,263, 297,284, 310,304, 266,306, 245,271],
		[260,262, 295,263, 298,285, 317,302, 345,307, 367,339, 318,343, 263,348],
		[253,344, 299,333, 321,332, 345,328, 388,350, 390,399, 257,399])
	return p

static func _imp() -> Dictionary:
	var p := _body(Cels._pose("imp",false,3).texture,Vector2(174,263),Vector2(154,187),Vector2(143,79),294,11,
		[52,211, 98,168, 132,166, 199,142, 264,196, 256,256, 191,281, 162,278, 121,271, 54,289],
		[57,44, 197,36, 224,86, 208,169, 158,207, 96,204, 58,164])
	p.leg = _leg(Vector2(164,270),Vector2(148,299),Vector2(146,328),15,0,
		[119,270, 178,265, 180,285, 156,314, 124,303],
		[116,287, 155,289, 162,332, 125,337],
		[103,316, 153,319, 164,354, 103,354])
	return p

static func _dog() -> Dictionary:
	var p := _body(Dog.cel(0),Vector2(352,239),Vector2(226,195),Vector2(198,115),320,5,
		[184,182, 256,95, 404,125, 497,139, 506,261, 478,265, 447,250, 375,267, 324,286, 273,262, 213,264],
		[33,13, 272,16, 277,110, 287,172, 256,238, 195,233, 151,263, 30,231])
	p.leg = _leg(Vector2(296,236),Vector2(283,291),Vector2(236,332),22,0,
		[252,231, 310,210, 331,225, 299,287, 279,309, 248,304],
		[279,256, 309,281, 247,342, 211,329],
		[183,325, 241,322, 257,356, 188,365])
	p.rear = _leg(Vector2(444,225),Vector2(426,289),Vector2(483,336),19,0,
		[409,206, 475,202, 478,243, 452,279, 436,306, 397,283],
		[411,252, 443,260, 451,288, 510,331, 492,349, 412,306],
		[450,321, 490,322, 520,359, 448,364, 444,343])
	p.tail = [Vector2(493,205), [484,166, 610,109, 610,252, 502,236]]
	return p
