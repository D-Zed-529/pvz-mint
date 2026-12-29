"""Merge the Godot art inventory with evidence and hand-reviewed scores."""
import argparse
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DOC = ROOT / "docs" / "art-review"
ART = ROOT / "captures" / "art-review"
BASE = ART / "baseline"
GALLERY = BASE / "gallery" / "index.json"
R02_GALLERY = ART / "r02" / "after" / "gallery" / "index.json"
R03_GALLERY = ART / "r03" / "after" / "gallery" / "index.json"
R04_GALLERY = ART / "r04" / "after" / "gallery" / "index.json"
R05_GALLERY = ART / "r05" / "after" / "gallery" / "index.json"
R06_GALLERY = ART / "r06" / "after" / "gallery" / "index.json"
R07_GALLERY = ART / "r07" / "after" / "gallery" / "index.json"
R07_PORTRAITS = {"zombie:pole_vault", "zombie-state:pole_vault_no_pole"}
R08_GALLERY = ART / "r08" / "after" / "gallery" / "index.json"
R08_PORTRAITS = {"zombie:football", "zombie-state:football_damaged"}
R09_GALLERY = ART / "r09" / "after" / "gallery" / "index.json"
R09_PORTRAITS = {"zombie:miner", "zombie:writer", "zombie-state:writer_writing"}
R06_EMBLEMS = {"auto_collect_sun", "high_risk_mine", "boss_hunter", "supersonic_pea"}
R05_EMBLEMS = {"potato_chain", "big_squash", "cherry_nuke", "second_blast", "potato_fertilizer", "coin_expert"}
R04_EMBLEMS = {"plump_corn", "butter_time", "triple_corn", "corn_harvest", "popcorn_corn"}
R03_EMBLEMS = {"lawn_driver", "last_stand", "supermarket", "free_purchase", "pepper_afterheat", "mini_cherry"}
R03_PORTRAITS = {
    "zombie:newspaper", "zombie-state:newspaper_angry", "zombie-state:newspaper_surprised",
    "plant-src:peashooter_threepeater_split", "plant-src:peashooter_threepeater_double_split",
    "plant-src:peashooter_threepeater_gatling_split",
}
R02_PORTRAITS = {
    "zombie:conehead", "zombie:buckethead", "zombie:worker_normal", "zombie:worker_conehead",
    "zombie:worker_buckethead", "zombie-state:conehead_damaged", "zombie-state:buckethead_damaged",
}

UI = (20, 20, 20, 15, 15, 10)
CHARACTER = (20, 25, 15, 15, 15, 10)
SCENE = (25, 25, 20, 20, 10)
MOTION = (25, 25, 20, 15, 15)
ICON = (25, 25, 20, 20, 10)
WEIGHTS = {"界面": UI, "组件": UI, "卡牌": UI, "角色": CHARACTER,
           "原画": CHARACTER, "场景": SCENE, "动画": MOTION, "特效": MOTION, "徽章": ICON, "道具": ICON}
REF = {"界面": "PVZ-UI", "组件": "PVZ-UI", "卡牌": "PVZ-UI", "场景": "PVZ-LAWN",
       "角色": "PVZ-CAST", "原画": "PVZ-CAST", "动画": "PVZ-MOTION", "特效": "PVZ-MOTION",
       "徽章": "PVZ-ALMANAC", "道具": "PVZ-ALMANAC"}
