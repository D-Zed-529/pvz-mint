extends RefCounted
## Painted two-handed action phases. The branch is selected by battle art:
## due-time estimates can reach LOW_CAST, never CONTACT. Ground stays on the
## original labelled CONTACT cel driven exclusively by the real model cue.
enum Cue { HIGH, CROSS, LOW_CAST, CONTACT, RETURN_LOW, RETURN_READY }

static func falling(progress: float) -> Cue:
	if progress < 0.48: return Cue.HIGH
	if progress < 0.81: return Cue.CROSS
	return Cue.LOW_CAST

static func recover(progress: float) -> Cue:
	if progress < 0.40: return Cue.RETURN_LOW
	return Cue.RETURN_READY

static func pose(cue: Cue) -> Dictionary:
	match cue:
		Cue.HIGH:
			return {"texture":MintZombieVisuals.hammer_pose(0),"root":MintZombieVisuals.HAMMER_ROOTS[0],"scale":1.0,"crown":466.0,"face":152.0}
		Cue.CROSS:
			return {"texture":MintZombieVisuals.low_hammer_pose(false),"root":MintZombieVisuals.HAMMER_LOW_ROOTS[0],"scale":0.72,"crown":479.0,"face":92.0}
		Cue.LOW_CAST, Cue.RETURN_LOW:
			return {"texture":MintZombieVisuals.low_hammer_pose(true),"root":MintZombieVisuals.HAMMER_LOW_ROOTS[1],"scale":0.72,"crown":461.0,"face":114.0}
		Cue.CONTACT:
			return {"texture":MintZombieVisuals.hammer_pose(1),"root":MintZombieVisuals.HAMMER_ROOTS[1],"scale":1.0,"crown":466.0,"face":100.0}
		_:
			return {"texture":MintZombieVisuals.hammer_pose(2),"root":MintZombieVisuals.HAMMER_ROOTS[2],"scale":1.0,"crown":532.0,"face":92.0}


