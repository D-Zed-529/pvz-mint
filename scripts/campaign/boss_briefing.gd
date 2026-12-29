extends RefCounted
## Shared briefings for the forecasts, current boss clock, and pre-fight notice.

const BOSS_NAMES := {"gargantuar": "巨人", "winged": "翼人", "dancer": "舞王", "miner": "矿工", "writer": "作家"}
const BOSS_HINTS := {
	"gargantuar": "当心重锤和飞入后排的小鬼",
	"dancer": "伴舞倒下 3 秒后补位",
	"winged": "玉米打不中翼人，留好对空火力",
	"miner": "帮工从后排出土，向右进攻",
	"writer": "作家写作时会删除植物"
}
const BOSS_TIPS := {
	"gargantuar": "这关的僵尸格外耐打。巨人会蓄力砸扁植物，受伤后还会把小鬼扔进后排！",
	"dancer": "这关的僵尸走得更快，咬得更疼。舞王自带四名伴舞，少了谁，三秒后就补上。",
	"winged": "飞越普通植物，决战前会空投僵尸。豌豆、杨桃星星、瓜子机关枪及胆大菇能伤到它，玉米打不中。",
	"miner": "矿工和帮工从同一行最后一株植物的左侧出土。矿工关卡中，普通、路障和铁桶僵尸替换成对应帮工；开场 10 秒后还会额外出现帮工。矿工走出草坪后会换行再来。",
	"writer": "他在写作时会删除植物，请小心！"
}

static func headline(level: int, kind: String) -> String:
	return "第 %d 关 Boss：%s僵尸" % [level, BOSS_NAMES.get(kind, "未知")]