UI_SUBJECTS = {
    "title": ("标题", "title.png"), "new-slots": ("档位 · 新战役", "new-slots.png"),
    "continue-slots": ("档位 · 继续／禁用态", "continue-slots.png"),
    "slot-overwrite": ("档位覆盖确认", "slot-overwrite.png"), "import-slot": ("导入目标档位", "import-slot.png"),
    "import-picker": ("导入文件选择器", "import-picker.png"), "seeds": ("种子台 · 满阵容", "seeds.png"),
    "seeds-empty": ("种子台 · 空阵容／禁用", "seeds-empty.png"),
    "battle": ("普通关战斗 HUD", "battle.png"), "boss-hud": ("Boss 战斗 HUD", "giant.png"),
    "toolbag": ("战术背包 · 满容量", "kit.png"), "pause": ("战斗暂停", "pause.png"),
    "pause-shop": ("商店暂停", "pause-shop.png"), "quit-confirm": ("退出确认", "quit-confirm.png"),
    "shop": ("补给铺", "shop.png"), "shop-long": ("补给铺 · 长说明", "shop-long.png"),
    "shop-catalog": ("购物目录", "shop-catalog.png"), "shop-sold": ("补给铺 · 锁定／售罄", "shop.png"),
    "shop-abilities": ("补给铺 · 能力列表滚动", ""), "shop-abilities-empty": ("补给铺 · 能力列表空态", ""),
    "shop-trade": ("补给铺 · 条件出售", ""),
    "reward": ("普通关奖励", "reward.png"), "reward-boss": ("金色奖励", "reward-boss.png"),
    "dev-menu": ("开发者主菜单", "dev-menu.png"), "dev-products": ("开发者商品浏览", "developer-products.png"),
    "dev-hover": ("开发者商品悬停", "developer-hover.png"), "dev-owned": ("开发者已领取／禁用", "developer-owned.png"),
    "dev-empty": ("开发者搜索空结果", "developer-empty.png"), "dev-zombies": ("开发者僵尸浏览", "developer-zombies.png"),
    "dev-boss": ("开发者 Boss 浏览", "developer-bosses.png"), "defeat": ("失败战报", ""),
    "defeat-empty": ("失败战报 · 初关／零徽章", ""), "victory": ("最终胜利结算", "victory.png"),
}
SCENES = {
    "lawn": ("近景草坪", "battle.png"), "seed-room": ("温室背景", "seeds.png"),
    "shop-room": ("补给铺背景", "shop.png"), "reward-room": ("奖励背景", "reward.png"),
    "title-garden": ("标题庭院主画", ""), "porch": ("失守门廊背景", ""), "aftermath": ("终局暮色背景", ""), "dawn": ("胜利天亮背景", ""),
}
COMPONENTS = {
    "wood-sign": ("雕字木牌", "new-slots.png"), "button-primary": ("主要木按钮", "title.png"),
    "button-secondary": ("次要木按钮", "seeds.png"), "button-disabled": ("禁用木按钮", "seeds-empty.png"),
    "button-focus": ("键盘焦点状态", "button-focus.png"), "card-white": ("普通卡框", "reward.png"),
    "card-blue": ("精良卡框", "reward.png"), "card-purple": ("稀有卡框", "reward.png"),
    "card-gold": ("传说卡框", "reward-boss.png"), "roster-slot": ("空种子槽", "seeds-empty.png"),
    "bag-slot": ("战术袋收纳槽", "kit.png"), "sell-stamp": ("售罄章", "shop.png"),
    "lock-stamp": ("锁定章", "shop.png"), "selected-stamp": ("选中标徽", "reward.png"),
    "catalog-scroll": ("商品滚动条", "developer-products.png"), "catalog-filter": ("分类选择器", "developer-products.png"),
    "hover-card": ("悬停卡片", "developer-hover.png"), "tooltip": ("提示气泡", "tooltip.png"),
    "shop-item-tip": ("补给铺 · 商品悬浮窗", ""), "shop-ability-tip": ("补给铺 · 能力悬浮窗", ""),
    "shop-bag-tip": ("补给铺 · 背包悬浮窗", ""),
    "report-badge": ("失败战报徽章槽", ""),
    "writer-warning-tile": ("作家 · 单株危险框", ""),
    "writer-warning-row": ("作家 · 整行危险框", ""),
    "catalog-entry": ("开发者图册 · 条目底板及选中章", ""),
    "catalog-folio": ("开发者图册 · 毛毡与皮革双面板", ""),
}
MOTIONS = {
    "breach": ("普通僵尸完整入屋", ""), "breach-armor": ("路障／铁桶入屋", ""),
    "breach-special": ("特殊僵尸入屋", ""), "breach-boss": ("Boss 入屋", ""),
    "breach-cone": ("路障整装入屋", ""), "breach-bucket-worn": ("破损铁桶入屋", ""),
    "worker-surface": ("帮工出土、握镐与掉装备", ""),
    "breach-imp": ("小鬼入屋", ""), "breach-gargantuar": ("巨人持锤入屋", ""),
    "breach-newspaper": ("报纸僵尸持报入屋", ""),
    "breach-newspaper-angry": ("暴走报纸僵尸空手入屋", ""),
    "breach-dancer": ("舞王转身入屋", ""), "breach-backup-dancer": ("伴舞转身入屋", ""),
    "breach-winged": ("翼人收翼着地后入屋", ""),
    "breach-vaulter-held": ("撑杆僵尸 · 持杆进屋", ""),
    "breach-vaulter-spent": ("撑杆僵尸 · 弃杆后进屋", ""),
    "breach-football": ("橄榄球僵尸 · 完整护具入屋", ""),
    "breach-football-damaged": ("橄榄球僵尸 · 破损护具入屋", ""),
    "breach-exploder": ("自爆僵尸 · 跨槛与背向入屋", ""),
    "breach-writer": ("作家 · 合书跨槛与入屋", ""),
    "report-reveal": ("失守战报入场", ""), "walker-walk": ("普通三帧步态与撕咬", ""),
    "walker-gear-drop": ("破损装备脱落", ""), "imp-walk": ("小鬼步态", ""),
    "pole-vault": ("撑杆腾跃", ""), "football-run": ("橄榄球步态切换", ""),
    "explode-walk": ("自爆僵尸步态", ""), "gargantuar": ("巨人搬锤／蓄力／砸击", ""),
    "winged": ("翼人振翅／空投", ""), "dancer": ("舞王与伴舞", ""),
    "miner": ("矿工钻地、出土与掉头", ""), "newspaper": ("报纸破损、惊愕和愤怒", ""),
    "writer-single": ("作家随机划除单株", ""), "writer-row": ("作家整行划除", ""),
    "seed-hover": ("种子悬停与回弹", ""), "seed-fly": ("种子飞入／编队拖动", ""),
    "shop-refresh": ("换架与刷新", ""), "shop-buy": ("购买、售罄与锁定", ""),
    "sun-fly": ("阳光拾取飞行", ""), "coin-fly": ("金币飞行与滚动", ""), "scene-switch": ("场景切换", ""),
    "leaf": ("环境飘叶", ""), "plant-shot": ("植物攻击与回弹", ""), "enemy-death": ("受击及死亡", ""),
    "corn-flight": ("玉米投手 · 抛射、翻转和影子", ""),
    "chomper-swallow": ("大嘴花 · 捕食、消化和恢复", ""),
    "chomper-slow": ("大嘴花 · 细嚼慢咽的范围咬击", ""),
    "wallnut-wear": ("坚果 · 完整、带裂纹、重损", ""),
    "thorn-wear": ("尖刺坚果 · 受损与缺角", ""),
    "pumpkin-wear": ("南瓜罩 · 裂纹、护盾条和破裂", ""),
}
EXTRA_STATES = {
    "worker_conehead_damaged": "路障帮工 · 损坏", "worker_buckethead_damaged": "铁桶帮工 · 损坏",
    "conehead_unarmored": "路障 · 装备掉落后", "buckethead_unarmored": "铁桶 · 装备掉落后",
    "worker_conehead_unarmored": "路障帮工 · 装备掉落后", "worker_buckethead_unarmored": "铁桶帮工 · 装备掉落后",
    "miner_buried": "矿工 · 地下穿行", "miner_emerging": "矿工 · 露灯与出土",
    "miner_swing": "矿工 · 挥镐命中", "gargantuar_windup": "巨人 · 举锤蓄力",
    "gargantuar_impact": "巨人 · 砸击", "winged_airdrop": "翼人 · 空投",
    "dancer_summon": "舞王 · 召唤", "backup_dancer_walk": "伴舞 · 走路第二帧",
    "writer_swing": "作家 · 落笔", "imp_airborne": "小鬼 · 被巨人投出",
    "pole_vault_airborne": "撑杆僵尸 · 腾空收腿",
}
CUSTOM = {
    "ui:defeat": "r01/after/defeat-report.png", "ui:defeat-empty": "r01/after/defeat-empty-800.png",
    "scene:porch": "r01/after/defeat-report-threshold.png", "scene:aftermath": "r01/after/defeat-report.png",
    "component:report-badge": "r07/after/small/defeat-many-scrolled.png",
    "motion:report-reveal": "r01/after/breach.avi", "ui:victory": "r01/after/victory.png",
    "scene:dawn": "r01/after/victory.png", "ui:shop": "r17/after/shop-opening.png",
    "ui:shop-long": "r17/after/shop-standard-long.png", "ui:shop-sold": "r17/after/shop-sold.png",
    "ui:shop-abilities": "r17/after/shop-build-many.png", "ui:shop-abilities-empty": "r17/after/shop-build-empty.png",
    "ui:shop-trade": "r17/after/shop-sale-used.png",
    "component:shop-item-tip": "r17/after/shop-lock-long.png", "component:shop-ability-tip": "r17/after/shop-owned-tip.png",
    "component:shop-bag-tip": "r17/after/shop-bag-tip.png",
    "component:sell-stamp": "r16/after/shop-sold.png", "component:lock-stamp": "r16/after/shop-lock-long.png",
    "motion:shop-buy": "r16/after/shop.avi", "motion:shop-refresh": "r16/after/shop.avi",
    "ui:reward": "r03/after/reward.png",
    "ui:pause": "r01/after/pause.png", "ui:pause-shop": "r01/after/pause-shop.png",
    "ui:dev-products": "r04/after/developer-products.png", "ui:dev-hover": "r04/after/developer-hover.png",
    "ui:dev-owned": "r04/after/developer-owned.png", "ui:dev-empty": "r04/after/developer-empty.png",
    "ui:dev-zombies": "r04/after/developer-zombies.png", "ui:dev-boss": "r04/after/developer-bosses.png",
    "component:catalog-entry": "r04/after/developer-products.png",
    "component:catalog-folio": "r04/after/developer-products.png",
    "component:catalog-scroll": "r05/after/small/developer-products.png",
    "component:catalog-filter": "r05/after/small/developer-filter.png",
    "component:hover-card": "r04/after/developer-hover.png",
    "ui:title": "r02/after/title.png", "scene:title-garden": "r02/after/title.png",
    "ui:battle": "r02/after/battle.png", "scene:lawn": "r02/after/battle.png",
    "motion:breach": "r02/after/porch-normal.avi", "motion:breach-cone": "r02/after/porch-conehead.avi",
    "motion:breach-bucket-worn": "r02/after/porch-buckethead_damaged.avi",
    "motion:worker-surface": "r02/after/worker-surface.avi",
    "motion:breach-imp": "r02/after/porch-imp.avi", "motion:breach-gargantuar": "r02/after/porch-gargantuar.avi",
    "motion:newspaper": "r04/after/newspaper-and-mower.avi",
    "motion:breach-newspaper": "r04/after/porch-newspaper.avi",
    "motion:breach-newspaper-angry": "r04/after/porch-newspaper_angry.avi",
    "motion:dancer": "r05/after/dance.avi",
    "motion:zombie:dancer": "r05/after/dance.avi",
    "motion:zombie:backup_dancer": "r05/after/dance.avi",
    "motion:breach-dancer": "r05/after/porch-dancer.avi",
    "motion:breach-backup-dancer": "r05/after/porch-backup_dancer.avi",
    "zombie-state:dancer_summon": "r05/after/dance-arrival.png",
    "zombie-state:backup_dancer_walk": "r05/after/dance-walk.png",
    "effect-motion:dance-floor": "r05/after/dance.avi",
    "motion:winged": "r06/after/winged.avi",
    "motion:zombie:winged": "r06/after/winged.avi",
    "motion:breach-winged": "r06/after/porch-winged.avi",
    "zombie-state:winged_airdrop": "r06/after/winged-drop.png",
    "effect-motion:winged-parachute": "r06/after/winged.avi",
    "motion:pole-vault": "r07/after/vaulter.avi",
    "motion:zombie:pole_vault": "r07/after/vaulter.avi",
    "motion:breach-vaulter-held": "r07/after/porch-pole_vault.avi",
    "motion:breach-vaulter-spent": "r07/after/porch-pole_vault_no_pole.avi",
    "zombie-state:pole_vault_airborne": "r07/after/vaulter-midair.png",
    "effect-motion:vault-pole-drop": "r07/after/vaulter.avi",
    "motion:football-run": "r08/after/football.avi",
    "motion:zombie:football": "r08/after/football.avi",
    "motion:breach-football": "r08/after/porch-football.avi",
    "motion:breach-football-damaged": "r08/after/porch-football-damaged.avi",
    "motion:breach-exploder": "r08/after/porch-exploder.avi",
    "effect-motion:football-helmet-chip": "r08/after/football.avi",
    "motion:breach-writer": "r09/after/porch-writer.avi",
    "motion:miner": "r09/after/miner.avi",
    "motion:zombie:miner": "r09/after/miner.avi",
    "motion:zombie:writer": "r09/after/writer-row.avi",
    "zombie-state:miner_buried": "r09/after/miner-tunnel.png",
    "zombie-state:miner_emerging": "r09/after/miner-rise.png",
    "zombie-state:miner_swing": "r09/after/miner-hit.png",
    "effect-motion:miner-soil": "r09/after/miner.avi",
    "component:writer-warning-tile": "r10/after/writer-edge-ink.png",
    "component:writer-warning-row": "r10/after/writer-row-warning.png",
    "motion:plant-shot": "r10/after/plain.avi",
    "motion:plant:peashooter": "r10/after/plain.avi",
    "motion:plant:starfruit": "r10/after/ice.avi",
    "effect-motion:bullet-impact": "r10/after/plain.avi",
    "effect-motion:pea-fire": "r10/after/fire.avi",
    "effect-motion:pea-ice": "r10/after/ice.avi",
    "effect-motion:star-fire": "r10/after/fire.avi",
    "effect-motion:star-ice": "r10/after/ice.avi",
    "effect-motion:writer-ink": "r10/after/writer-single.avi",
    "motion:corn-flight": "r11/after/butter-top.avi",
    "motion:plant:corn_thrower": "r11/after/normal.avi",
    "effect-motion:corn-impact": "r11/after/normal.avi",
    "effect-motion:corn-butter-contact": "r11/after/butter.avi",
    "effect-motion:corn-popcorn-contact": "r11/after/popcorn.avi",
    "effect-motion:frost-butter-burn": "r11/after/butter.avi",
    "motion:plant:squash": "r12/after/squash.avi",
    "effect-motion:squash": "r12/after/squash.avi",
    "effect-motion:cherry": "r12/after/cherry.avi",
    "effect-motion:cherry-echo": "r12/after/cherry.avi",
    "effect-motion:cherry-nuke": "r12/after/nuke.avi",
    "effect-motion:mine": "r12/after/mine.avi",
    "effect-motion:fire-row": "r13/after/fire.avi",
    "effect-motion:pepper-afterheat": "r13/after/fire.avi",
    "effect-motion:ice-row": "r13/after/ice.avi",
    "effect-motion:melon": "r13/after/meteor.avi",
    "motion:plant:chomper": "r14/after/chomp.avi",
    "motion:plant:wallnut": "r14/after/guards.avi",
    "motion:chomper-swallow": "r14/after/chomp.avi",
    "motion:chomper-slow": "r14/after/slow.avi",
    "motion:wallnut-wear": "r14/after/guards.avi",
    "motion:thorn-wear": "r14/after/guards.avi",
    "motion:pumpkin-wear": "r14/after/guards.avi",
    "effect-motion:seed-placement": "r15/after/planting.avi",
    "effect-motion:shovel": "r15/after/dug.avi",
    "effect-motion:plant-eaten": "r15/after/bite.avi",
    "effect-motion:newspaper-paper": "r03/after/newspaper-and-mower.avi",
    "effect-motion:mower": "r03/after/newspaper-and-mower.avi",
    "zombie-state:worker_conehead_damaged": "r02/after/fitted-damage.png",
    "zombie-state:worker_buckethead_damaged": "r02/after/fitted-damage.png",
}
FIELDS = ("id", "名称", "分类", "原版参考", "初始评分", "当前评分", "初始维度", "当前维度",
          "严重缺陷", "具体扣分", "已完成优化", "下一轮", "修改前", "当前证据", "证据位置", "验收")

