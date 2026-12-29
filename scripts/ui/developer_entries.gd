extends RefCounted
class_name MintDeveloperEntries

const STAGE_PORTRAITS := {
	"dancer": preload("res://assets/portraits_v2/zombies/dancer_dossier.png"),
	"backup_dancer": preload("res://assets/portraits_v2/zombies/backup_dancer_dossier.png"),
}

const WINGED_PORTRAIT := preload("res://assets/portraits_v2/zombies/winged_dossier.png")
const WINGED_FOLDED := preload("res://assets/portraits_v2/zombies/winged_dossier_folded.png")
const WINGED_BACKDROP := preload("res://assets/ui/winged_dossier_dusk.png")

static func products(run: MintRun) -> Array[Dictionary]:
	var catalog := run.catalog
	var entries: Array[Dictionary] = []
	for kind: String in ["passive", "item"]:
		var definitions := catalog.passives if kind == "passive" else catalog.items
		for id: String in definitions:
			var plants: Array = catalog.passive_plants.get(id, []) if kind == "passive" else []
			if not plants.all(func(plant: String) -> bool: return plant in run.plant_loadout): continue
			var data: Dictionary = definitions[id]
			var projectile_group := kind == "passive" and bool(data.get("requires_projectile_plant", false))
			if projectile_group and not run.has_projectile_loadout(): continue
			var group := 3 if kind == "item" else (1 if projectile_group or not plants.is_empty() else 2)
			var badge := MintMaterials.emblem(kind, id)
			for rarity: String in data.rarities:
				var explanation := catalog.description(data, rarity)
				entries.append({"id": id, "name": data.name, "kind": kind, "group": group, "art": badge,
					"rarity": rarity, "style": rarity, "tag": MintGardenFinish.RANK[rarity],
					"brief": _brief(explanation), "details": explanation})
	return entries

static func _brief(explanation: String) -> String:
	var line := explanation.get_slice("\n", 0)
	return line.get_slice("；", 0).get_slice("。", 0)

static func zombies(run: MintRun) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var tuning := run.catalog.tuning
	# Reuse the encounter note, including the writer's individual erasures.
	var boss_notes: Dictionary = load("res://scripts/ui/battle_hud.gd").BOSS_TIPS
	var choices: Array = tuning.DEVELOPER_ZOMBIE_CHOICES.duplicate()
	choices.append(["backup_dancer", "伴舞僵尸", "backup_dancer"])
	var preview_run := MintRun.new(run.catalog, 0)
	preview_run.level = run.level
	preview_run.boss_order = run.boss_order
	preview_run.passives = run.passives.duplicate()
	preview_run.passives.erase("bounty_mark")
	for choice: Array in choices:
		var id: String = choice[0]
		var enemy := MintZombie.new("dancer" if id == "backup_dancer" else id, 2, preview_run)
		var group := 4 if enemy.boss else (1 if id in ["normal", "conehead", "buckethead"] else (3 if id == "football" else 2))
		if id == "backup_dancer": group = 2
		var style: String = ["", "normal", "special", "elite", "boss"][group]
		var life := maxi(1, int(enemy.max_life * 0.5)) if id == "backup_dancer" else int(enemy.max_life)
		var speed := float(tuning.ZOMBIE_SPEED * tuning.BACKUP_DANCER_SPEED_MULTIPLIER) if id == "backup_dancer" else enemy.speed
		var attack := "%d" % int(enemy.bite) if is_equal_approx(enemy.bite, roundf(enemy.bite)) else "%.1f" % enemy.bite
		var stats := "当前第 %d 关 · 基础属性\n生命  %d\n攻击  %s／次\n移速  %.0f 像素／秒" % [
			run.level, life, attack, speed]
		if boss_notes.has(id): stats = str(boss_notes[id]) + "\n\n" + stats
		if id == "backup_dancer": stats += "\n\n可独立放置，不会一并召唤舞王。"
		var entry := {"id": id, "name": choice[1], "art": MintZombieVisuals.preview(id, choice[2]), "group": group,
			"style": style, "tag": MintDeveloperBrowser.ZOMBIE_GROUPS[style], "brief": "生命 %d · 攻击 %s" % [life, attack], "details": stats}
		if STAGE_PORTRAITS.has(id): entry["art"] = STAGE_PORTRAITS[id]
		# Separate authored folio art, never substituted for the placement preview or battle cels.
		if id == "winged":
			entry["art"] = WINGED_PORTRAIT
			entry["thumbnail"] = WINGED_FOLDED
			entry["backdrop"] = WINGED_BACKDROP
			entry["brief"] = "生命 %d · 飞行" % life
			entry["details"] = "%s\n\n第 %d 关 · 生命 %d · 飞行 %.0f 像素/秒\n飞越普通植物，只啃食同路的高坚果（测试占位）。" % [
				boss_notes[id],run.level,life,speed]
		entries.append(entry)
	return entries
