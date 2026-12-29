extends RefCounted
## The elite order is independent of the gameplay RNG and stable across reloads.
const LEVELS := [5, 15, 25]
const FATE := "fate"
const LEGACY_POOL := ["chaos", "dog_pack", "overcast"]
const MIGRATION := "migration"
const VAULT_PARTY := "vault_party"
const FATE_POOL := ["chaos", "dog_pack", "overcast", FATE]
const MIGRATION_POOL := ["chaos", "dog_pack", "overcast", FATE, MIGRATION]
const POOL := ["chaos", "dog_pack", "overcast", FATE, MIGRATION, VAULT_PARTY]
const PAYOUT := [100, 200, 300]
const COIN_PILE_VALUE := 20

static func order(seed_value: int, include_fate := true, include_migration := true, include_vault_party := true) -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value ^ 0x517A6B9D13
	var available: Array = (POOL if include_vault_party and include_migration and include_fate else (MIGRATION_POOL if include_migration and include_fate else (FATE_POOL if include_fate else LEGACY_POOL))).duplicate()
	var result := []
	while not available.is_empty():
		result.append(available.pop_at(dice.randi_range(0, available.size() - 1)))
	return result

static func coins(at_level: int) -> int:
	var index := LEVELS.find(at_level)
	return PAYOUT[index] if index >= 0 else 0

static func title(id: String) -> String:
	match id:
		"chaos": return "混乱"
		"dog_pack": return "狗群"
		"overcast": return "阴天"
		FATE: return "命运"
		MIGRATION: return "迁徙"
		VAULT_PARTY: return "跳跳乐"
		_: return ""

static func tint(id: String) -> Color:
	match id:
		"chaos": return Color("#ae88df")
		"dog_pack": return Color("#d79467")
		FATE: return Color("#edc475")
		MIGRATION: return Color("#cbdca2")
		VAULT_PARTY: return Color("#ff8c52")
		_: return Color("#b1cacc")

static func detail(id: String, level: int) -> String:
	var tier := LEVELS.find(level)
	match id:
		FATE:
			return "十张问号卡各有固定阳光价格。\n种下才会从你的阵容中随机抽取一株。\n每张卡独立冷却 8 秒。指定植物的减冷却能力无效，杂耍达人仍有效。"
		"chaos":
			var range_text: String = [
				"范围：0 至 2 倍折后价减 25。",
				"范围：25 至 2 倍折后价。",
				"范围：50 至 2 倍折后价加 25。"
			][clampi(tier, 0, 2)]
			return "各植物首次种植按折后价。\n种下后重抽该植物下次的价格。\n%s\n每档相差 25 阳光。" % range_text
		"dog_pack":
			var original: String = ["普通", "路障", "铁桶"][clampi(tier, 0, 2)]
			return "本关的%s僵尸换成野狗。野狗只有原来一半血量，移速为普通僵尸的 2 倍，啃咬速度为原来的 2 倍。" % original
		"overcast":
			if level == 5:
				return "自然阳光出现频率减少 50%。\n晨光祝福的频率加成与阴天加算。"
			var extra := "\n向日葵产出阳光的频率也减少 50%。" if level == 25 else ""
			return "自然阳光出现频率减少 100%%，默认不再掉落。\n晨光祝福可以恢复部分自然阳光。%s\n记得种向日葵！" % extra
		MIGRATION: return "僵尸生命值首次降至 %s 时，\n每个阈值随机缓慢迁往相邻一行。\n定身时暂停，致死伤害不触发。" % ["50%", "75%、50%", "75%、50%、25%"][clampi(tier, 0, 2)]
		VAULT_PARTY: return "本关所有僵尸变为撑杆跳僵尸，\n血量为本关基础僵尸的 1 倍，整体出怪速率增加 50%%。\n每只撑杆跳僵尸最多可撑杆跳跃 %d 次。" % [1, 2, 3][clampi(tier, 0, 2)]
		_: return ""