def score(raw, kind):
    if not raw:
        return None, []
    values = [float(x) for x in raw.split("/")]
    weights = WEIGHTS[kind]
    if len(values) != len(weights) or any(not 0 <= x <= 10 for x in values):
        raise ValueError(f"Bad dimensions: {kind}: {raw}")
    return sum(x * w for x, w in zip(values, weights)) / 100, values

def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("--check", action="store_true", help="Exit nonzero while any project is below target or unreviewed")
    args = cli.parse_args()
    catalog = json.loads((ROOT / "data" / "baseline.json").read_text(encoding="utf-8"))
    index = json.loads(GALLERY.read_text(encoding="utf-8")) if GALLERY.is_file() else {}
    latest = json.loads(R02_GALLERY.read_text(encoding="utf-8")) if R02_GALLERY.is_file() else {}
    r03 = json.loads(R03_GALLERY.read_text(encoding="utf-8")) if R03_GALLERY.is_file() else {}
    r04 = json.loads(R04_GALLERY.read_text(encoding="utf-8")) if R04_GALLERY.is_file() else {}
    r05 = json.loads(R05_GALLERY.read_text(encoding="utf-8")) if R05_GALLERY.is_file() else {}
    r06 = json.loads(R06_GALLERY.read_text(encoding="utf-8")) if R06_GALLERY.is_file() else {}
    r07 = json.loads(R07_GALLERY.read_text(encoding="utf-8")) if R07_GALLERY.is_file() else {}
    r08 = json.loads(R08_GALLERY.read_text(encoding="utf-8")) if R08_GALLERY.is_file() else {}
    r09 = json.loads(R09_GALLERY.read_text(encoding="utf-8")) if R09_GALLERY.is_file() else {}
    with (DOC / "reviewed.csv").open(encoding="utf-8-sig", newline="") as file:
        reviewed = {row["id"]: row for row in csv.DictReader(file)}
    all_rows = {}

    def add(key, name, group, baseline=""):
        capture = CUSTOM.get(key, f"baseline/{baseline}" if baseline else "")
        glyph = key.split(":")
        new_card = (glyph[:2] == ["card", "passive"] and glyph[2] in ["star_fire", "cold_star"])
        new_icon = key in {"passive:star_fire", "passive:cold_star"}
        current_gallery = key in latest and (key in R02_PORTRAITS or new_card or new_icon)
        position = (latest if current_gallery else index).get(key, {})
        r03_subject = key.startswith("card:") or key in R03_PORTRAITS or (glyph[0] == "passive" and glyph[1] in R03_EMBLEMS)
        corn_emblem = (glyph[0] == "passive" and glyph[1] in R04_EMBLEMS) or (
            glyph[:2] == ["card", "passive"] and glyph[2] in R04_EMBLEMS)
        impact_emblem = (glyph[0] == "passive" and glyph[1] in R05_EMBLEMS) or (
            glyph[:2] == ["card", "passive"] and glyph[2] in R05_EMBLEMS)
        signal_emblem = (glyph[0] == "passive" and glyph[1] in R06_EMBLEMS) or (
            glyph[:2] == ["card", "passive"] and glyph[2] in R06_EMBLEMS)
        if key in r09 and key in R09_PORTRAITS:
            position = r09[key]
            capture = f"r09/after/gallery/{position['png']}"
        elif key in r08 and key in R08_PORTRAITS:
            position = r08[key]
            capture = f"r08/after/gallery/{position['png']}"
        elif key in r07 and key in R07_PORTRAITS:
            position = r07[key]
            capture = f"r07/after/gallery/{position['png']}"
        elif key in r06 and (signal_emblem or key == "zombie:winged"):
            position = r06[key]
            capture = f"r06/after/gallery/{position['png']}"
        elif key in r05 and (impact_emblem or key in {"zombie:dancer", "zombie:backup_dancer"}):
            position = r05[key]
            capture = f"r05/after/gallery/{position['png']}"
        elif corn_emblem and key in r04:
            position = r04[key]
            capture = f"r04/after/gallery/{position['png']}"
        elif r03_subject and key in r03:
            position = r03[key]
            capture = f"r03/after/gallery/{position['png']}"
        elif position:
            folder = "r02/after/gallery" if current_gallery else "baseline/gallery"
            capture = f"{folder}/{position['png']}"
        if not capture or not (ART / capture).is_file():
            capture = ""
        all_rows[key] = {"id": key, "名称": name, "分类": group, "原版参考": REF[group],
                         "当前证据": capture, "证据位置": f"第 {position['slot']} 格" if position else ""}

    for prefix, group, mapping in [("ui", "界面", UI_SUBJECTS), ("scene", "场景", SCENES),
                                       ("component", "组件", COMPONENTS), ("motion", "动画", MOTIONS)]:
        for id_, (name, file) in mapping.items():
            add(f"{prefix}:{id_}", name, group, file)
    for group, directory in [("plant-src", "plants"), ("zombie-src", "zombies")]:
        for file in sorted((ROOT / "assets" / "portraits_v2" / directory).glob("*.png")):
            name = catalog["plants"].get(file.stem, {}).get("name", file.stem)
            add(f"{group}:{file.stem}", name, "原画")
    for id_, plant in catalog["plants"].items():
        add(f"motion:plant:{id_}", f"{plant['name']} · 待机/攻击/消失", "动画")
    for id_, name, _ in catalog["tuning"]["DEVELOPER_ZOMBIE_CHOICES"]:
        add(f"zombie:{id_}", name, "角色")
        add(f"motion:zombie:{id_}", f"{name} · 移动/攻击/受击/离场", "动画")
    add("zombie:backup_dancer", "伴舞僵尸", "角色")
    for id_ in ("conehead_damaged", "buckethead_damaged", "newspaper_angry", "newspaper_surprised",
                "pole_vault_no_pole", "football_damaged", "writer_writing"):
        localized = {"pole_vault_no_pole": "撑杆僵尸 · 弃杆后", "football_damaged": "橄榄球僵尸 · 破损护具"}
        add(f"zombie-state:{id_}", localized.get(id_, id_), "角色")
    for id_, name in EXTRA_STATES.items():
        add(f"zombie-state:{id_}", name, "角色")
    for kind, mapping, group in [("passive", "passives", "徽章"), ("item", "items", "道具")]:
        for id_, entry in catalog[mapping].items():
            add(f"{kind}:{id_}", entry["name"], group)
            for grade in entry["rarities"]:
                add(f"card:{kind}:{id_}:{grade}", f"{entry['name']} · {catalog['rarity_names'][grade]}", "卡牌")
    for file in sorted((ROOT / "assets" / "effects").glob("*.png")):
        add(f"effect-src:{file.stem}", file.stem, "道具" if file.stem.startswith("item_") else "特效")

    for key, name in {
        "pea-fire": "火焰豌豆与燃烧", "pea-ice": "寒冰豌豆与减速",
        "star-fire": "火焰星星", "star-ice": "寒星", "corn-impact": "玉米粒命中",
        "corn-butter-contact": "黄油命中与贴帽", "corn-popcorn-contact": "爆米花落地和弹起",
        "mint": "薄荷无敌描边", "cherry": "樱桃爆炸", "cherry-echo": "樱桃余震",
        "cherry-nuke": "樱桃核弹扩散", "mine": "地雷爆炸与十字覆盖",
        "fire-row": "辣椒火焰", "pepper-afterheat": "辣椒余温地面", "ice-row": "辣椒寒霜", "squash": "窝瓜扑击",
        "melon": "陨石西瓜", "winged-parachute": "翼人空降", "miner-soil": "矿工土丘与矿镐",
        "newspaper-paper": "报纸碎片", "vault-pole-drop": "撑杆落地与退场", "shovel": "铲除", "mower": "小推车过道",
        "football-helmet-chip": "橄榄球头盔破片",
        "frost-butter-burn": "冷冻、黄油、燃烧状态重叠", "bullet-impact": "普通弹体命中与消散",
        "writer-ink": "作家落墨与碎片", "seed-placement": "种植格与叶粒子",
        "plant-eaten": "植物被咬倒 · 叶片与残根",
        "dance-floor": "舞王集结・脚下灯光",
    }.items():
        add(f"effect-motion:{key}", name, "特效")
    unknown = set(reviewed) - set(all_rows)
    if unknown:
        raise ValueError(f"Unknown review IDs: {sorted(unknown)}")
    count = {"达标待全局复查": 0, "低于门槛": 0, "已取证待评级": 0, "待取证": 0}
    for key, row in all_rows.items():
        record = reviewed.get(key, {})
        if record.get("当前证据") and record["当前证据"] != row["当前证据"]:
            row["证据位置"] = ""
        row.update({field: value for field, value in record.items() if field != "id" and value})
        initial, _ = score(row.get("初始维度", ""), row["分类"])
        current, axes = score(row.get("当前维度", ""), row["分类"])
        if initial is not None:
            row["初始评分"] = f"{initial:.2f}"
        if current is None:
            state = "已取证待评级" if row["当前证据"] else "待取证"
        else:
            if not row["当前证据"] or not (ART / row["当前证据"]).is_file() or not row.get("具体扣分"):
                raise ValueError(f"Missing reviewed evidence or reasons: {key}")
            row["当前评分"] = f"{current:.2f}"
            state = "达标待全局复查" if current >= 9.0 and min(axes) >= 8.5 and row.get("严重缺陷") != "有" else "低于门槛"
        row["验收"] = state
        count[state] += 1
    with (DOC / "inventory.csv").open("w", newline="", encoding="utf-8-sig") as file:
        output = csv.DictWriter(file, fieldnames=FIELDS)
        output.writeheader()
        output.writerows(all_rows.values())
    print(json.dumps({"total": len(all_rows), **count}, ensure_ascii=False))
    if args.check and count["达标待全局复查"] != len(all_rows):
        raise SystemExit(1)

if __name__ == "__main__":
    main()
