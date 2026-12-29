# Godot 美术评分与验收

[逐项总表](inventory.csv) · [前 50 项实机首评](top50-audit.md) · [人工复核原始记录](reviewed.csv) · [初始运行证据](../../captures/art-review/baseline/) · [最新进度](#本批复评进度)

## 评分规则

以 2009 原版 PC 的正式美术为 10 分锚点。9 分是成品门槛；**总分至少 9.00、每个维度至少 8.5，而且没有明显溢出、拉伸、拼接、遮挡、画风割裂或占位**，三项须同时满足。按未四舍五入的加权结果判定。某个项目达标后仍保留最终全局复查。没有可用证据的项目留空；有图但未逐项审阅的项目写为「已取证待评级」。

| 类别 | 表中各维度从左至右 |
| --- | --- |
| 界面、组件、卡牌 | 构图 20%／可读性 20%／材质 20%／风格 15%／交互 15%／完成度 10% |
| 角色、原画 | 比例 20%／绘画 25%／辨识 15%／色光 15%／结构和装备 15%／风格 10% |
| 场景 | 构图 25%／绘画 25%／色光 20%／角色融合 20%／氛围 10% |
| 动画、特效 | 动作 25%／连贯 25%／空间 20%／反馈 15%／演出 15% |
| 单张徽章、道具图标 | 剪影 25%／绘画 25%／色光 20%／风格 20%／边缘和细节 10%；卡框及交互另按卡牌评分 |

每条记录以稳定 ID 对齐。原画、运行中的角色、对应动画各自保留一行；原画总表包含部分旧源图，供查风格和核对是否启用。「当前证据」相对 `captures/art-review/`；图页中的格子从左上开始逐行数。静态图只作静态评分的依据。超过一档的素材组合、商店和开发者界面中的同一图标，仍可按具体使用状态分别记分。

排期从最低的已有当前评分开始。当前总分已到 9.00 的项目暂缓修改；缺证据项先取证，不按零分排序。若低分公共组件与高分项目共用，先定位实际出现问题的使用入口，再决定改动范围。

低分项整改及复评分阶段写入本表；到达整体门槛后集中交付，避免逐项打断验收。

## 原版参考

- **PVZ-LAWN / PVZ-UI / PVZ-CAST**：[PopCap 官方 Steam 页面](https://store.steampowered.com/app/3590/)及其[白天关卡实图](https://shared.akamai.steamstatic.com/store_item_assets/steam/apps/3590/0000008164.1920x1080.jpg)。主要比较用色、角色剪影、画面可读性与贴地；肉鸽商店、开发者界面的具体信息布局按自身需求判断。
- **PVZ-ALMANAC**：[同一官方页面中的图鉴介绍和原版游戏画面](https://store.steampowered.com/app/3590/#about-)，配合白天战斗的种子卡参考。原版没有同构的被动系统，徽章比较的是符号辨识与绘制水准。
- **PVZ-MOTION**：[Steam 上的原版演示和运行画面](https://store.steampowered.com/app/3590/)；失守叙事对应[原版 PC 实机失守片段索引](https://game-over-dex.fandom.com/wiki/Plants_vs._Zombies)。后者是社区保留的原版画面索引。项目保留自己的木质庭院风格与结算信息。

## 第一轮：终局画面与高频界面

- 改前：正常战场近景已铺满，门廊僵尸的身高约只有画面门洞的一半，脚下阴影与迈步对不齐；失守页由草坪、长木按钮和一行统计组成。见 [旧门廊](../../captures/art-review/r01/before/lawn-breach-porch.png) 和 [旧失守页](../../captures/art-review/r01/before/lawn-breach.png)。
- 改后：左右分景的失守战报，列出关卡、时长、击退、种植、拾取阳光、余额与徽章，主按钮回到种子台。风声、脚步与转场音色跟着演出走；新角色步态、暖边光、接触影、推镜和门槛回遮写在演出层。资料中注明入屋转身中间帧和其他入侵者仍待优化。看 [战报](../../captures/art-review/r01/after/defeat-report.png)、[跨槛](../../captures/art-review/r01/after/defeat-report-threshold.png)、[实机录像](../../captures/art-review/r01/after/breach.avi)。
- 同轮审查发现胜利页也用了两条过宽木按钮，商店名价相挤。胜利页改成天亮战报；商店将名字、金币、数值和售罄章分层，原购买、刷新和锁定流程照旧。见 [胜利](../../captures/art-review/r01/after/victory.png)、[商店](../../captures/art-review/r01/after/shop.png)。

- 开发者无结果页有真实凹槽、图册与「清除筛选」入口；暂停将继续游戏、存档、设置和离开分组，保留原功能。见 [800×480 空状态](../../captures/art-review/r01/after/small/developer-empty.png) 和 [暂停菜单](../../captures/art-review/r01/after/pause.png)。

- 战斗动态单独留证：[作家整行划除](../../captures/art-review/r01/after/writer-row.avi) 和 [作家随机划除单株](../../captures/art-review/r01/after/writer-single.avi)。两段使用实际战斗时间，由碰撞和跨过格线正常触发。

## 第二轮：标题、装备与过门

- [标题大窗](../../captures/art-review/r02/after/title.png) / [小窗](../../captures/art-review/r02/after/small/title.png)：全景庭院、左侧菜单与角色接触阴影。豌豆射手的脸只保留喷射管。开始战役、继续战役、窗口按钮与 F11 保持可用。
- [装备完整](../../captures/art-review/r02/after/fitted-battle.png) / [装备破损](../../captures/art-review/r02/after/fitted-damage.png)：路障、铁桶和矿镐画进整身姿势。攻击部位、头盔门槛和碰撞盒照旧。矿工帮工沿原线路出土并向右，完整、破损、脱盔的握持都可在[帮工动态录像](../../captures/art-review/r02/after/worker-surface.avi)对照。
- 失守过场独立取证：[普通僵尸](../../captures/art-review/r02/after/porch-normal.avi)、[路障](../../captures/art-review/r02/after/porch-conehead.avi)、[破损铁桶](../../captures/art-review/r02/after/porch-buckethead_damaged.avi)、[小鬼](../../captures/art-review/r02/after/porch-imp.avi)、[巨人](../../captures/art-review/r02/after/porch-gargantuar.avi)。普通版补了四张跨槛和转身姿势；装备版把帽子画进背向姿态；巨人和小鬼按尺寸调整进门动作。剩余可触发失守的特殊敌人继续分项取证。
- [战斗实图](../../captures/art-review/r02/after/battle.png)：右侧改成灰色沥青，棋盘对比稍降，格子和点击边界仍对齐。
- [火星、寒星图页](../../captures/art-review/r02/after/gallery/emblems-02.png)：同轮实审 95 种被动徽章和 16 种主动道具。两个只靠颜色区分的星徽重画成火尾和冰棱。粗边割草机、过饱和商店徽章、低对比被动组合排入下一轮。

## 第三轮：握持、三线裂荚、名牌和徽章

- **报纸僵尸**：[持报](../../captures/art-review/r03/after/newspaper-reading.png)、[惊愕](../../captures/art-review/r03/after/newspaper-surprised.png)、[暴走](../../captures/art-review/r03/after/newspaper-rage.png)分别使用同一角色的完整姿势。实测按原伤害门槛掉纸、原地停顿，随后按原倍率加速、缩短咬击间隔。门槛处保持手里的报纸，进屋时由门板和门洞回遮：[录像](../../captures/art-review/r03/after/newspaper-porch.avi)。跑步两帧切换仍看得出，缺一张门槛转身中间姿势；无报纸入屋已接好专用图，未独立录制。
- **三线裂荚**：[旧原画图页](../../captures/art-review/r02/after/gallery/plants-01.png) → [三个新形态](../../captures/art-review/r03/after/gallery/plants-01.png)。后方只有一个喷管；前方三颗头上下错开，分别用单发、双发或机枪的管束。未加嘴线。实际确认[种植栏和战场](../../captures/art-review/r03/after/split-pea-battle.png)、落点预览、续档采用相同机枪组合图；头盔和绿草的明暗仍可拉开。
- **卡面**：[改前第 1 页](../../captures/art-review/r02/after/gallery/cards-01.png) → [改后第 1 页](../../captures/art-review/r03/after/gallery/cards-01.png)。共享组件把标题拉离角饰，给商店价格单独留行。实查四页 96 张：长标题和金色卡名已留出空间，同时找出了体量过小的玉米、黄油图标和时效副标遮角色的问题。[800×480 店铺](../../captures/art-review/r03/after/small/shop.png) / [奖励](../../captures/art-review/r03/after/small/reward.png)完成真实选中、售罄、分页及购买检查。
- **割草机与六枚徽章**：图页 [1](../../captures/art-review/r03/after/gallery/emblems-01.png)、[2](../../captures/art-review/r03/after/gallery/emblems-02.png)、[3](../../captures/art-review/r03/after/gallery/emblems-03.png)、[4](../../captures/art-review/r03/after/gallery/emblems-04.png)。割草机静止帧完整落在画面内；[战斗录像](../../captures/art-review/r03/after/newspaper-and-mower.avi)验证动画、落影、单行清扫和退出。小车仍需更清楚的轮胎转动；零元购票簿与背水一战闪电还有小尺寸细节可减。

第三轮结束时，762 项里 **27 项达标待全局复查、268 项低于门槛、386 项有证据待评级、81 项待取证**。本轮给出分项记录，保留原始低分和改前图，不据出图数量提前结案。

## 第四轮：开发者图册、玉米徽章、报纸僵尸过门转身

- **开发者图册**：[改前商品](../../captures/art-review/r04/before/developer-products.png) → [改后商品](../../captures/art-review/r04/after/developer-products.png)。左栏用木框深绿毛毡，右栏用细缝皮革，底板边角由九宫格保留；悬停时图标轻微放大，角章标出选中，已领取时按钮显示「已拥有」。实测默认 319 张被动卡、空结果、分类、滚动、双击发放和两种尺寸：[小窗空结果](../../captures/art-review/r04/after/small/developer-empty.png)、[已拥有](../../captures/art-review/r04/after/developer-owned.png)、[僵尸属性](../../captures/art-review/r04/after/developer-zombies.png)、[小窗 Boss](../../captures/art-review/r04/after/small/developer-bosses.png)。切回战斗实测三只铁桶放入指定行。小窗右栏短正文下方仍留较大的空位；滚动卡数多时滑块偏短。
- **五枚玉米徽章**：[旧卡面](../../captures/art-review/r03/after/gallery/cards-04.png) → [新卡面](../../captures/art-review/r04/after/gallery/cards-04.png)。饱满籽粒由包叶托住，黄油时间用整块黄油和怀表，多子玉米用三颗分开弹道；丰收季和爆米花也换成独立图。核对了[实际游戏的黄油卡详情](../../captures/art-review/r04/after/developer-corn.png)与[各品质卡面](../../captures/art-review/r04/after/gallery/cards-04.png)。审评新增卡面第 5、6 页；薄暗的土豆副章、颜色撞车的星光图仍排在待修名单。
- **报纸僵尸步态与门槛**：读报和怒跑都添一张脚掌过中线的姿势，实际逐帧采到三种动作。入门拆成上槛、转肩、进暗处三个姿态；持报与暴走各用相应的手部姿势，原有掉纸、原地惊愕与加速保持。看[战斗录像](../../captures/art-review/r04/after/newspaper-and-mower.avi)、[持报入屋](../../captures/art-review/r04/after/porch-newspaper.avi)、[空手入屋](../../captures/art-review/r04/after/porch-newspaper_angry.avi)和[绕门轴的转身帧](../../captures/art-review/r04/after/loss-newspaper-pivot.png)。步骤已分开，空手版伸手到收拳还略跳。
- **素材与制作方向**：使用内置图像生成，按透明图集导入。[玉米徽章](../../assets/ui/corn_badges.png)采用黄色、鼠尾草绿与焦糖纸边，六格预留真透明分隔、强剪影、无文字；[双栏底板](../../assets/ui/field_folio.png)与[卡条](../../assets/ui/field_folio_tile.png)使用正视、浅胡桃木边与暗色哑面内衬，留出叠字空间；[跨槛画片](../../assets/combat/fitted_newspaper_pivot.png)和[步态过渡图](../../assets/combat/fitted_newspaper_passing.png)参照原角色的眼镜、花马甲、旧皮靴，强调贴地的支撑脚及手上报纸有无。

第四轮结束时，765 项里 **36 项达标待全局复查、317 项低于门槛、331 项有证据待评级、81 项待取证**。当前表保留实际画面的扣分，新增条目、两栏底板和暴走过门独立评分。

## 第五轮：舞王放慢换拍、伴舞与过门、低分徽章

- **舞王**：红绒舞服、铜坠、深卷发，战斗和图鉴统一使用新版。领舞换拍跨度从初稿的 21 提到 26 个战斗单位，同样移动距离的换拍频率约降 19%。短过渡维持新帧主体清楚，把旧帧轻淡收掉，配一点肩线晃动，避免两个轮廓在中间同时压满。真实战斗确认咬击、速度、伴舞半血与补位时刻照旧。[最初实机](../../captures/art-review/r05/before/dance.avi) → [新版较快初稿](../../captures/art-review/r05/before/early-cadence/dance.avi) → [放慢版](../../captures/art-review/r05/after/dance.avi)。
- **伴舞**：紫色喇叭裤、黄边与小卷发，单独画三个步态和一张扑咬。缩短的只是战场显示高度，Boss 保持遮挡优先，同组四名的脸更容易同时看见。集结灯只跟随真实入场成员，补位用原三秒计时。舞王、伴舞进入房屋都用专门的转身图：[舞王](../../captures/art-review/r05/after/porch-dancer.avi)、[伴舞](../../captures/art-review/r05/after/porch-backup_dancer.avi)。帧间短过渡已减弱切换，集体队形很紧时仍看得到前后衣袖相叠。
- **徽章与小窗**：土豆连锁、窝瓜落点、樱桃核弹、二次爆破、土豆肥料与金币达人换独立图；看[第 12 页对照](../../captures/art-review/r05/after/gallery/cards-12.png)。新增第 7、12 页逐张复核。开发者图鉴增大下拉行距和最短滚动滑块，实测[小窗展开](../../captures/art-review/r05/after/small/developer-filter.png)及滚轮。
- **素材**：内置图像生成。设计要求为可裁切透明图集，以报纸僵尸的手绘材质为准，舞王穿暗莓红绒西装并戴铜坠，伴舞穿旧紫白边裤，两者按实际地面鞋底对齐。[舞王](../../assets/combat/disco_lead.png) · [伴舞](../../assets/combat/disco_crew.png) · [门槛侧转](../../assets/combat/disco_door.png) · [六枚独立徽章](../../assets/ui/impact_badges.png)。徽章绘制要求 40 像素清楚、低反光、主体用连锁土波、砸地草叶、双果爆星、连续爆光、麻袋土豆和压花金币区分。

第五轮分项：**768 项，41 项达标待复查、366 项低于门槛、284 项已有证据待评级、77 项待取证**。

## 第六轮：翼人、可见空投和进屋

- **翼人战斗**：护目镜、红围巾、背带和铜关节随整身绘制；抬翼、平展、压翼、扑击各有一张。实机用三种翼展与连续俯仰、下方投影呈现浮空。[改前](../../captures/art-review/r06/before/winged-glide.png) → [改后](../../captures/art-review/r06/after/winged-glide.png)；[飞行与空投录像](../../captures/art-review/r06/after/winged.avi)。翼人立绘到 9.06；抬翼和下压之间仍看得出离散换帧。
- **空投**：布伞已和真实落地计时关联。测试战役按原机制触发空投；下落期间免伤，着地恢复攻击判定，原空投间隔和存档字段保持。用测试快照验证空中读档仍用同一落地时刻；[首行路障样例](../../captures/art-review/r06/after/winged-drop-top.png)核对伞面位于种植栏以下。伞面落地收拢；缩小到第一行时绳线仍细。
- **失守演出**：翼人靠近门口时收翼减高、伸靴着地，再侧转、背朝镜头走进暗处。手和鞋会被门板、门框和门槛自然挡住：[门口侧身](../../captures/art-review/r06/after/loss-winged-pivot.png) · [过场录像](../../captures/art-review/r06/after/porch-winged.avi)。实测接回六项数据和再开一轮。
- **徽章**：自动拾取阳光换成收集篮，高危地雷用红帽和警示牌，Boss 猎人用巨人脸和铜准星，超音波豌豆用三道速度线。[第 12 页](../../captures/art-review/r06/after/gallery/cards-12.png) · [第 14 页](../../captures/art-review/r06/after/gallery/cards-14.png)。本轮对第 8、14 页新增独立复核。原道具、被动数值和战斗条件沿用。
- **素材**：使用内置图像生成。绘制要求为布翼通过铜铰链连上飞行背带，四张姿势维持身体锚点，门槛图从制动到背向；布伞沿用略旧的暖黄、灰紫帆布。徽章要求为 32 像素仍可辨的独立剪影。[战斗立绘](../../assets/combat/aviator_flight.png) · [门槛图集](../../assets/combat/aviator_porch.png) · [布伞](../../assets/combat/airdrop_canopy.png) · [四枚徽章](../../assets/ui/signal_badges.png)。

第六轮分项：**769 项，43 项达标待复查、416 项低于门槛、237 项已有证据待评级、73 项待取证**。

## 第七轮：撑杆僵尸与小窗战报徽章

- **撑杆战斗**：[改前实机](../../captures/art-review/r07/before/vaulter-midair.png) → [改后腾空](../../captures/art-review/r07/after/vaulter-midair.png) · [完整动作录像](../../captures/art-review/r07/after/vaulter.avi)。红发带、蓝球衣和运动鞋贯穿持杆与空手；手指绕在杆上，从斜持、触地、收腿到放手使用单独的动作图。杆会独立旋转落下。第一行的腾跃弧度收浅，维持人物体积并给种植栏留出空间；[实图](../../captures/art-review/r07/after/vaulter-top-lane.png)仍看得出首行和其他行的飞越高度不同。实测只跨过第一个坚果，第二个照常啃咬，测试续档保留飞跃中进度和落点。
- **两种失守过场**：[持杆入屋](../../captures/art-review/r07/after/porch-pole_vault.avi) / [弃杆后入屋](../../captures/art-review/r07/after/porch-pole_vault_no_pole.avi)。入屋根据真实的一次性撑杆状态选择正面、侧身与背向步态，门框和门板回遮，战斗计时停在越线瞬间。跨槛后的两种第一步可分别看[带杆](../../captures/art-review/r07/after/loss-pole_vault-pivot.png)和[空手](../../captures/art-review/r07/after/loss-pole_vault_no_pole-pivot.png)。杆转到肩后的姿势仍有跳帧感。
- **小窗徽章**：[改前](../../captures/art-review/r07/before/defeat-small.png) / [改后](../../captures/art-review/r07/after/small/defeat.png) / [13 枚徽章滑到末端](../../captures/art-review/r07/after/small/defeat-many-scrolled.png)。800×480 下将徽章主体放大约三成并压低装饰框亮度；实际点击滚动条、检查[零徽章](../../captures/art-review/r07/after/small/defeat-empty.png)及主按钮。小号金边和复合徽章的细线仍偏密。
- **素材**：三张独立透明图集使用内置图像生成，要求为褪色蓝运动服、砖红发带、旧鞋与略灰绿色皮肤，在背景透明的画格内维持相同角色比例；杆使用红、米白相间的连续杆身，双手绘在杆前。[持杆、空手和咬击](../../assets/combat/vaulter_run.png) · [跃起、放手与单独的杆](../../assets/combat/vaulter_jump.png) · [门槛侧身与背向](../../assets/combat/vaulter_porch.png)。实看[角色图页](../../captures/art-review/r07/after/gallery/zombies-01.png)，带杆立绘 9.11、腾空立绘 9.05，动画 8.72；三项独立计分。

第七轮分项：**773 项，45 项达标待复查、420 项低于门槛、237 项已有证据待评级、71 项待取证**。

## 第八轮：橄榄球冲刺、护具破损与两类失守演出

- **橄榄球战斗**：[改前](../../captures/art-review/r08/before/football-run.png) / [改后](../../captures/art-review/r08/after/football-run.png) · [实机录像](../../captures/art-review/r08/after/football.avi)。完整和破损护具各有三个冲刺姿势，头盔、面罩和肩甲画在整身原画里；碰到植物后双脚撑地，按真实咬击时刻蓄力和前扑。半血时[头盔掉一块碎片](../../captures/art-review/r08/after/football-crack.png)，头盔主体仍留在头上。实测半血前后移速、碰撞盒、攻击和咬击间隔相同；读回半血后的战斗仍显示破损，碎片只出现在第一次受击换装。首行和死亡也单独核对。立绘为 **9.10／9.03**，跑步为 **8.79**；两个长跨步的摆臂还有重复感。
- **完整／破损入屋**：两套橄榄球护具各有跨槛、转肩和背向动作。敲击门槛的脚步比普通僵尸更重。实机验证受击后的破损延续到过场，门框盖住拳套和鞋。看[完整护具](../../captures/art-review/r08/after/porch-football.avi)和[破损护具](../../captures/art-review/r08/after/porch-football-damaged.avi)。
- **自爆僵尸入屋**：[旧过场](../../captures/art-review/r08/before/porch-exploder.avi) → [新过场](../../captures/art-review/r08/after/porch-exploder.avi)。抬脚、侧身、背向走深处各有一张；胸前的包在转背后被身体遮住，暗处能辨出背带与肩侧火星。战斗仍按碰到植物那一格的原规则结算，本轮只重做自爆僵尸入屋。
- **素材**：内置图像生成，要求砖红、乳白的橄榄球护具匹配角色头颈，钉鞋、前后脚和护甲断口跨帧一致；自爆僵尸用低饱和旧背心，正面背带绕至后背，正面道具随转身自然被挡住。[冲刺](../../assets/combat/football_run.png) · [咬击和碎片](../../assets/combat/football_bite.png) · [破损撑脚和蓄咬](../../assets/combat/football_brace.png) · [橄榄球跨槛](../../assets/combat/football_porch.png) · [自爆跨槛](../../assets/combat/exploder_porch.png)。

第八轮分项：**777 项，47 项达标待复查、425 项低于门槛、236 项已有证据待评级、69 项待取证**。

## 第九轮：矿工出土、作家落笔与失守入屋

- **矿工**：[原地表土包](../../captures/art-review/r09/before/miner-lamp.png) → [先露矿灯](../../captures/art-review/r09/after/miner-lamp.png) → [撑起身体](../../captures/art-review/r09/after/miner-rise.png) → [右行和挥镐实机录像](../../captures/art-review/r09/after/miner.avi)。土包在草上，矿灯和脸先从前景土包后露出。第二张起身姿势延续第一次抬头的位置，泥土留在草边逐渐散去；新矿镐在蓄力和[真实命中](../../captures/art-review/r09/after/miner-hit.png)时都在手中。实测原有出土时刻、读档、无敌到可攻击、向右行进及返回另一行。矿工沿右侧退场，所以用这一路径验收。
- **作家**：[原入屋录像](../../captures/art-review/r09/before/porch-writer.avi) → [新入屋录像](../../captures/art-review/r09/after/porch-writer.avi)。从捧着开书走路，到抬脚合书、[夹住书转身](../../captures/art-review/r09/after/loss-writer-pivot.png)、隐入门内，帽子和衣尾贯穿整套动作。战斗中的作家本体随原巨手时刻抬笔、落笔。[随机单株](../../captures/art-review/r09/after/writer-single.avi)和[整排划除](../../captures/art-review/r09/after/writer-row.avi)都实测通过。原巨手仍占较大的画面，单株预提示与笔尖的分层还有空间。
- **素材**：内置图像生成，矿工要求矿灯随帽、木柄在掌心且始终朝右，半蹲起身接同一件工作服。作家要求羽饰与黑金笔可分辨，手握红书；阅读、举笔及跨门槛后合书贯穿同一套灰脸、长衣与鞋。[矿工出土与走路](../../assets/combat/miner_emerge.png) · [挥镐](../../assets/combat/miner_swing.png) · [作家步态及入屋](../../assets/combat/writer_walk_porch.png) · [举笔及落笔](../../assets/combat/writer_ink_pose.png)。[运行图鉴](../../captures/art-review/r09/after/gallery/zombies-01.png)中矿工立绘 9.09、作家立绘 9.07；矿工整段节奏 8.77、作家入屋 8.94，分别记分。

第九轮分项：**780 项，51 项达标待复查、428 项低于门槛、237 项已有证据待评级、64 项待取证**。

## 第十轮：豌豆与杨桃命中、作家目标标记

- **发射与命中**：[普通](../../captures/art-review/r10/after/plain.avi) · [火系](../../captures/art-review/r10/after/fire.avi) · [冰系](../../captures/art-review/r10/after/ice.avi)。豌豆和杨桃从第一次发射就带短促回弹；裂荚后射时方向相反，双向同拍则不横移。弹体接触实际受伤边缘时散开，豆壳、火星和冰晶各有剪影。见[改前火系](../../captures/art-review/r10/before/fire.avi)、[火豌豆命中](../../captures/art-review/r10/after/fire-pea-hit.png)、[寒星命中](../../captures/art-review/r10/after/ice-star-hit.png)。火星、寒星用独立五角轮廓，种植栏、落点预览及已种下的杨桃同色；原伤害、燃烧、减速、穿透计时和存档字段保持。实际画面里火星命中与燃烧标志仍会局部相叠。
- **作家**：[整行预警](../../captures/art-review/r10/after/writer-row-warning.png) · [单株落笔](../../captures/art-review/r10/after/writer-single-ink.png) · [800×480 右上角格](../../captures/art-review/r10/after/writer-edge-ink.png)。用带暗边的角标标出实际目标，「整行」用两条线跨过草坪，「单株」只围一格；巨手绘在标签后方，墨线画完时标记消失。实测随机目标、同排清除、边角格、预警阶段读档和已划除状态的续档。原巨手大小、落笔时机和碎裂层保留。
- **素材与压力检查**：内置图像生成，[六格命中图集](../../assets/combat/projectile_contacts.png)要求小尺寸有清楚的绿壳、焰点、冰棱和三种星芒，[火冰星](../../assets/combat/projectile_elemental_stars.png)要求火尾随飞行方向并让冰星有可读的棱角。单次压力夹具运行了 45 株、45 只僵尸和峰值 468 颗弹体，60 FPS 上限下帧时间 p95 为 16.68 毫秒；这是本机该场景样本。单株预警 9.01、整行预警 8.98、寒星效果 8.96，各自记分。

第十轮分项：**782 项，52 项达标待复查、435 项低于门槛、240 项已有证据待评级、55 项待取证**。

## 第十一轮：玉米弧线与四种状态分层

- **抛射**：[玉米粒](../../captures/art-review/r11/after/normal.avi) · [黄油](../../captures/art-review/r11/after/butter.avi) · [爆米花](../../captures/art-review/r11/after/popcorn.avi)。玉米回弹后，三种弹物以各自节奏翻滚；草面影子让球和地面分开。最上行仅压低显示弧线，确保[小窗下飞行仍可见](../../captures/art-review/r11/after/small/butter-arc.png)，原模型的弹道、时间和落点保持。空中存档的弹种、落点和进度按原字段恢复。
- **着地与命中**：普通玉米散出壳屑；黄油在真实受击的帽沿先溅再贴；[爆米花](../../captures/art-review/r11/after/popcorn-bloom.png)从草面冒开后有独立颗粒弹起，翼人依然从画面前方盖住地面云。实测普通玉米 10 点伤害、爆米花 20 点伤害、相邻行受影响、远行及翼人免疫。爆米花的画面体积没有替代游戏原有的范围判定。
- **叠放**：[改前](../../captures/art-review/r11/before/butter-impact.png) → [改后](../../captures/art-review/r11/after/butter-impact.png) → [冻结与黄油结束](../../captures/art-review/r11/after/butter-thaw.png)。同一敌人有四种状态时，黄油在帽上、冰霜在鞋边、火焰在腿侧、减速雪花在肩侧。黄油和冻结先结束时，燃烧和减速继续显示。邻行角色很密时，脚边仍会有自然遮挡。
- **素材**：内置图像生成，[六格图集](../../assets/combat/corn_feedback.png)以裂开的金黄玉米、帽沿软黄油、独立溅滴、低矮贴地冰、奶油色爆米花及矮爆云为绘制要求；空中三种弹体沿用已有立绘。抛射 8.85、黄油命中 8.95、爆米花命中 8.79、状态叠放 8.88，各自计分。

第十一轮分项：**785 项，52 项达标待复查、440 项低于门槛、241 项已有证据待评级、52 项待取证**。

## 第十二轮：窝瓜、樱桃和地雷

- **窝瓜**：[实机动作分解](../../captures/art-review/r12/motion-squash.png) · [录像](../../captures/art-review/r12/after/squash.avi)。蓄力贴地，随后沿原目标方向腾空、下扑、压扁；接触点扬起泥草，大力窝瓜的额外同格命中有单格轮廓。验证了两只目标同格受伤、邻排未受伤，以及空中存档恢复原蓄力时间和目标。下扑换帧与密集角色遮挡待继续修整。
- **樱桃**：[800×480 角落爆炸](../../captures/art-review/r12/after/cherry-impact.png) · [余震](../../captures/art-review/r12/after/cherry-echo.png) · [全场热浪](../../captures/art-review/r12/motion-nuke.png)。爆心下移，浅色范围线保留边角两行两列，药力更弱的余震用更小的爆心。全场版本向四周散开热浪；草坪外的敌人仍按原规则受伤。实测余震延时、原伤害倍率、角外敌人免于两次爆炸和覆盖草坪外的敌人。
- **地雷**：[十字实图](../../captures/art-review/r12/after/mine-impact.png) · [起爆与消散](../../captures/art-review/r12/motion-mine.png)。贴地碎土先起后散，轮廓使用真实伤害区域的并集；紫阶覆盖为十字。二次实机检查后，把范围线和樱桃全场热浪放在角色后方，避免线条画到僵尸身上。验证了埋土、原等待期以及十字内受击、对角不受击。偏亮草皮上格线仍偏淡。
- **素材与评分**：新绘[四姿势窝瓜](../../assets/combat/squash_motion.png)和[三种贴地冲击](../../assets/combat/ground_strike.png)，透明图集中分开泥草、樱桃余烬和矮碎石，爆心沿用项目原画。窝瓜动作 8.70、扑击 8.78、樱桃首爆 8.85、余震 8.81、全场热浪 8.84、地雷 8.87；均保留后续扣分项。

第十二轮分项：**787 项，52 项达标待复查、446 项低于门槛、241 项已有证据待评级、48 项待取证**。

## 第十三轮：辣椒整行火冰和西瓜陨石

- **整行火**：[实图](../../captures/art-review/r13/after/fire-peak.png) · [录像](../../captures/art-review/r13/after/fire.avi)。火从种下的位置向两端扩散，三种火舌在不同行交错起来，角色的脚步压在火纹前。朝天椒实测只打种下的一行与上下相邻行，直接伤害保持。放下第一株植物后，种植提示现在立即收起。
- **寒霜**：[800×480 实图](../../captures/art-review/r13/after/ice-peak.png) · [录像](../../captures/art-review/r13/after/ice.avi)。用低霜、短棱和高冰刺分开火冰的剪影，第一行不会挡种植栏。实测白阶冷静辣椒配朝天椒沿上边界只冻结两行，维持 3 秒且直接伤害为零；地面的短暂寒霜消散后，僵尸的冻结状态仍继续显示。
- **余温**：[续档实图](../../captures/art-review/r13/after/fire-restored.png) → [到期实图](../../captures/art-review/r13/after/fire-expired.png)。火焰退后露出带小余烬的焦痕，读档恢复当前有余温的行，白阶维持原 10 秒；点燃及伤害仍按原定时运行。
- **陨石**：[斜坠至碎裂](../../captures/art-review/r13/motion-meteor.png) · [录像](../../captures/art-review/r13/after/meteor.avi)。火尾、受击闪光、果肉与瓜皮分开，范围角标留在角色身后。右下角使用时，爆点对准点击格，提示区裁为 2×2，白阶仍即时造成 1000 点伤害；范围外及翼人未受伤，棋盘外点击保留道具。
- **分项评分**：整行火 8.94、寒霜 8.88、余温 8.74、陨石 8.84。仍需改善亮草上的末端细节、深色焦痕的连续感和陨石末段衔接。源图集与绘制约束见[美术素材](../美术素材.md)。

第十三轮分项：**788 项，52 项达标待复查、450 项低于门槛、241 项已有证据待评级、45 项待取证**。

## 第十四轮：大嘴花吞食、坚果与南瓜罩受损

- **大嘴花**：[捕食实机连拍](../../captures/art-review/r14/bite-sequence.png) · [完整录像](../../captures/art-review/r14/after/chomp.avi)。大嘴花向前探头，画面里对应的僵尸向嘴边收拢；随后闭口、鼓腮咀嚼、仰头吞咽再恢复。实测原目标筛选与 Boss 的吞食免疫，20 秒基础消化和 700 毫秒吞咽计时保持；[中途续档](../../captures/art-review/r14/after/chomp-restored.png)从消化状态继续。
- **细嚼慢咽**：[咬合实图](../../captures/art-review/r14/after/slow-snap.png) · [录像](../../captures/art-review/r14/after/slow.avi)。每次实际造成范围伤害时短促咬合，不走吞食、消化动画；白阶 50 点、两秒间隔照旧。
- **坚果与南瓜罩**：[800×480 小窗前后图](../../captures/art-review/r14/guards-inspection.png) · [录像](../../captures/art-review/r14/after/guards.avi)。两种坚果与南瓜罩均绘制裂纹和重损缺口，按各自剩余值切换。南瓜罩另用橙色条，底下植物仍用绿色生命条。实测金阶 1200 盾量、[200 盾续档](../../captures/art-review/r14/after/guards-restored.png)、击破后 40 点溢出落在植物，橙条当场消失而壳短暂倒下。
- **分项评分**：吞食 8.81、细嚼慢咽 8.68、坚果 8.85、尖刺坚果 8.79、南瓜罩 8.86。高大敌人当前仍可挡住少量嘴缘；小窗的中损断尖和破盾碎动还有提升空间。图集绘制说明见[美术素材](../美术素材.md)。

第十四轮分项：**793 项，52 项达标待复查、455 项低于门槛、243 项已有证据待评级、43 项待取证**。

## 第十五轮：落地、铲除与被吃退场

- **种植**：[首行最右格实图](../../captures/art-review/r15/after/planting-contact.png) · [录像](../../captures/art-review/r15/after/planting.avi)。植物先贴近草坪再落地，影子逐步贴合，小团泥与新叶从根边散开。实测向日葵扣 50 阳光、占格与边界拒绝，以及大蒜道具种植；费用、冷却和统计口径沿用原规则。
- **铲除**：[小窗拔起](../../captures/art-review/r15/after/dug-lift.png) → [空土坑](../../captures/art-review/r15/after/dug-hole.png) → [原格重种](../../captures/art-review/r15/after/dug-replant.png)。铲尖入地，整株带着南瓜罩抬离，留下暂时的土坑。实测白阶「一毛不拔」铲掉 100 阳光豌豆时在地上返还 40；土坑播放期间即可重种。铲子骑士打中敌人仍走独立的 100 点伤害和 15 秒冷却。
- **被吃**：[最后一咬](../../captures/art-review/r15/after/bite-pull.png) · [残叶](../../captures/art-review/r15/after/bite-remains.png) · [录像](../../captures/art-review/r15/after/bite.avi)。致命一口短暂保留敌人的咬击姿势，植物顺着撕扯折倒，地面只留少量断叶。实测薄荷保护期无退场、真正被吃后立即释放占格，无铲子退款；作家擦除继续走墨迹演出。
- **分项评分**：落地 8.85、铲除 8.80、被吃 8.79。亮草上的小叶、退款阳光叠在铲具上和密集前景下的残叶还有提升空间。看[逐帧对比](../../captures/art-review/r15/sequence.png)和[图集说明](../美术素材.md)。

第十五轮分项：**794 项，52 项达标待复查、458 项低于门槛、243 项已有证据待评级、41 项待取证**。

## 第十六轮：补给铺锁定、售罄、翻页与鉴赏

- **商品状态**：[800×480 锁定与售罄](../../captures/art-review/r16/after/shop-sold.png) · [常规窗口](../../captures/art-review/r16/after/shop-standard.png)。铜锁与文字放在上角，售罄票取代原价签，商品名仍能看清。实测原右键锁定与解锁、左键扣款、售罄后重复点击不再扣款；[金币不足](../../captures/art-review/r16/after/shop-blocked.png)时商品留在货架，刷新保持禁用。
- **翻页与刷新**：[上下层第二页](../../captures/art-review/r16/after/shop-page-two.png) · [刷新后](../../captures/art-review/r16/after/shop-refreshed.png) · [操作录像](../../captures/art-review/r16/after/shop.avi)。两层独立翻页，到头不再重建卡片；刷新时金币滚动、新卡依次出现。实测刷新扣原价、两层回第一页、保留并优先陈列已锁定商品。
- **鉴赏台**：[长说明页首](../../captures/art-review/r16/after/shop-lock-long.png) → [末段](../../captures/art-review/r16/after/shop-note-end.png)。打开补给铺即展示当前商品，翻页后展示新页的商品。长说明在纸签内滚动，切回短说明收起滚动条。价签和品质在纸签上方保持独立。
- **分项评分**：补给铺 8.91、长说明 8.93、锁定／售罄组合 8.95、售罄票 8.97、锁牌 8.89、购买动画 8.88、刷新动画 8.84。小窗口的铜锁环偏细，单层翻页和整架换货的节奏还可进一步区分。见[图集说明](../美术素材.md)。

第十六轮分项：**794 项，52 项达标待复查、463 项低于门槛、240 项已有证据待评级、39 项待取证**。

## 第十七轮：能力列表、统一悬浮窗与条件出售

- **能力列表**：[28 项滚动实图](../../captures/art-review/r17/after/shop-build-many.png) · [空态](../../captures/art-review/r17/after/shop-build-empty.png)。原底部徽章册扩到右侧整栏，双列分别显示每项能力的图标和名称，纵向滚动可到末项。列表取当前战役实际持有的能力，包括奖励和商店等来源；出售或被替换后随持有清单更新。已验证关卡奖励进表和商店续档恢复。
- **统一纸签**：[商品长说明](../../captures/art-review/r17/after/shop-lock-long.png) · [能力详情](../../captures/art-review/r17/after/shop-owned-tip.png) · [背包道具](../../captures/art-review/r17/after/shop-bag-tip.png)。三处共用带木边与铜钉的现有美术。商品显示价格与状态、能力显示已生效、道具显示数量。悬浮内容避开所指卡片、随文本展开并保持在窗口内；背包纸签优先朝上显示，保留底部工具。实测 800×480、1200×720 及目录最长文案。
- **出售**：[有出售机会](../../captures/art-review/r17/after/shop-build-many.png) → [卖出后按钮收起](../../captures/art-review/r17/after/shop-sale-used.png)。按原规则，持有「贸易奇才」且本店仍有机会时才出现出售按钮；先选中持有物再出售。保留货架右键锁定，同时实测购买、刷新与购物目录。
- **分项评分**：商品悬浮窗 **9.02**、能力悬浮窗 **9.01**、背包悬浮窗 **9.05**，三项进全局复查。能力列表 **8.97**、列表空态 **8.81**、条件出售 **8.99**。短板是空态的深色留白、细部纹理和按钮禁用对比。

第十七轮分项：**800 项，55 项达标待复查、466 项低于门槛、240 项已有证据待评级、39 项待取证**。

## 第十八轮：按最低分重画三线豌豆

- 从总表最低的双发和机枪三线种植栏版本（原 **7.92**）开始，一并重画它们的战场立绘和普通三线这组相邻低分项。三个头按一高两低分层，粗弯茎连到同一个叶座；普通每头一管、双发两管、机枪四管和哑光盔。三个型号的种植栏、落点预览和战场改用同一裁切入口，保留原资源文件和裂荚四头图。
- [三种型号实机对比](../../captures/art-review/r18/compare.png) · [800×480 双发](../../captures/art-review/r18/after/pea-double-small.png) · [800×480 机枪](../../captures/art-review/r18/after/pea-gatling-small.png)。实测中间行齐射 3、6、12 颗，首行 2、4、8 颗，单颗伤害和方向保持；额外回归动态种植栏、裂荚组合和续档。
- **分项评分**：战场普通 8.96、双发 9.03、机枪 9.04；种植栏普通 8.90、双发 8.92、机枪 8.96。小窗里侧头枪孔的明暗仍可拉开。[新增图集](../../assets/combat/peas_three_front.png)。

第十八轮分项：**800 项，57 项达标待复查、464 项低于门槛、240 项已有证据待评级、39 项待取证**。

## 第十九轮：地刺、大嘴花消化、双发裂荚

- **地刺道具 8.13 → 9.04**：商店卡、背包和悬浮说明换成紧凑的三刺图标；草坪保留单独的低矮立绘（8.35 → 8.95），避免图标和战场互相迁就。实际看过白、蓝、紫、金四款卡（8.81／8.83／8.85／8.87），最小槽位的外侧叶脉仍容易合并。[旧货架](../../captures/art-review/r19/before/shop.png) → [新货架](../../captures/art-review/r19/after/shop.png) · [背包悬浮](../../captures/art-review/r19/after/spikeweed-tip.png)。
- **大嘴花消化资源 8.13 → 8.80**：正常战斗此前已使用鼓腮姿势；本轮让图集阅览和战场取图回退也引用同一消化帧。旧手臂外露图留在源目录；战斗动作和存档键都保持。静帧单看仍不够明确地表示消化，动画评分沿用独立取证。
- **双发裂荚原画 8.15 → 9.03**：前双管、后单管，各有自然弧茎，种植栏、落点预览和战场用同源裁切。[原画改前](../../captures/art-review/r19/before/portraits.png) → [改后](../../captures/art-review/r19/after/portraits.png) · [战场大窗](../../captures/art-review/r19/after/battle.png) · [800×480 战场](../../captures/art-review/r19/after/battle-small.png)。
- [实机检查日志](../../captures/art-review/r19/after/checks.log)：落点预览和卡图一致；金裂荚向前两发、向后一发 80 伤害；地刺不阻挡，每秒 40 伤害并按品质到期；大嘴花消化状态及原期限可由战斗快照还原。

第十九轮分项：**800 项，59 项达标待复查、462 项低于门槛、240 项已有证据待评级、39 项待取证**。

## 第二十轮：暂停工具台、木作与四枚徽章

- **暂停**：用一张毛毡木框整理操作和库存，两栏保留读数、独立滚动和完整效果说明。新主按钮、木牌分别为 9.06、9.02；只在低分暂停入口使用，已达标的标题保持原样。暂停页 8.96，库存少时托盘仍略空。[原来](../../captures/art-review/r20/before/pause-stocked.png) → [现在](../../captures/art-review/r20/after/pause-stocked.png) · [空态](../../captures/art-review/r20/after/pause-empty.png) · [小窗](../../captures/art-review/r20/after/pause-small.png) · [效果详情](../../captures/art-review/r20/after/pause-detail.png) · [键盘状态](../../captures/art-review/r20/after/pause-keyboard.png)。
- **徽章**：重画三线射手、精打细算、赏金标记和消食片。阳光回转箭头与金币赏金靶用途分开，消食片还有所属植物线索可加强。[旧货架](../../captures/art-review/r20/before/badges-shop.png) → [新货架](../../captures/art-review/r20/after/badges-shop.png)。
- **机枪裂荚**：左边单管、右边戴盔四管，着力点和双弧茎统一。实测保留前四发和后单发 80 点伤害。暂停键、返回与商店保存路径同轮通过。[战场](../../captures/art-review/r20/after/gatling.png) · [小窗](../../captures/art-review/r20/after/gatling-small.png) · [定向实机](../../captures/art-review/r20/after/checks.log)。

## 第二十一轮：散落报纸、豌豆形态及寒椒

- **报纸**：角色原手部锚点发出四张大小不同的卷折残片。碎片翻转向两侧，靠近草坪后淡出，随暂停停住。动作 8.88，最初两帧仍能见到旧惊愕画片自带的纸痕遮嘴，继续留在低分清单。[旧影片](../../captures/art-review/r21/before/paper-and-looks.avi) → [新影片](../../captures/art-review/r21/after/paper-and-looks.avi) · [新动作分帧](../../captures/art-review/r21/after/paper-sequence.png)。
- **植物**：裂荚与双发豌豆重画为两向单管和一头双管，均为 9.03。平静辣椒使用霜层取代雪花贴图；修正战场片刻仍显示红辣椒的现象，现为 8.94。[裂荚](../../captures/art-review/r21/after/split.png) · [双发](../../captures/art-review/r21/after/double.png) · [寒椒](../../captures/art-review/r21/after/calm.png)。冰冻时长、无伤害、报纸僵尸惊愕与暴走节奏通过[定向实机检查](../../captures/art-review/r21/after/checks.log)。

## 第二十二轮：防护、降价、暴击与潜伏徽章

- 大胃袋改为护盾前置；廉价明星以折扣签表示阳光成本；豌豆暴击把冲击画进本体；地下伏兵改用带枝叶挡脸的完整陷阱。独立徽章前三项达 9 分，地下伏兵 8.96，卡面按各品质单独记分。
- [白卡](../../captures/art-review/r22/after/shelf-white.png) · [蓝卡](../../captures/art-review/r22/after/shelf-blue.png) · [紫卡](../../captures/art-review/r22/after/shelf-purple.png) · [金卡改前](../../captures/art-review/r22/before/shelf-gold.png) → [改后](../../captures/art-review/r22/after/shelf-gold.png) · [小窗购买后](../../captures/art-review/r22/after/shelf-small.png) · [效果说明](../../captures/art-review/r22/after/detail.png)。

第二十二轮分项：**800 项，70 项达标待复查、455 项低于门槛、236 项已有证据待评级、39 项待取证**。第二十至二十二轮在工程内留存，E 盘正在使用的版本仍是第十九轮。

本轮工程独立导出并使用隔离用户目录[启动验证](../../captures/art-review/r22/after/candidate-title.png)。本阶段构建未替换现用安装、未归档。

## 第二十三轮：种子工作台和急速系列

- **种子台**把候选区归入深毡木框；右侧浅纸档案列出名称、价格、冷却和定位。候选只亮起勾选章，编队编号留给底槽。空队从豌豆档案起步，原禁用条件保持。[满阵容前](../../captures/art-review/r23/before/seeds-full.png) → [改后](../../captures/art-review/r23/after/seeds-full.png) · [空状态](../../captures/art-review/r23/after/seeds-empty.png) · [小窗](../../captures/art-review/r23/after/seeds-small.png)。点选、十株全选、真鼠标拖动、移除、键盘详情和提交顺序通过[实机检查](../../captures/art-review/r23/after/bench.log)。
- **徽章**：双发和裂荚的新版底图在蓝卡和普通徽章尺寸复评；急速土豆、窝瓜、坚果、豌豆用与主体同地面的红砂漏替换盖住脸或根的旧角标。四档各自记分；坚果徽记与部分卡底明暗仍待优化。[牌面改前](../../captures/art-review/r23/before/badge-editions.png) → [改后](../../captures/art-review/r23/after/badge-editions.png)。

## 第二十四轮：破土脊、自爆步态和南瓜罩

- **矿工钻行**：从普通土块换成三张前高后低的裂草脊，钻过草边仍然保持在草坪上，出土仍沿用原尘土和动画。[草脊实图](../../captures/art-review/r24/after/miner-tunnel.png) · [对照录像](../../captures/art-review/r24/before/miner.avi)／[改后](../../captures/art-review/r24/after/miner.avi)。实机验证三帧、不可命中、出土、续档、右行和换行。
- **自爆僵尸**：三张步态统一脚底高度，重绘手、束带和肩部的火星，蓄力时稳定落脚并提高暖光反馈。保留原目标格和炸裂时刻，旁行未受影响。角色 9.05；旧爆炸仍像樱桃，运动项 8.86。[原来](../../captures/art-review/r24/before/runner-shell-intact.png) → [改后](../../captures/art-review/r24/after/runner-shell-intact.png) · [动作分帧](../../captures/art-review/r24/after/runner-shell-sequence.png) · [门廊重设脚位](../../captures/art-review/r24/after/porch-exploder.avi)。
- **南瓜罩**：完整、带裂和重损三帧统一底沿与盾壳高度，保持原盾上限和伤害结算，续档保留准确盾值。原画 9.02；破盾仍可补碎屑。见[重损](../../captures/art-review/r24/after/shell-critical.png)及[实机录像](../../captures/art-review/r24/after/runner-shell.avi)。

## 第二十五轮：重选、向阳、杨桃罐与穿透徽章

- 以种子券回转环、向日葵时钟、真实的冷色杨桃罐和穿过裂木的豌豆替换常规角标组合。前 3 项通过徽章评分；穿刺豌豆为 8.99，青色拖尾略接近寒冰用色。
- [四档改前](../../captures/art-review/r25/before/badge-editions.png) → [改后](../../captures/art-review/r25/after/badge-editions.png) · [800×480 购买后](../../captures/art-review/r25/after/shelf-small.png)。确认购买成本、获得的品阶及文字效果保持原样。

第二十五轮分项：**800 项，82 项达标待复查、448 项低于门槛、232 项已有证据待评级、38 项待取证**。现用 E 盘安装仍保留第十九轮。

## 第二十六轮：巨人铁锤、小鬼造型和四枚新徽记

- **巨人**：厚铁头和铜箍同步用在搬锤、举锤和失守过场；补宽门框遮挡，消除锤头穿过左门柱的边角。原碰撞盒和 3000 毫秒砸击时机保持。[战场旧图](../../captures/art-review/r26/before/giant.png) → [新版](../../captures/art-review/r26/after/giant.png) · [门槛实拍](../../captures/art-review/r26/after/porch-giant-threshold.png) · [过场含战报](../../captures/art-review/r26/after/porch-giant.avi)。
- **小鬼**：同一身旧短袖和鞋，保留光头、灰绿皮肤和小体型，稍收头肩比例。普通和被巨人投出的小鬼沿用同一套；门廊接近用相同走姿，原背身入门过渡仍留在低分清单。[战场](../../captures/art-review/r26/after/imp.png) · [入屋](../../captures/art-review/r26/after/porch-imp.avi)。
- **徽章**：会员卡以雨篷和折扣吊牌替换刷新票，朝天椒直接显示三路火焰；樱桃和玉米用一体红砂漏，玉米投掷勺仍可加强。[旧卡面](../../captures/art-review/r26/before/badge-editions.png) → [新卡面](../../captures/art-review/r26/after/badge-editions.png) · [小窗购买](../../captures/art-review/r26/after/shelf-small.png)。

第二十六轮分项：**800 项，87 项达标待复查、444 项低于门槛、231 项已有证据待评级、38 项待取证**。最新工程已在隔离目录[独立导出启动](../../captures/art-review/r26/after/candidate-title.png)，战役、道具、僵尸和 Boss 检查通过。E 盘现用安装仍保留第十九轮，未归档阶段性构建。

## 第二十七至二十九轮：徽章、四管豌豆、草坪和小推车

- **第二十七轮**：细嚼慢咽画成张颚连咬；急速辣椒、二选加号和太阳币罐用独立轮廓替换旧副章。机枪豌豆的头盔、固定带和四个空管重画为一株，种植栏、放置预览、战场和商品共用，核对单排四发、伤害、组合及续档。[第一组卡牌改前](../../captures/art-review/r27/before/choice/badge-editions.png) → [改后](../../captures/art-review/r27/after/choice/badge-editions.png) · [第二组卡牌](../../captures/art-review/r27/after/aim/badge-editions.png) · [战场实图](../../captures/art-review/r27/after/battle/gatling-solo.png) · [实机检查](../../captures/art-review/r27/after/battle/checks.log)。星光增幅 8.98，橘色尾迹略像火属性。
- **第二十八轮**：减轻草坪荧光绿和棋格反差，保留原矩形草坪、等大格、平行铺石和贯通马路。首末格点击扣费、两侧道路拒绝种植在两种窗口验证。草坪 8.83，草叶重复纹理和顶排遮挡仍待改善。大蒜重绘三瓣球根、皮纹和贴地短须，背包说明与战场同图；紫阶 900 生命和咬击换行照旧。另重画投币种植、回家窝瓜、急速杨桃和贸易奇才。[原草坪](../../captures/art-review/r28/before/field/1200x720.png) → [改后](../../captures/art-review/r28/after/field/1200x720.png) · [小窗](../../captures/art-review/r28/after/field/800x480.png) · [大蒜说明](../../captures/art-review/r28/after/garlic/garlic-shop.png) · [四档徽章](../../captures/art-review/r28/after/counter/badge-editions.png)。
- **第二十九轮**：阳光膨胀、星流涌动、进口车厘子和急速花卉换独立画片；白、蓝、紫、金各自记分。进口车厘子 8.98，优先恢复战斗版神态。小推车去掉把手两帧跳变，让前后轮毂按距离旋转；保留同排清理、原速度、暂停与退场。动作 8.90，小窗辐条仍不易看清。[徽章改前](../../captures/art-review/r29/before/flow/badge-editions.png) → [改后](../../captures/art-review/r29/after/flow/badge-editions.png) · [推车录像改前](../../captures/art-review/r29/before/mower/mower.avi) → [改后](../../captures/art-review/r29/after/mower/mower.avi) · [动作分帧](../../captures/art-review/r29/after/mower/mower-frames.png) · [小窗](../../captures/art-review/r29/after/mower-small/mower-sweep-b.png)。

第二十九轮分项：**800 项，104 项达标待复查、445 项低于门槛、213 项已有证据待评级、38 项待取证**。本阶段新增 18 项卡面评分，其中仍低于门槛的项也纳入总数；已达标项净增 17。跨关规则、战斗、16 件道具及 30 关计时转场通过定向检查；[独立候选已隔离启动](../../captures/art-review/r29/after/candidate-title.png)。E 盘现用安装仍是第十九轮；没有写入历史归档。

## 第三十轮：普通僵尸和四枚机制徽章

- **普通僵尸**：重新分配腿长、手腕与外套，补温暖边光和三步一咬的脚底锚点。保留原来腿的行走节奏、碰撞盒、攻击和冻结；路障、铁桶、帮工及掉装备继续用原有姿态。开发者图册的缩略和详情、战场使用同一套画片。普通僵尸角色 8.96；动作 8.79，过中线抬脚还偏高。[原步态](../../captures/art-review/r30/before/walker/ordinary-poses.png) → [新步态](../../captures/art-review/r30/after/walker/ordinary-poses.png) · [小窗](../../captures/art-review/r30/after/walker/ordinary-small.png) · [实机录像](../../captures/art-review/r30/after/walker/ordinary.avi) · [图册](../../captures/art-review/r30/after/developer-normal-zombie.png)。
- **徽章**：三张飞出的牌、贴地火椒、环绕在杨桃前后的星星、铲回来的太阳。原商品效果、品阶和价格入口维持；四个独立徽章达标，卡牌仍按各品质分别判断。[旧卡](../../captures/art-review/r30/before/relay/badge-editions.png) → [新卡](../../captures/art-review/r30/after/relay/badge-editions.png) · [悬浮效果](../../captures/art-review/r30/after/relay/detail.png) · [小窗购买](../../captures/art-review/r30/after/relay/shelf-small.png)。

第三十轮分项：**800 项，108 项达标待复查、442 项低于门槛、213 项已有证据待评级、37 项待取证**。战斗、开发者图册与装备回归的实际运行记录在本轮改后目录。阶段性工程更新未替换 E 盘现用版本或写入历史归档。

## 第三十一轮：出土、弃杆、地雷与库存徽章

- **帮工**沿同一条路线露头、带镐出土，前景土脊遮住尚未露出的身体；第一步和接触影完全落在草坪。复测潜地不可命中、向右步行、整装→破损→脱落。现为 8.92，掉盔阶段仍会跨过原双手握镐姿势。[改前](../../captures/art-review/r31/before/worker/worker.avi) → [改后](../../captures/art-review/r31/after/worker/worker.avi) · [分帧](../../captures/art-review/r31/after/worker/worker-motion.png)。
- **撑杆落地**按原放手时刻抛出，落地时先触一端，轻弹后躺平，退场与接触影同步。冻结画面也暂停小道具时间。保持原首次过墙、不伤第一株、下一株正常啃咬、半空存档和首排 HUD。现为 9.05。[原来](../../captures/art-review/r31/before/pole/pole.avi) → [改后](../../captures/art-review/r31/after/pole/pole.avi) · [着地](../../captures/art-review/r31/after/pole/pole-touch.png) · [回弹](../../captures/art-review/r31/after/pole/pole-bounce.png) · [躺平](../../captures/art-review/r31/after/pole/pole-flat.png)。
- **地雷**用一套原画表现埋地暗红钮与激活亮红钮，眼睛与土面保持对位。埋地和激活原画均过线；核对原激活时点、续档以及紫阶十字范围、伤害和范围外的对照敌人。[埋地](../../captures/art-review/r31/after/mine/mine-armed-soon.png) · [触发与激活态](../../captures/art-review/r31/after/mine/mine-fully-armed.png) · [战斗录像](../../captures/art-review/r31/after/mine/mine.avi)。
- **徽章**以真正豆荚、心形生命台、补货架、挡击坚果盾分别替换旧角标。杂耍大师 8.96，小图仍容易读作一次补三种，留在低分区。[旧卡](../../captures/art-review/r31/before/shop/badge-editions.png) → [新卡](../../captures/art-review/r31/after/shop/badge-editions.png)。

## 第三十二轮：豌豆射手、双头葵花和战术徽章

- 普通豌豆用一枚开口喷管、分明的球头和深叶底。双头葵花以错落面向、共享叶座区分旧对称造型。实机确认种植栏、放置预览、草坪同图，仍是一发单排豌豆、双头一次两颗阳光。两颗阳光刚弹出会重叠遮花，保留给后续动画条目。[旧立绘实图](../../captures/art-review/r32/before/battle/field-idle.png) → [改后](../../captures/art-review/r32/after/battle/field-idle.png) · [原技能动作](../../captures/art-review/r32/after/battle/field-action.png) · [小窗](../../captures/art-review/r32/after/battle/field-small.png)。
- 冷静辣椒补霜边冰晶，急速葵花加红砂计时，蓄力豌豆用卷叶能量，消食片药面刻入大嘴花。冷椒和蓄力仍分别为 8.98、8.96，前者色温略跳，后者的旋弧还易读成环绕。[改前](../../captures/art-review/r32/before/shop/badge-editions.png) → [四档实图](../../captures/art-review/r32/after/shop/badge-editions.png) · [小窗能力详情](../../captures/art-review/r32/after/shop/shelf-small.png)。

第三十二轮分项：**800 项，118 项达标待复查、444 项低于门槛、201 项已有证据待评级、37 项待取证**。本阶段新增 12 项卡面评分、达标项净增 10。旧三档存档迁移、战斗、30 关计时与转场及 16 件道具的定向检查通过；[独立候选已隔离启动](../../captures/art-review/r32/after/candidate-title.png)。E 盘现用版、个人存档及历史归档仍保留。

## 第三十三轮：橄榄球破片、玉米与大嘴花

- **橄榄球头盔**：按整身画片给跑步、咬击各帧补裂口锚点，碎片出自红壳的真实缺角，带侧翻、着地影及小回弹。伤到半血才释放一次，续档已有破损时不重播；碎片和影同时退场，原移速、碰撞盒和咬击不变。现为 9.07。[改前录像](../../captures/art-review/r33/before/football/football.avi) → [改后](../../captures/art-review/r33/after/football/football.avi) · [释放与落地分帧](../../captures/art-review/r33/after/football/chip-phases.png)。
- **原画**：重画玉米的凹勺、卷茎和下托绿叶，静止时一眼可看出勺腔。大嘴花保留原来的无眼轮廓与亮绿牙缘，厚茎、下叶和现有动作能接上。原玉米弹道、单发伤害、大嘴花捕食/范围咬击和消化存档照旧。[玉米](../../captures/art-review/r33/after/corn/corn-idle.png) · [大嘴花](../../captures/art-review/r33/after/chomp/chomp-idle.png) · [范围咬击](../../captures/art-review/r33/after/slow/slow.avi)。
- **徽章**：以链火、断茎绷带、单直列五苗、园艺铲击、开局日照图和红沙计时结束表达原能力。[第一组改前](../../captures/art-review/r33/before/triage/badge-editions.png) → [改后](../../captures/art-review/r33/after/triage/badge-editions.png) · [第二组实图](../../captures/art-review/r33/after/dawn/badge-editions.png)。火焰扩散仍需先拿到火豌豆，测试核对解锁、价格和原有效果说明。

## 第三十四轮：作家整行运笔、辣椒与杨桃

- **作家**：整行划线形成「按笔—变速横划—提腕」，入口和出口增实绘墨滴，压低墨条亮度并弱化警示边线。触发、划除时点和判定范围保持，单株路径沿用旧演出。整行警示达 9.05；整行动作 8.96，首排巨手和消散叠在右缘仍可优化。[原行划](../../captures/art-review/r34/before/row/row.avi) → [新行划](../../captures/art-review/r34/after/row/run.avi) · [收笔](../../captures/art-review/r34/after/row/writer-row-end.png) · [小窗首排碎裂](../../captures/art-review/r34/after/row-small/writer-row-crumble.png) · [单株复查](../../captures/art-review/r34/after/single/run.avi)。
- **原画和徽章**：火爆辣椒尾部加厚，脸往下挪；杨桃的厚切面与果尖重新分光。原火焰范围、伤害、阳光扣费、普通星和冰星的命中效果通过实机；冷静辣椒原画保留。另绘制日晷晨光和相邻同根两株的骑士图。[辣椒改前](../../captures/art-review/r34/before/fire/fire-portrait.png) → [改后](../../captures/art-review/r34/after/fire/fire-portrait.png) · [杨桃改前](../../captures/art-review/r34/before/plain/plain-idle.png) → [改后](../../captures/art-review/r34/after/plain/plain-idle.png) · [四档卡面](../../captures/art-review/r34/after/sunward/badge-editions.png)。

第三十四轮分项：**801 项，137 项达标待复查、442 项低于门槛、185 项已有证据待评级、37 项待取证**。新增整行墨滴原画条目；已达标项比第三十二轮净增 19。定向回归、三十关时点和十六件道具接口通过；[独立候选在隔离目录启动](../../captures/art-review/r34/after/candidate-title.png)。E 盘现用版、个人存档和历史归档保持原样。

## 第三十五轮：徽章、卡面与大嘴花合口

- **徽章**：理财能手、园艺大师、神射手与极寒碎裂换四个独立手绘剪影，分别用储金箱、嫩苗陶盆、豌豆配速度表与分裂冰晶表达。[商店改前](../../captures/art-review/r35/before/badges/shelf-gold.png) → [改后](../../captures/art-review/r35/after/badges/shelf-gold.png)。双头葵花用新版原画单独复评，核对卡面、纸质说明和能力列表。
- **卡面**：只在双头葵花、理财能手和樱桃小丸子的低分卡换用凹面画室、织物名价区和分品阶的薄装饰。小型上角铜锁留出画面，鼠标悬停仍显示完整锁定、价格和效果；实测右键锁定、购买、售罄、获得后进能力列表、奖励选中与小窗。[旧金卡](../../captures/art-review/r35/before/cards/shelf-gold.png) → [新金卡](../../captures/art-review/r35/after/cards/shelf-gold.png) · [锁定](../../captures/art-review/r35/after/cards/shelf-locked.png) · [小窗商店](../../captures/art-review/r35/after/cards/shelf-small-clear.png) · [小窗奖励](../../captures/art-review/r35/after/cards/reward-small.png)。樱桃小丸子原徽章已达标并保留；紫卡中橙角仍略抢主果，继续分开处理。
- **细嚼慢咽**：合口提前，颚缘附短促风痕，真正受击的同排目标才有贴地和接触提示；巨人仍压在常规反馈上。实测铁桶与巨人扣同样的原伤害，隔行无伤，技能保持两秒间隔；普通吞食、消化与续档照旧。[改前](../../captures/art-review/r35/before/slow/slow.avi) → [拥挤路线](../../captures/art-review/r35/after/slow/slow.avi) · [分开站位](../../captures/art-review/r35/after/slow-spaced/review-frames.png) · [小窗录像](../../captures/art-review/r35/after/slow-small/slow.avi) · [正常吞食](../../captures/art-review/r35/after/swallow/chomp.avi)。密集站位仍会盖住嘴尖，保留进一步优化项。

第三十五轮分项：**801 项，149 项达标待复查、430 项低于门槛、185 项已有证据待评级、37 项待取证**。E 盘现用版、个人存档和历史归档保持原样。

## 第三十六轮：窝瓜回跳、樱桃立绘与冰火金卡

- **窝瓜**：增加离地和倾身两张过渡原画，抛物线下有跟随投影，短暂越过普通僵尸的遮挡层。回家窝瓜从实际落点反向跳回，让原来的 500 毫秒再触发间隔可读。原 350 毫秒攻击、伤害、范围和续档目标不变。[旧动作](../../captures/art-review/r36/before/squash/review-frames.png) → [新动作](../../captures/art-review/r36/after/squash/review-frames.png) · [首行向左扑击并回家](../../captures/art-review/r36/after/squash-home/squash.avi)。卷柄在两个过渡姿势之间还有轻微跳动；扑击动作复评 9.02。
- **樱桃炸弹**：错开两颗果实和眼神，减弱底部硬轮廓，种植栏与战场共用新图。常规价格仍为 150；首角爆炸、二次爆炸范围、伤害和计时续档检查通过。[旧立绘图页](../../captures/art-review/baseline/gallery/plants-01.png) → [小窗真实战斗](../../captures/art-review/r36/after/cherry/cherry-portrait.png)。
- **元素金卡**：火焰、寒冰射手各用一张较暗的金卡绒面，给光效和文字分别留位；原徽章和寒冰较低品质卡保留。[旧店铺](../../captures/art-review/r36/before/elements/shelf-gold.png) → [新店铺](../../captures/art-review/r36/after/elements/shelf-gold.png) · [小窗奖励](../../captures/art-review/r36/after/elements/reward-small.png)。

第三十六轮分项：**801 项，153 项达标待复查、426 项低于门槛、185 项已有证据待评级、37 项待取证**。[实机候选在隔离目录启动](../../captures/art-review/r36/after/candidate-title.png)，定向战斗检查通过。E 盘现用版、个人存档和历史归档保持原样。

## 第三十七轮：尖刺甲壳、单株审稿、跨杆与低分卡牌

- **尖刺坚果**：舍弃看起来像星果的初稿，将短刺画进圆壳纵向沟线。战场、落点预览、种植栏和徽章共用完整形态，轻伤到重伤沿同一眼位、底座和纹路交替。实测金阶按实际被咬伤害返还一半，原血量与存档复现伤态；普通坚果与南瓜防护定向通过。[本作改前实图](../../captures/art-review/r37/before/thorn/thorn-full.png) → [完整](../../captures/art-review/r37/after/thorn/thorn-full.png) · [中损](../../captures/art-review/r37/after/thorn/thorn-55.png) · [重损](../../captures/art-review/r37/after/thorn/thorn-25.png) · [徽章](../../captures/art-review/r37/after/thorn-badge/shelf-gold.png)。完整立绘已过门槛，独立徽章在小图中的刺形还需拉开。
- **作家单株**：第一笔结束后提笔换向，第二笔靠腕力拉起再离场，两次落墨都跟着原选定格。核对普通单株、反向单株、首排右角、小窗整行和快照续回，保留随机目标与划除时刻。[旧反向分帧](../../captures/art-review/r37/before/writer-reverse/review-frames.png) → [新反向分帧](../../captures/art-review/r37/after/writer-reverse/review-frames.png) · [首排右角录像](../../captures/art-review/r37/after/writer-edge/motion.avi)。右侧单株时腕部仍会遮住作家本人一段，动作评分继续打开。
- **撑杆跳**：补进第一次抬腿和松手后的屈膝两张原画；实测动作保持 650 毫秒，只跨过第一株，第二株照常咬，原腾跃续档、弃杆弹跳和首排行为照旧。[旧动作分帧](../../captures/art-review/r37/before/vaulter/review-frames.png) → [新动作分帧](../../captures/art-review/r37/after/vaulter/review-frames.png) · [首排](../../captures/art-review/r37/after/vaulter/vaulter-top-lane.png)。抬腿转入抱杆时杆尾还有一次位移，保留后续修正。
- **卡牌与徽章**：仅调整低分的刷新券四档、寒冰射手白／蓝／紫档、神射手四档；其它已过门槛的卡冻结。刷新券改成双箭头布纸票，新增闸把、错层花篮、三枚种袋，补足背水一战、五花八门、有备无患的主体区分。实测购买、能力列表、免费刷新一次只扣一次额度、悬停、锁定和 800×480 奖励。[刷新券对照](../../captures/art-review/r37/after/bazaar/review-grades.png) · [寒冰对照](../../captures/art-review/r37/after/elements/review-grades.png) · [神射手对照](../../captures/art-review/r37/after/marksman/review-grades.png) · [小窗刷新票提示](../../captures/art-review/r37/after/bazaar/shelf-small.png)。

第三十七轮分项：**801 项，169 项达标待复查、410 项低于门槛、185 项已有证据待评级、37 项待取证**。E 盘现用程序、个人存档和历史归档保持原样。

## 第三十八轮：窝瓜静止原画、辣椒余温、前后出膛

- **窝瓜**：[改前／改后实机对照](../../captures/art-review/r38/after/squash/review-portrait.png)。静止图抬开瓜皮三瓣间的沟影，保留卷茎、表情和扑击时大小。种植栏、落点预览和战场一致；常规扑击、回家窝瓜、伤害及续档定向通过。静止立绘复评 9.06。
- **辣椒余温**：把重复短枝换成两种衔接的手绘焦草和土色，发红小炭及灰片从贴草位置升起再消失。实测三行、十秒期限、续档和原伤害照旧，寒霜分支仍生效。[旧余温](../../captures/art-review/r38/before/heat/fire-restored.png) → [新余温](../../captures/art-review/r38/after/heat/fire-restored.png) · [冷却](../../captures/art-review/r38/after/heat/fire-cooling.png) · [完整录像](../../captures/art-review/r38/after/heat/motion.avi)。
- **开火反馈**：膛口随画面上的真实炮管，并以真正产生的弹丸为触发；前后三线、机枪、普通／火／冰和杨桃五向分别验过。压缩回弹更明显，密集的三条弹列仍会在最前几帧盖掉一部分动作，保留低分。[普通小窗对照](../../captures/art-review/r38/after/plain/review-frames.png) · [三线裂荚机枪](../../captures/art-review/r38/after/dense/review-frames.png) · [冰系实机](../../captures/art-review/r38/after/ice/motion.avi)。

第三十八轮分项：**801 项，171 项达标待复查、408 项低于门槛、185 项已有证据待评级、37 项待取证**。

## 第三十九轮：失守战报入场、矿工扬土、战备卡面

- **失守战报入场**：先出现标题和战役信息，两行数值接力，徽章最后显现。保留成品版式、声音、原始数值和按钮；13 枚徽章可滚至末端，800 宽空战报可返回标题，0.115 秒采样的早期阶段点击重开仍可进入种子台。[改前录像](../../captures/art-review/r39/before/report/motion.avi) → [改后录像](../../captures/art-review/r39/after/report/motion.avi) · [标题先现](../../captures/art-review/r39/after/report/end-report-title.png) · [已落定](../../captures/art-review/r39/after/report/end.png)。
- **矿工扬土**：低土唇有暗穴和断根，轻尘和两种碎土分别抛起旋转，始终留在草上。实测出土前不可攻击、读档时刻、走向和退出后更换线路照旧；两种帮工的矿镐仍随手。[对照](../../captures/art-review/r39/after/miner/review-frames.png) · [小窗录像](../../captures/art-review/r39/after/miner-small/motion.avi) · [帮工出土](../../captures/art-review/r39/after/worker/worker-half-rise.png)。
- **战备卡面**：准备背包、有备无患、五花八门四档的图案和字、价分层。冻结已达标徽章和未涉及卡牌；核对店铺购买、锁定、售罄、原扩容数值及小窗领奖。[背包四档](../../captures/art-review/r39/after/packing/bag-grades.png) · [种袋四档](../../captures/art-review/r39/after/packing/choice-grades.png) · [花篮四档](../../captures/art-review/r39/after/packing/flowers-grades.png) · [小窗奖励](../../captures/art-review/r39/after/packing/reward-small.png)。

第三十九轮分项：**801 项，185 项达标待复查、394 项低于门槛、185 项已有证据待评级、37 项待取证**。[Windows 独立候选已隔离启动](../../captures/art-review/r39/after/candidate-title.png)。E 盘现用程序、个人存档和历史归档保持原样。

## 第四十轮：冲刺与近身动作、弹丸碎片、单格落地、冷暖卡面

- **橄榄球**：完整、破损各增一张后蹬，跨步和单脚蹬地分开。[四拍对照](../../captures/art-review/r40/after/football-final/charge-frames.png)。第一稿压低面罩后被高坚果盖住；重画高位探颈，真实扣血时合牙，保留旧掉甲条件与半血裂口。[高坚果前后对照](../../captures/art-review/r40/after/football-final/bite-frames.png) · [录像](../../captures/art-review/r40/after/football-final/motion.avi)。
- **矿工**：低持到过肩之间增加斜提和斜落两步，脚影贴着支撑腿移动；保留已达标的扬土、原钻地、出土、命中和换行时序。[改前改后分帧](../../captures/art-review/r40/after/miner/stride-frames.png) · [800×480 录像](../../captures/art-review/r40/after/miner-small/motion.avi)。
- **真实命中**：普通豌豆改深壳浅瓤，普通玉米改棕壳、奶色瓤和独立碎片；另用同画面的实际阳光检查轮廓与清场。元素豌豆、星弹、黄油和爆米花分支保持。[豌豆前后](../../captures/art-review/r40/after/projectile/pea-impact-frames.png) · [玉米与阳光](../../captures/art-review/r40/after/corn-sun/impact-and-sun.png) · [玉米小窗](../../captures/art-review/r40/after/corn-small/normal-impact.png)。
- **大力窝瓜**：单格压痕改用手绘断草和泥角，拥挤场景补一条低亮的暗轮廓；边角贴着被击中的格，不越到道路。确认常规、左下角和回家的玩法数值。[中段／左下角实图](../../captures/art-review/r40/after/squash-final/review-frames.png) · [消退分帧](../../captures/art-review/r40/after/squash-final/impact-timing.png)。
- **薄荷白卡、辣椒余温四档**：放大原徽图，名称、售价分区；只动指定卡面，不改独立徽章。检查小窗、原效果提示、实际购买、售罄和选领奖励。[五张前后](../../captures/art-review/r40/after/cards/thermal-rank-review.png) · [小窗提示](../../captures/art-review/r40/after/cards/thermal-hover.png) · [选领奖励](../../captures/art-review/r40/after/cards/thermal-reward-small.png)。

第四十轮分项：**801 项，196 项达标待全局复查、383 项低于门槛、185 项已有证据待评级、37 项待取证**。本轮依据上述实机证据复评 11 项；保留原玩法、数值与存档结构，未更新 E 盘现用程序及历史归档。

## 第四十一轮：持杆跨槛、普通奖励、背水一战紫金卡

- **撑杆入屋**：原先的胸前斜持接背后斜持，加入双手收成近竖的中间一步，杆头转动、落脚与门板遮挡分开。实测大窗、小窗和已跳过的空手形态，越线冻结、走进门、战报和重开路径照旧。[新旧录像分帧](../../captures/art-review/r41/after/vaulter/entry-timing.png) · [小窗换手](../../captures/art-review/r41/after/vaulter-small/report-pole-transfer.png)。
- **普通关奖励**：三张和七张候选分别留白，收窄说明牌，按悬停卡片显示名称、品质和效果。确认 800 宽三行长说明、三选一与七选三，以及实际刷新清除待领奖励和旧说明；独立的 Boss 奖励布局保持。[三／七张对照](../../captures/art-review/r41/after/reward/layout-review.png) · [最长说明](../../captures/art-review/r41/after/reward-long/reward-detail.png) · [大窗已选](../../captures/art-review/r41/after/reward-large/reward.png)。
- **背水一战**：紫阶用暗衬托铜闸，金阶减掉抢眼大角；其白／蓝卡和已达标独立徽章保持。验证真实补给铺上的名称、价格与领取界面中的选中章。[紫金架上与领奖对照](../../captures/art-review/r41/after/stand/stand-ranks.png)。

第四十一轮分项：**801 项，200 项达标待全局复查、379 项低于门槛、185 项已有证据待评级、37 项待取证**。四项复评通过；仍有低分与未评项，未放行或归档版本。

## 第四十二轮：传说卡框、慢步、补给道具与战场反馈

- **传说卡框**：常规金卡改用窄箔衬纸，图案、名字和价签分区；饱满籽粒、黄油时间、铲子骑士、细嚼慢咽已达标的大叶金框保留。[货架与领奖对照](../../captures/art-review/r42/after/supply/review-frames.png)。
- **肥料、阳光电池**：肥料袋用单块绿布补丁、折口和粗绳；电池改青釉、铜极与电符。核对四档实际货架、背包、持物和真阳光同屏，保留购买、原肥效与金电池八枚阳光。[四档对照](../../captures/art-review/r42/after/supply/edition-review.png) · [战场电池与阳光](../../captures/art-review/r42/after/supply/battery-held.png)。电池白、蓝、紫的旧框仍低于门槛。
- **普通步态**：画两张脚尖贴地的承重过渡，原头像、咬击、铁桶动作和冻结保持。[首排分帧](../../captures/art-review/r42/after/walker/slow-cycle.png)。
- **战斗反馈**：火豆在落点短闪裂壳、持续火苗留在角色身旁；爆米花低云从翼人两侧伸出，翼和身体仍遮住中央；植物末咬后先伏地再退，残根和碎叶分时收起。[火豆分帧](../../captures/art-review/r42/after/fire/hit-cycle.png) · [爆米花分帧](../../captures/art-review/r42/after/popcorn-final/bloom-cycle.png) · [植物折伏分帧](../../captures/art-review/r42/after/eaten/fold-cycle.png) · [反向帮工小窗](../../captures/art-review/r42/after/eaten-reverse/bite-settle.png)。

第四十二轮分项：**801 项，214 项达标待全局复查、369 项低于门槛、181 项已有证据待评级、37 项待取证**。四项此前未评分的电池卡已逐档纳入；本轮冻结已达标内容，未放行版本。

## 第四十三轮：失守徽章槽、大嘴花消化、割草机徽章与空能力页

- **失守徽章槽**：改为四种薄边磨砂托，滚动前后图案保持清楚；提示纸签放在战报左边，翻动徽章时收起。小窗核对十三项、尾项可见、六项数据与重开。胜利战报的卡框和失守入场时序保持。[新旧小窗对照](../../captures/art-review/r43/after/report-final/review-frames.png) · [提示与栏位](../../captures/art-review/r43/after/report-final/report-badge-tip.png)。
- **大嘴花**：闭唇与两侧鼓腮更像真正吃饱，存读档用同一张图，芽座、待机和实际吞食条件保持。[原画与小窗对照](../../captures/art-review/r43/after/chomper/review-frames.png) · [咬合到回位](../../captures/art-review/r43/after/swallow/read-cycle.png)。静态消化立绘达标；贴身巨锤遮挡及合口过渡仍在动画低分项。
- **秋名山车神**：徽章改为哑红铁、布袋、大暗胎和单道扫草痕；白蓝紫卡换衬纸，金卡保留窄箔，购买后的原割草机数量照旧。[四档真实货架](../../captures/art-review/r43/after/mower/review-frames.png)。
- **铲除与商店空态**：铲头抬向右侧，泥点离开两团退款阳光；落坑、原退款和重种照旧。[动作对照](../../captures/art-review/r43/after/shovel/review-frames.png)。能力列表用手绘田册标记空态，第一项能力入手时收起。[购入前后](../../captures/art-review/r43/after/shop-empty/review-frames.png)。

第四十三轮分项：**801 项，223 项达标待全局复查、360 项低于门槛、181 项已有证据待评级、37 项待取证**。十项复评、九项过门槛；保留玩法、数值与存档结构，仍未放行版本。

## 第四十四轮：小鬼跨槛、贴地余震、落地徽章与地刺卡

- **小鬼入屋**：[门槛前后分帧](../../captures/art-review/r44/after/imp/motion-review.png) · [小窗落脚](../../captures/art-review/r44/after/imp-small/report-shoe-plant.png)。沿用常规步态接近，追加落脚、侧身和转背，脚底随门槛落地。两种窗口下的遮挡、战斗冻结与战报照旧。
- **樱桃余震**：[两株同帧前后](../../captures/art-review/r44/after/echo-mix/review-frames.png) · [实机录像](../../captures/art-review/r44/after/echo-mix/motion.avi)。红色首爆和暖色贴地震环分开，较晚的焦土收尾；同帧二株、1 秒期限、实际覆盖和伤害核对。
- **落地生根与大屁股**：[货架前后](../../captures/art-review/r44/after/badges/review-frames.png) · [白档地刺小窗](../../captures/art-review/r44/after/spikeweed/spikeweed-white-small.png)。鲜芽的三道主根分开，窝瓜亮面与紫纸同时可辨；地刺使用深衬，保留其已达标图标。四档名称、末端价格、说明及地刺原伤害和持续时间保持。

第四十四轮分项：**801 项，236 项达标待全局复查、351 项低于门槛、177 项已有证据待评级、37 项待取证**。13 项据实际运行画面复评，未更新或归档安装。

## 第四十五轮：开发者滚动条、坚果碎壳、扳手与冰豆

- **开发者图册滚动条**：加深橄榄轨槽，用浅铜标出滑块；悬停和按下有不同颜色。800 宽实测鼠标滚轮、拖曳与无结果时隐藏轨槽。[改前](../../captures/art-review/r45/before/scroll/developer-products.png) → [拖动后](../../captures/art-review/r45/after/scroll/developer-scroll-drag.png)。
- **坚果**：完整壳重画明暗、沟槽和裂纹，种子栏、落点预览和战场用同一张图；两道原生命阈值分别掉落壳屑，续档显示正确破损程度。[完整、裂纹与缺口](../../captures/art-review/r45/after/walnut/review-frames.png) · [实际录像分帧](../../captures/art-review/r45/after/walnut/motion-review.png) · [种子栏与放置预览](../../captures/art-review/r45/after/walnut/guards-seed-preview.png)。
- **万能扳手**：钢颚、蜗杆、红搪瓷手柄共用一张重制图；在小窗核对真购买、背包、悬浮窗及原补一辆割草机的效果。[货架与背包对照](../../captures/art-review/r45/after/wrench/review-frames.png) · [实际放置](../../captures/art-review/r45/after/wrench/wrench-placed.png)。
- **冰豌豆**：先横向崩裂，再把晶屑向上扇开；800 宽确认与脚下冻结、减速雪花和头顶黄油同时可辨。寒星效果、弹道、伤害与原减速保持。[命中分帧](../../captures/art-review/r45/after/ice-final/motion-review.png) · [小窗叠加状态](../../captures/art-review/r45/after/ice-small-final/ice-pea-hit.png)。

第四十五轮分项：**801 项，242 项达标待全局复查、346 项低于门槛、176 项已有证据待评级、37 项待取证**。四项低分和两个相邻分项据实机证据复评，现用程序未更新。

## 第四十六轮：近景草坪、翼人收伞与冷暖货架

- **草坪**：用连续、低反差的割草纹拉开植物和僵尸的剪影，保留等大的矩形格、平行铺石和贯通马路。首末格实点成功，石板和道路拒绝种植；顶部撑杆在时钟下留出间距。[宽窗改前](../../captures/art-review/r46/before/field/1200x720.png) → [宽窗改后](../../captures/art-review/r46/after/field/1200x720.png) · [800 宽](../../captures/art-review/r46/after/field/800x480.png)。
- **翼人空投**：粗绳从伞沿贴近肩背，伞布接地后经历放气、侧折、落地三种姿态，最后留在原处逐渐退去。实测首行避开种植栏，触地前仍免伤，空中续档保留原时限。[实际录像分帧](../../captures/art-review/r46/after/winged-shoulder/motion-review.png) · [800 宽首行](../../captures/art-review/r46/after/winged-current-800/winged-drop-top.png)。本体振翅分项只验回归，维持原评分。
- **冰火两重天**：把两枚叠图改成同一粒横跨冷暖的种籽，细金缝分材质。实际商店、长悬浮窗和能力列表都能辨认；持有一项元素能力才能购买，购买自动补齐另一项。[改前改后对照](../../captures/art-review/r46/after/fusion/review-frames.png) · [完整提示实图](../../captures/art-review/r46/after/fusion/fusion-tooltip.png)。
- **超级市场、寒冰菇**：白／蓝／紫改成窄边衬纸，图、名、价格分区；保留原徽章和金卡。实际测普通档交易、背包和售罄，小窗四档并排核对。[实机前后对照](../../captures/art-review/r46/after/cold-shelf/review-frames.png)。

本轮素材：[连续草皮](../../assets/combat/mown_lawn_surface.png)、[三段伞布](../../assets/combat/airdrop_canvas_folds.png)、[融合种籽](../../assets/ui/fused_seed_badge.png)。素材要求分别为无透视的低反差平铺草皮、黄赭／红棕缝布三段透明画格，以及高对比的同一粒冷暖种籽。

第四十六轮分项：**801 项，252 项达标待全局复查、336 项低于门槛、176 项已有证据待评级、37 项待取证**。十项据实际画面复评，现用安装和历史归档保持原样。

## 第四十七轮：三条跨槛路线、换架反馈、图册选项和落点特效

- **路障、破损铁桶、弃杆撑杆**：装备画入侧背和背向姿势，空手撑杆抬掌靠向门板、随后收掌走入暗处。路障白箍、破桶缺口和撑杆的空手状态贯穿过场；保留门板回遮、独立脚影、六项战报和重开流程。[路障录像分帧](../../captures/art-review/r47/after/conehead/motion-review.png) · [破损铁桶](../../captures/art-review/r47/after/buckethead_damaged/motion-review.png) · [弃杆撑杆](../../captures/art-review/r47/after/pole_vault_no_pole/motion-review.png) · [三条路线 800 宽](../../captures/art-review/r47/after/small-review.png)。
- **换架、分类选择器**：整架刷新上层先、下层后，仅卡面短距离入架；锁定牌全程清楚，独立翻页保持原淡入。图册下拉木框内以铜钉提示当前分类，深浅底纹单独提示焦点；核对筛选、锁定、购买、付费刷新及金币不足时的禁用状态。[换架录像分帧](../../captures/art-review/r47/after/shop/motion-review.png) · [下拉前后](../../captures/art-review/r47/after/filter-final/review-frames.png)。
- **水壶白／蓝／紫卡**：换窄边衬纸，放大原水壶，保留金卡。普通档实测售价、售罄、背包以及回战斗对种子卡降低原冷却时间。[货架和悬浮窗](../../captures/art-review/r47/after/watering/review-frames.png)。
- **西瓜陨石与全场樱桃**：西瓜在接地时裂成两瓣，瓜皮和籽沿不同短弧落下，仍在 Boss 下层；普通右下角与传说首行都保留范围、数值与翼人免疫。[西瓜录像分帧](../../captures/art-review/r47/after/meteor-final/motion-review.png) · [传说首行 800 宽](../../captures/art-review/r47/after/meteor-top/meteor-peak.png)。全场樱桃平滑热浪边缘，改掉等距火星；小窗边缘仍偏淡，留在低分队列。[原样与新版录像分帧](../../captures/art-review/r47/after/nuke-final/motion-review.png) · [小窗](../../captures/art-review/r47/after/nuke-final-small/nuke-ash-near.png)。

本轮素材：[整装跨槛](../../assets/combat/armored_threshold_stride.png)、[弃杆撑杆门槛](../../assets/combat/vaulter_empty_threshold.png)、[瓜体破裂](../../assets/combat/melon_impact_pieces.png)。原画要求分别是完整路障／破桶两种背向过渡、空手运动员探掌与转肩，以及双色果瓤、瓜皮、单籽在小尺寸仍可识别。

第四十七轮分项：**801 项，261 项达标待全局复查、327 项低于门槛、176 项已有证据待评级、37 项待取证**。十项复评、九项达标；现用安装和历史归档保持原样。

## 第四十八轮：玉米抛射、泥土落地、普通樱桃与杂耍大师

- **玉米抛射**：裁掉源图边缘的浅透明像素，保留玉米、黄油、爆米花三种不同剪影。首排三投时，折回同排的两粒各有可见轨迹和脚下投影；真实两点仍相差 16 逻辑单位，伤害、落点、时间和飞行续档照旧。[首排对照和三投](../../captures/art-review/r48/after/corn-spread-final/review-frames.png) · [实际三投录像](../../captures/art-review/r48/after/corn-spread-final/motion.avi)。
- **种植落地**：接触草面时抛出不同速度的泥块和飞叶，起土留在格内；地刺的幅度按低矮体型缩小。实机核对首末边草地、大蒜与地刺道具、无效点击及原种植计数。[向日葵实机分帧](../../captures/art-review/r48/after/planting/motion-review.png) · [三种植物前后实图](../../captures/art-review/r48/after/planting/review-frames.png)。
- **普通樱桃**：爆心在草坪边自然收窄，手绘余火向草地内铺开，步道保持清楚。左上普通爆炸与右上同时双爆验证各自原范围和伤害；余震、全场爆炸保持各自原来的表现路线。[双方边缘与余震](../../captures/art-review/r48/after/cherry-final/review-frames.png) · [双爆录像](../../captures/art-review/r48/after/cherry-pair-final/motion.avi)。
- **杂耍大师**：以单瓶和铜补给箭替代三件工具组合，四档同屏比较；货架、说明和能力列表共用徽章。白档实买后下一关只补一种道具一个。[四档与悬浮窗对照](../../captures/art-review/r48/after/juggler/review-frames.png) · [能力列表实图](../../captures/art-review/r48/after/juggler/juggler-owned.png)。

本轮新增：[种植泥土和飞叶三件](../../assets/combat/seed_soil_contact.png)、[樱桃贴地余火](../../assets/combat/cherry_ground_embers.png)、[单瓶补给徽章](../../assets/ui/juggler_refill.png)。

第四十八轮分项：**801 项，269 项达标待全局复查、319 项低于门槛、176 项已有证据待评级、37 项待取证**。八项通过实机复评，现用安装和历史归档保持原样。

## 第四十九轮：八组补给卡、南瓜罩道具图与自爆僵尸

- **八组补给卡**：在小窗分别比较 Boss猎人、超音波豌豆、星光增幅、寒星、急速辣椒、土豆肥料、进口车厘子和二次爆破的白／蓝／紫／金四档。窄边让长短名称和画片分开；金档收敛箔光并抬高价格，保留正常悬停、售罄与原稀有度。星光增幅的橙色彗尾仍容易读成火星，四档保留在低分队列。[远程组前后](../../captures/art-review/r49/after/cards/ranged-review.png) · [庭院组前后](../../captures/art-review/r49/after/cards/garden-review.png) · [实际交互录像](../../captures/art-review/r49/after/cards-film/motion.avi)。
- **南瓜罩**：厚皮、水平方向的切口和内凹雕面由同一张图画成，商品、背包、悬浮窗、持物共用。保留战场盾壳原画、原价及金档 1200 护盾。[四档及背包对照](../../captures/art-review/r49/after/pumpkin/review-frames.png) · [实际套盾](../../captures/art-review/r49/after/pumpkin/pumpkin-applied.png)。
- **自爆僵尸**：支撑影随落地靴的位置变化；引线到原期限后先闪金火，再出现逐渐淡去的暖灰烟，和樱桃爆炸分开。核对大窗、小窗的三姿、点火、同格销毁、相邻格保留及南瓜罩原护盾和续档。[大窗实机录像分帧](../../captures/art-review/r49/after/runner-shell/motion-review.png) · [800 宽余烟](../../captures/art-review/r49/after/runner-small/runner-smoke.png)。

本轮新增：[南瓜罩图标](../../assets/portraits_v2/items/pumpkin_shield_badge.png)、[自爆金火与灰烟画片](../../assets/combat/runner_soot_pop.png)。

第四十九轮分项：**801 项，303 项达标待全局复查、289 项低于门槛、172 项已有证据待评级、37 项待取证**。38 项逐一复评，34 项达标，星光增幅四档仍待修。现用安装和历史归档保持原样。

## 第五十轮：小图、零元购票根和战斗范围提示

- **水壶、寒冰豌豆**：按小窗口重画壶嘴孔和完整冰壳剪影。背包、能力列表、悬浮窗和战术工具栏的对应状态使用同一版小图；完整商品立绘继续用原图。[实机前后对照](../../captures/art-review/r50/after/icons/review-frames.png) · [手持和战术工具栏](../../captures/art-review/r50/after/icons/small-emblems-held.png)。
- **零元购**：铜币与斜杠压在单张宽票根，白、蓝、紫、金逐档核对名称、价签和边框。实测仅首单消费免费名额、用完后同页无法再买且余额不变。[800 宽四档和耗尽状态](../../captures/art-review/r50/after/icons/free-purchase-editions.png) · [1200 宽可买状态](../../captures/art-review/r50/after/ticket-mower/shelf-blue.png)。
- **舞王集结灯光**：金和淡紫的波纹压在鞋底后方，路缘的小窗仍能分清脚下灯光和血条。出场五束；补位时只照舞王及新成员，原站位、咬击、血量关系及补召时序通过。[前后录像分帧](../../captures/art-review/r50/after/dance-floor/review-frames.png) · [路缘实机录像](../../captures/art-review/r50/after/dance-edge/motion.avi)。
- **地雷**：以爆心抛土和被击草格的落尘代替矩形描边。大窗能区分爆心及余波；800 宽六人交错时，两翼余尘会被遮住，仍保留 **8.96**。原十字伤害、对角免伤、延迟和 500 毫秒的效果寿命已验。[前后录像分帧](../../captures/art-review/r50/after/mine/review-frames.png) · [六人小窗录像](../../captures/art-review/r50/after/mine-crowd/motion.avi)。

第五十轮分项：**801 项，311 项达标待全局复查、285 项低于门槛、168 项已有证据待评级、37 项待取证**。九项实机复评，八项达标。只修改 Godot 源工程，现用安装和历史归档保持原样。

## 第五十一轮：四条入屋路线补上承重脚

- **伴舞**：[连续帧前后对照](../../captures/art-review/r51/after/backup_dancer/threshold-comparison.png) · [800 宽落脚](../../captures/art-review/r51/after/backup_dancer-small/loss-contact.png)。保留米色鞋、紫衣和棕发。抬膝进入门内后放低拳头，前鞋踩实，再融进暗处。
- **橄榄球**：[全盔](../../captures/art-review/r51/after/football/threshold-comparison.png) · [破损](../../captures/art-review/r51/after/football_damaged/threshold-comparison.png) · [破损 800 宽落脚](../../captures/art-review/r51/after/football_damaged-small/loss-contact.png)。同一转肩、收拳和前鞋承重动作分别绘制完好和受损护甲，破口来自战斗中的实际伤害，转背后仍可辨认。
- **自爆僵尸**：[连续帧前后对照](../../captures/art-review/r51/after/exploder/threshold-comparison.png)。保持破马甲、交叉背带及肩后火星；跨门时手退回腰侧，前靴先落地，再抬后靴转入门内。

三张透明画片：[伴舞后侧落地](../../assets/combat/disco_crew_door_contact.png)、[全盔和破损护甲并排承重](../../assets/combat/football_door_contact.png)、[自爆僵尸收手落脚](../../assets/combat/exploder_door_contact.png)。以原门廊立绘为参照生成四个完整姿态，保持服装和头身比例；逐张标定前脚、色光与门槛的关系。现有门板、门框与镜头轨迹继续使用。

四条大窗路线及两条小窗路线均从真实越线进入演出，确认战斗冻结、门板遮挡、前鞋承重、头盔状态、暗处消失、六项战报及「再开一轮」。第五十一轮分项：**801 项，315 项达标待全局复查、281 项低于门槛、168 项已有证据待评级、37 项待取证**。现用安装和历史归档保持原样。

## 第五十二轮：成交落印和锁扣分开反馈

售罄纸签从价签上方来、贴合后短时收紧；缩短落差以留出商品名的可读空间。锁扣绕自己的顶部回拨，卡片保持原位。原悬浮窗与金币滚动继续使用。[800 宽前后关键帧](../../captures/art-review/r52/after/shop-buy/feedback-review.png) · [实际商店录像](../../captures/art-review/r52/after/shop-buy/motion.avi)。定向路径验证正常购买、售罄重复点击无扣款、锁定／解锁、锁品刷新保留、两层分页及其余原有交易状态。

第五十二轮分项：**801 项，316 项达标待全局复查、280 项低于门槛、168 项已有证据待评级、37 项待取证**。

## 第五十三轮：五张指定档位的商品卡

白色冷静辣椒、一毛不拔、蓄力射击，蓝色自动拾取阳光和紫色土豆连锁使用窄边卡纸，留出画片、卡名、金币三个层级；同组其他档位维持原样。对照 800 宽货架和五张完整悬浮详情，实测自动拾取阳光按原价购入、售罄、进入「能力列表」。[卡面前后](../../captures/art-review/r53/after/cards/card-comparison.png) · [五张悬浮详情](../../captures/art-review/r53/after/cards/description-review.png) · [真实交易](../../captures/art-review/r53/after/cards/sun-sold.png)。

第五十三轮分项：**801 项，321 项达标待全局复查、275 项低于门槛、168 项已有证据待评级、37 项待取证**。

## 第五十四轮：小窗密集战斗的三种反馈

- **辣椒寒霜**：两端各有短时碎冰，右侧沿草边扬起，靠近坚果仍能辨认。首行只扫两行、持续冻结无伤害，种植栏与 Boss 位于特效上方。[路沿前后连续帧](../../captures/art-review/r54/after/ice/motion-comparison.png) · [实机录像](../../captures/art-review/r54/after/ice/motion.avi)。排除测试回调持有战斗对象造成的退出泄漏后，[同一画面路径的退出检查](../../captures/art-review/r54/after/ice/cleanup.log)正常。
- **冷冻、黄油、燃烧与减速叠加**：只在四态同时有效时加贴鞋前冰棱，翅膀遮住贴地冰时仍留一截冷色。解冻和黄油到期不牵连仍在生效的火焰与减速。[连续帧对照](../../captures/art-review/r54/after/butter/motion-comparison.png) · [解冻实图](../../captures/art-review/r54/after/butter/butter-thaw.png)。
- **断报纸**：主碎页先顺着角色朝向甩开，另几片分时折落；并排的另一只报纸僵尸保持读报，能看清谁失去报纸。实测暂停冻结碎片、惊愕时停步、暴怒速度与咬击间隔保持。[连续帧对照](../../captures/art-review/r54/after/paper/motion-comparison.png) · [实机录像](../../captures/art-review/r54/after/paper/motion.avi)。

第五十四轮分项：**801 项，324 项达标待全局复查、272 项低于门槛、168 项已有证据待评级、37 项待取证**。原安装、存档和历史归档保持原样。

## 第五十五轮：翼人的斜展、首行空投与锁扣小章

- **翼人振翅**：平展与下压之间补同一画风的[斜展画片](../../assets/combat/aviator_wing_transfer.png)，由斜展过渡两次，保持着地投影、原扑击与门廊画片。按旧画片的脚点、护目镜亮度和翅宽校准。[前后连续帧](../../captures/art-review/r55/after/winged/flight-comparison.png) · [实际完整录像](../../captures/art-review/r55/after/winged/motion.avi)。
- **首行空投**：缩小后的张开伞用[加粗浅边的编绳](../../assets/combat/airdrop_canvas_compact.png)接到肩背，其他行与两张收折姿保留。800／1200 宽分别核对种植栏间距、伞衣折落，原下落免伤、读档期限和落地判定通过。[首行伞前后对照](../../captures/art-review/r55/after/canopy-comparison.png)。
- **锁扣小章**：紧凑卡面上的[黄铜锁](../../assets/ui/market_lock_tab.svg)加厚锁梁、加深钥匙孔，仍留在独立右上角。保留移动回摆、正常展示售价、锁定说明和锁品刷新保留。[800 宽前后实图](../../captures/art-review/r55/after/lock-comparison.png) · [商店实机录像](../../captures/art-review/r55/after/market/motion.avi)。

第五十五轮分项：**801 项，327 项达标待全局复查、269 项低于门槛、168 项已有证据待评级、37 项待取证**。

## 第五十六轮：三张指定档位卡面和三个随身小图

- 金档超级市场、金档寒冰菇压低边框箔光，让店铺与冰晶各自成为主图；白档以财服人采用窄边卡纸，其他档位维持原呈现。实机核对卡名、价签与真实成交，超级市场仍扣原价、贴售罄签并写入能力列表。
- [小火豌豆](../../assets/ui/fire_pea_compact.png)用鲜绿豆体和窄红尾区分阳光，[金币磁铁](../../assets/portraits_v2/items/coin_magnet_compact.png)用暗红磁身、冷钢端头和独立金币下缘，[复制手套](../../assets/portraits_v2/items/copy_glove_compact.png)用同版掌垫、两种帆布和错位袖口。全尺寸商品仍用原画，能力列表、背包、悬浮窗及战术栏使用各自的小图。[前后实图对照](../../captures/art-review/r56/after/market/market-comparison.png) · [真实购买录像](../../captures/art-review/r56/after/market/motion.avi) · [战斗持物](../../captures/art-review/r56/after/market/battle-held.png)。

第五十六轮分项：**801 项，333 项达标待全局复查、263 项低于门槛、168 项已有证据待评级、37 项待取证**。当前只改 Godot 源工程。

## 第五十七轮：炮口、半合颌和火星起落

- **普通三线机枪**：绘制层让各口的淡绿气流从弹群的上下漏出，前向豌豆越过口沿时才显示到完整大小。三线各四颗、后方单颗、实际弹道及伤害保持。[前后连续实机帧](../../captures/art-review/r57/after/shot/motion-comparison.png) · [录像](../../captures/art-review/r57/after/shot/motion.avi)。
- **大嘴花**：用原扑咬画片作参考补一张[半合颌](../../assets/combat/chomper_jaw_inbetween.png)，保持茎底和原来的四枚背刺，口沿轻收时仍可在前景巨锤旁看见牙齿。核对正常吞食、Boss 免疫、消化读档和原慢慢咀嚼分支。[前后连续帧](../../captures/art-review/r57/after/chomp/motion-comparison.png) · [实际恢复](../../captures/art-review/r57/after/chomp/chomp-recovered.png)。
- **火焰杨桃**：初段五角火闪沿射线斜上扬，后段小火屑消失，腿旁的持续火焰留在原位置。实测火星命中、烧伤与短爆闪先于燃烧结束。[前后命中帧](../../captures/art-review/r57/after/star/motion-comparison.png) · [烧伤实图](../../captures/art-review/r57/after/star/fire-star-burning.png)。

第五十七轮分项：**801 项，336 项达标待全局复查、260 项低于门槛、168 项已有证据待评级、37 项待取证**。未改现用安装、个人存档和历史版本。

## 第五十八轮：Boss 图鉴、门廊布光和割草动势

- **Boss 图鉴**：右栏增加[手绘林地内页](../../assets/ui/boss_folio_inset.png)，翼人展开后不再缩成窄条，巨人锤面留出边距。800／1200 宽逐个浏览五种 Boss，复查普通僵尸预览、空结果状态和放置操作。[巨人与翼人前后](../../captures/art-review/r58/boss-comparison.png) · [舞王小窗](../../captures/art-review/r58/after/boss/boss-dancer.png)。
- **失守门廊**：对暖墙、门灯附近与草坪交界分别布光，门板及遮挡层跟随同一色调。普通僵尸和巨人的越线、跨槛、进屋、战报及再开一轮均走原流程。[门廊前后](../../captures/art-review/r58/porch-comparison.png) · [巨人实际越线后录像](../../captures/art-review/r58/after/porch-giant/motion.avi)。
- **割草机**：三组[手绘草屑](../../assets/combat/mower_grass_clippings.png)沿车轮位移扬起，画在车后且限于草坪，首次实机检查后调大草茎。邻行不受影响，暂停时草屑与车轮一同冻结，出界后清理。[逐帧前后](../../captures/art-review/r58/mower-frames.png) · [实机录像](../../captures/art-review/r58/after/mower-final/motion.avi)。

第五十八轮分项：**801 项，339 项达标待全局复查、257 项低于门槛、168 项已有证据待评级、37 项待取证**。

## 第五十九轮：十三张补给铺卡面

指定的七张金档卡降低金箔浮光、上移名签；指定的六张白／蓝档卡使用更窄的边纹和暗底衬图。卡面限定在商店的具体档位，原徽章、价格、效果、奖励页与非目标档位保留。真实选购金档水壶按原价扣款，售罄章和背包数量更新，纸质悬浮窗保留完整说明。[800 宽分组前后](../../captures/art-review/r59/shelf-comparison.png) · [悬浮窗](../../captures/art-review/r59/after/cards/watering-tip.png) · [标准窗口成交后](../../captures/art-review/r59/after/cards/paper-b-large.png)。

第五十九轮分项：**801 项，352 项达标待全局复查、244 项低于门槛、168 项已有证据待评级、37 项待取证**。现用安装和历史归档保持原样。

## 前 50 项优先审查：仅实机取证和评分

从未评分项中按玩家影响审查前 50 项，保留原排名。动画按实际运行录像及关键帧评分；界面重点对照 1200×720 与 800×480。首评为 **4 项达标、46 项低于门槛**，具体维度、扣分和原始证据见[前 50 项报告](top50-audit.md)。

总表现为 **801 项，356 项达标待全局复查、290 项低于门槛、144 项已有证据待评级、11 项待取证**。除此 50 项外，原有评分和证据状态保持原样。

## 第六十轮：先修前 50 项中分数最低的五项

- **通用悬浮提示**：战斗的植物信息、Boss 提示和道具效果各自在对应栏位外侧打开，并保留原成本与能力文案。种子台把候选信息留在种子档案，空位提示移到编队标题旁。[战斗小窗](../../captures/art-review/r60/hover-small/battle-boss-hint.png) · [种子台](../../captures/art-review/r60/hover-small/seed-empty-hint.png)。
- **场景切换**：用同一画面内的软边揭页衔接种子台、战斗与奖励，保留完整上一帧的 HUD；刚关闭的弹窗不纳入离场画面。[战斗入场中帧](../../captures/art-review/r60/final-small/transition-game-mid.png) · [连续录像](../../captures/art-review/r60/final-large/motion.avi)。
- **新战役、继续战役与覆盖确认**：用三张日志卡区分已存、空档、无法读取；继续战役只开启有效档。覆盖提示有独立纸面并默认聚焦取消，直到实际保存才会写档。[新战役](../../captures/art-review/r60/slots-final-small/slots-new.png) · [继续战役](../../captures/art-review/r60/slots-final-small/slots-continue.png) · [覆盖确认](../../captures/art-review/r60/final-large/overwrite-dialog.png)。

800×480 和 1200×720 的取证在独立 Windows 后台桌面运行真实 Compatibility 渲染。复验了悬停、按下与禁用、两种确认、读档和战役转场；[从标题打过两关、购买、保存、续回商店及进入第三关](../../captures/art-review/r60/player-flow/run.log)通过。

五项复评均达标。前 50 项累计 **9 项达标、41 项低于门槛**；总表为 **801 项，361 项达标待全局复查、285 项低于门槛、144 项已有证据待评级、11 项待取证**。本轮只更新 Godot 工程源文件，现用安装保持不变。

## 第六十一轮：巨人锤击与僵尸退场

- **锤击**：按原 3 秒蓄力结算点播放下劈、触地、碎屑和抬锤。第一行用另画的低姿让锤头、脸和握柄留在 HUD 下；中间行沿用原过肩蓄力。自然接触后的两种窗口、暂停、蓄力读档和薄荷保护均通过。[改前后及关键帧](../../captures/art-review/r61/hammer-final-review.png) · [标准窗口录像](../../captures/art-review/r61/hammer-large/motion.avi) · [首行小窗录像](../../captures/art-review/r61/hammer-top-low/motion.avi)。
- **受击与退场**：普通僵尸后仰撑地，巨人撑锤跪倒，翼人先收翼落下；击倒后的影子仍在本行，和淡出同步。两种窗口都核对非致死受击、实际击倒、奖励与暂停。[关键帧](../../captures/art-review/r61/defeat-final-review.png) · [真实击倒录像](../../captures/art-review/r61/defeat-final-large/motion.avi) · [画片与提示词要点](r61-poses.md)。

两项复评达标；巨人全套动作复到 8.87，仍缺搬锤走路时的承重脚变化。前 50 项累计 **11 项达标、39 项低于门槛**；总表为 **801 项，363 项达标待全局复查、283 项低于门槛、144 项已有证据待评级、11 项待取证**。

## 第六十二轮：小鬼啃咬、禁用按钮与装备落地

- **小鬼**：保留秃头、灰绿色皮肤和原跑姿；接触后切换手绘啃咬，给脸留出空间，击倒后坐落在本行。[关键帧](../../captures/art-review/r62/imp-and-buttons-review.png) · [标准窗录像](../../captures/art-review/r62/imp-large/motion.avi) · [小窗录像](../../captures/art-review/r62/imp-small/motion.avi)。
- **种子台禁用木牌**：独立低饱和木面有更清楚的文字，0／9 株分别显示还缺 10／1 株，选满恢复进入草坪。[小窗实图](../../captures/art-review/r62/seed-small/seeds-one-missing.png)。
- **装备落地**：路障裂片和铁片只在破损阈值弹出；护甲耗尽时才飞出旧装备，按僵尸走向反弹，落地后贴同排接触阴影。[装备关键帧](../../captures/art-review/r62/gear-review.png) · [标准窗录像](../../captures/art-review/r62/gear-large/motion.avi) · [小窗录像](../../captures/art-review/r62/gear-small/motion.avi) · [画片与提示词要点](r62-poses.md)。

两种窗口均在后台实机复查；记录包括小鬼正常接敌、击倒与邻行，禁用与选满切换，以及不同装备阈值、反向帮工、暂停与清场。三项复评达标。前 50 项累计 **14 项达标、36 项低于门槛**；总表为 **801 项，366 项达标待全局复查、280 项低于门槛、144 项已有证据待评级、11 项待取证**。

## 第六十三轮：战斗里的战术工具和收纳槽

满载木匣仍在草坪底边；黄铜键牌、道具画片和数量横向分开，空槽压出壶形凹陷。跟手道具留在游玩区域，移到计时、种植栏或木匣时隐去。选中边缘与悬停有区分；纸签打开时显示库存和效果，暂停压暗并禁用。用过一次但还有库存时，原槽只更新数字和画片反馈。[800 × 480 同一战斗对照与各状态](../../captures/art-review/r63/bag-review.png) · [实机录像](../../captures/art-review/r63/final-large/motion.avi) · [小窗跟手道具](../../captures/art-review/r63/final-small/bag-held.png)。

800 × 480 与 1200 × 720 实机验证了两格与六格、按下和悬停、快捷键、右键取消、薄荷触发、浇水壶点种子卡、复制手套点另一个槽及暂停。小窗另以首评同一满员布阵复拍。两项复评达标。前 50 项累计 **16 项达标、34 项低于门槛**；总表为 **801 项，368 项达标待全局复查、278 项低于门槛、144 项已有证据待评级、11 项待取证**。

## 第六十四轮：普通帮工的持镐接敌

从原来的单脚悬空的啃咬改为屈膝着地、抱镐站稳以及坐倒。手始终握着同一把镐，脚底、镐柄和前景坚果分层；本轮沿用原出土、行走、啃咬和击倒结算时间。[修改前后与首行小窗](../../captures/art-review/r64/worker-review.png) · [标准窗录像](../../captures/art-review/r64/final-large/motion.avi) · [小窗录像](../../captures/art-review/r64/final-small/motion.avi) · [画片与提示词要点](r64-poses.md)。

两种窗口均走了自然出土、接敌、啃咬、非致死受击和退场；核对相邻行、原伤害和奖励、暂停与清场。普通帮工由 **8.48 提升至 8.97**，仍保留为低于门槛：原两帧走姿接站稳偏快，小窗里接触时还会遮住少量镐尖。前 50 项仍为 **16 项达标、34 项低于门槛**。

## 第六十五轮：头目木牌和薄荷轮廓

- **头目木牌**：红胡桃木上单列头目名称、关数、倒计时和深槽进度；铜钉标出两波，悬停可读秒数，并随预警和开打即时换词。核对五位头目名、普通关、120／210 秒事件、巨人实际进场及续档；原计时保留。[实机对照](../../captures/art-review/r65/boss-review.png) · [小窗录像](../../captures/art-review/r65/final-boss-small/motion.avi) · [画片与提示词](r65-plaque.md)。
- **薄荷**：沿当前植物画片和南瓜护罩闪青白边，保留花脸、叶色、冰杨桃颜色及普通受伤闪白。实机验证库存扣减、原保护时长、贴身僵尸啃咬、后种植物、暂停、续档和到期。[实机对照](../../captures/art-review/r65/ward-review.png) · [标准窗录像](../../captures/art-review/r65/final-mint-large/motion.avi)。

两项在 800 × 480 和 1200 × 720 后台实机复评达标。前 50 项累计 **18 项达标、32 项低于门槛**；总表为 **801 项，370 项达标待全局复查、276 项低于门槛、144 项已有证据待评级、11 项待取证**。

## 第六十六轮：向日葵产光与两种带盔帮工

- **向日葵**：单头与双头分别画闭眼下沉、开瓣和低垂。阳光仍从原处出现和拾取，未收取时让过花瓣，首行中央的拾取提示也绕开花脸和阳光。实机通过产出数值和时间、原命中范围、暂停、待收状态续档及被啃倒。[实机对照](../../captures/art-review/r66/flower-review.png) · [标准窗录像](../../captures/art-review/r66/final-flower-large/motion.avi) · [小窗录像](../../captures/art-review/r66/clear-flower-small/motion.avi)。
- **铁桶与路障帮工**：两种帽各自有完整／破损的换脚、站稳、啃咬和坐地画片；帽和镐始终与头手贴合。先有碎片、活着跨过脱盔阈值时才落下整件；被击倒按最后戴着的状态坐落。两个窗口均核对真实向右出土、实际咬伤、破损与掉帽、暂停及奖励。[实机对照](../../captures/art-review/r66/armor-review.png) · [标准窗录像](../../captures/art-review/r66/final-armor-large/motion.avi) · [小窗录像](../../captures/art-review/r66/final-armor-small/motion.avi)。

[实机连续帧](../../captures/art-review/r66/sequence-review.png)呈现花头预备和换脚时的承重变化；[画片与提示词](r66-poses.md)记录正式集成资源。三项复评达标。前 50 项累计 **21 项达标、29 项低于门槛**；总表为 **801 项，373 项达标待全局复查、273 项低于门槛、144 项已有证据待评级、11 项待取证**。

## 第六十七轮：豌豆动作和购物目录

- **豌豆射手**：原立绘按头、茎、根分区回弹。复拍发现三线机枪射出的十二颗豆子会盖住喷口，改用更小的密集弹画幅，实际弹道和伤害保持。检查前后发射、暂停、薄荷描边、命中和啃倒。[修改前](../../captures/art-review/top50/current/direct-combat/motion.avi) · [密集出豆初稿](../../captures/art-review/r67/check-pea-small/split-shot.png) · [小窗实录](../../captures/art-review/r67/motion-small/motion.avi) · [标准窗实录](../../captures/art-review/r67/motion-large/motion.avi)。
- **购物目录**：[选中前后](../../captures/art-review/top50/current/final-interface/catalog-ready.png) → [可换数量](../../captures/art-review/r67/ticket-small/catalog-ready.png) → [换货结果](../../captures/art-review/r67/ticket-large/catalog-used.png)。验证紫色目录在六格满包时消耗一份，余额不变，三张新货与实际替换一致；保留锁定及售罄商品。[新货再锁定](../../captures/art-review/r67/ticket-small/catalog-relocked.png) · [无货禁用](../../captures/art-review/r67/ticket-small/catalog-empty.png) · [实录](../../captures/art-review/r67/ticket-small/motion.avi)。

## 第六十八轮：樱桃的两次爆发

[原角落实录](../../captures/art-review/top50/current/cherry/motion.avi) → [小窗复拍](../../captures/art-review/r68/cherry-small/motion.avi) · [标准窗复拍](../../captures/art-review/r68/cherry-large/motion.avi)。果实在第一拍膨起，受击格上的余火向外围推开；有二次引爆时，果实重新显形后收紧。验证[右上两株并发](../../captures/art-review/r68/paired/cherry-double-corner.png)和[首爆与余震同帧](../../captures/art-review/r68/mixed/echo-and-primary.png)，原伤害、角落裁切、间隔 1 秒及续档时刻一致。

## 第六十九轮：资源到账和普通关战斗栏

- [旧战斗栏](../../captures/art-review/top50/current/small-battle/view.png) → [800×480](../../captures/art-review/r69/battle-800x480/view.png) · [1200×720](../../captures/art-review/r69/battle-1200x720/view.png)。种子包分开显示冷却、价格和植物；实际点击首末格种植扣费，草地两侧仍拒绝落种。
- 金币首次复拍发现多枚汇入时短暂经过余额前方，改为从木牌下方进入。[小窗录像](../../captures/art-review/r69/underlay-small/motion.avi) · [标准窗录像](../../captures/art-review/r69/underlay-large/motion.avi)。验证单次击倒、九只连收、磁铁翻倍、暂停、存档金额和商店扣费。显示用的飞币最多六枚，实际余额在击倒时到账。
- 阳光按实际拾取进度飞入，到账才显示增量。两颗普通阳光合计 +50，两颗蓝色膨胀阳光合计 +70，与金币 +10 同屏分列。[小窗录像](../../captures/art-review/r69/finish-small/motion.avi) · [标准窗录像](../../captures/art-review/r69/finish-large/motion.avi) · [同屏读数](../../captures/art-review/r69/finish-large/credited.png)。

## 第七十轮：战前种子台

[原交互](../../captures/art-review/top50/current/seed-input/motion.avi) → [小窗录像](../../captures/art-review/r70/tray-small/motion.avi) · [标准窗录像](../../captures/art-review/r70/tray-large/motion.avi)。纸袋与画片分层抬起，底部阴影留在台面。编队预览从跟随指针改为进入槽时吸附，解决标记遗漏和遮住计数牌的问题。[悬停](../../captures/art-review/r70/tray-small/seeds-hover.png) · [放手前](../../captures/art-review/r70/tray-small/seeds-target.png) · [放手后](../../captures/art-review/r70/tray-large/seeds-full.png)。两种尺寸均实测从第十位移到第一位、撤选、补满、键盘切换和按编队顺序开局。

## 第七十一轮：作家落笔、受击和退场

- 作家本体 **8.62 → 9.05**。[原动作](../../captures/art-review/top50/current/writer-row/motion.avi) → [标准窗轻击、重击和坐落](../../captures/art-review/r71/fall/motion.avi) · [小窗首排](../../captures/art-review/r71/fall-small/motion.avi)。补上预备、护书和坐地三姿。实测 20、120 两档伤害、击败一次结算一次、暂停停帧、血条和退场清理。复拍发现[金币从眼前穿过](../../captures/art-review/r71/first-row/writer-fall.png)，改成[绕到身侧](../../captures/art-review/r71/fall-small/writer-fall.png)，另验[多笔奖励、磁铁和商店余额](../../captures/art-review/r71/arc/motion.avi)。
- 墨迹与碎片 **8.96 → 9.03**。首版[巨手完全遮住作家](../../captures/art-review/r71/mark/writer-single-ink.png)，第一次换向后[抬腕仍擦过脸](../../captures/art-review/r71/stroke/writer-single-middle.png)。最终按两者横向距离调整角度，保留巨手尺寸。[落笔状态](../../captures/art-review/r71/left-final/writer-single-ink.png) · [左侧单株](../../captures/art-review/r71/left-final/motion.avi) · [右侧反手](../../captures/art-review/r71/right-final/motion.avi) · [角落续档定位](../../captures/art-review/r71/corner/writer-edge-middle.png)。
- [首排](../../captures/art-review/r71/sweep/motion.avi)和[中排](../../captures/art-review/r71/mid-final/motion.avi)从下方入笔，审稿提示移至底栏。逐帧对照落墨、抬腕、[整排碎裂](../../captures/art-review/r71/sweep/writer-row-crumble.png)与散尽。单株保留其余两株；整排清除五株，邻行一株保留。两种划除动作各 9.04，落笔静态补证首评 9.05。

## 第七十二轮：舞王的咬击、惊退和谢幕

舞王动作 **8.63 → 9.05**。以原有舞衣和脸为准补绘[三姿](../../assets/combat/disco_finale.png)，将[原本的指挥手势](../../captures/art-review/top50/current/dancer/dance-bite.png)留给集结，真实咬击时[屈膝前扑](../../captures/art-review/r72/stage-large/dance-bite.png)。[挨打伸掌](../../captures/art-review/r72/finale/dance-recoil.png)和[跪地谢幕](../../captures/art-review/r72/finale/dance-bow.png)分开，金币从侧上方离开。

[原队形](../../captures/art-review/top50/current/dancer/dance-arrival.png) → [首排与路缘](../../captures/art-review/r72/stage-edge/dance-arrival.png) · [标准窗动作](../../captures/art-review/r72/stage-large/motion.avi) · [小窗最终复验](../../captures/art-review/r72/finale/motion.avi)。首版领舞离场时上方伴舞和血条一起跳位，改成固定视觉锚点，[退场后](../../captures/art-review/r72/finale/dance-clear.png)保留四名伴舞。实测阵型、半血关系、26 像素换拍、实际咬伤、缺员补召、暂停、金币数额和灯光清除。集体动作与召唤静态各 9.04；伴舞独立走姿的摆臂仍待优化。

## 第七十三轮：普通、铁桶和路障的三次咬击

- [普通原动作](../../captures/art-review/top50/current/ordinary/motion.avi) → [五行实录](../../captures/art-review/r73/five-lanes/motion.avi) · [小窗实录](../../captures/art-review/r73/five-small/motion.avi)。按原角色补绘[合牙、吞咽和惊退](../../assets/combat/walker_chew.png)以及[四种装备咬合](../../assets/combat/armor_chew.png)。普通 8.65 → 9.07，铁桶 8.65 → 9.03，路障 8.71 → 9.02。
- 第一版[坚果挡脸](../../captures/art-review/r73/contact/bite.png)，调整躯干与鞋底的相对落点，给前排留出空间。[伸手](../../captures/art-review/r73/five-small/reach.png) → [咬合](../../captures/art-review/r73/five-small/bite.png) → [收手吞咽](../../captures/art-review/r73/five-small/swallow.png)。完好、破损和脱帽三次扣血均与真实攻击量一致。
- [头盔反光](../../captures/art-review/r73/five-lanes/glint.png) · [碎片](../../captures/art-review/r73/five-lanes/chip.png) · [破损咬合](../../captures/art-review/r73/five-lanes/worn.png) · [脱帽](../../captures/art-review/r73/five-small/shed.png)。第三行铁桶和第四行路障[光头站姿](../../captures/art-review/r73/five-small/bare.png)与[再咬](../../captures/art-review/r73/five-lanes/bare-bite.png)各自补证。最后一击只抛首行整帽和末行残桶，[从脸后方飞出](../../captures/art-review/r73/five-small/brace.png)，[落地](../../captures/art-review/r73/five-lanes/ground.png)后清除。核对五份击败奖励、暂停、首行、冻结、图鉴和帮工反向掉盔。

## 第七十四轮：作家格心补种回归

第 10 关首次整行划除后，离格心 1 像素处补种坚果墙。修复前误进普通啃食分支，每 2 秒扣 145 血，约 28 秒停在原地。修复后作家只作两种划除；已有的阻挡与啃食状态在恢复行走时清掉。按原速度穿过植物，保留首次整行、格心随机单株、写字无敌及种植锁定。实测补种、带旧阻挡状态的续档、薄荷保留坚果和下一列继续写字。

[补种](../../captures/art-review/r74/replant/placed.png) → [单株标记](../../captures/art-review/r74/replant/writing.png) → [划除](../../captures/art-review/r74/replant/cut.png) → [继续前移](../../captures/art-review/r74/replant/passed.png) · [完整实录](../../captures/art-review/r74/replant/motion.avi)。

## 第七十五轮：矿工出土和退场

加宽钻行土脊，洞口向草坪内收。首行从蹲姿到站姿统一按站高缩放，露出头灯和眼睛后再起身，后鞋踏到土包前。受击后仰，退场撑镐跪下、坐倒熄灯。实机检查两种窗口、首行卡槽间距、出土续档、挥镐、暂停、奖励回收和再次钻地。

[首行钻行](../../captures/art-review/r75/first/miner-tunnel.png) → [露灯](../../captures/art-review/r75/first/miner-lamp.png) → [站稳](../../captures/art-review/r75/first/miner-surface.png) · [首行录像](../../captures/art-review/r75/first/motion.avi) · [中路退场](../../captures/art-review/r75/lamp/motion.avi) · [再次钻地](../../captures/art-review/r75/return/motion.avi)。

## 第七十六轮：坚果墙挨咬与碎壳

按实际受击时刻压低壳体再回弹。最后一口用重损外壳和落屑表现塌落，保留原有退场时长。[连续两口](../../captures/art-review/r76/shell/motion.avi) · [小窗](../../captures/art-review/r76/small/motion.avi) · [护盾、磨损和续档](../../captures/art-review/r76/wear/motion.avi)。

## 第七十七轮：土豆地雷出土

临近就绪时红钮先短闪再升起。就绪即触发的地雷在泥土扬起前露出武装造型；空路地雷弹起后落稳。实测十字范围内四个目标、两侧对角目标和原伤害、续档就绪时间。[密集十字](../../captures/art-review/r77/cross/motion.avi) · [小窗出土对照](../../captures/art-review/r77/compact/motion.avi)。

## 第七十八轮：火爆辣椒点燃与冷静形态

实际结算时在原格延续辣椒动作，落地压身、回弹，再沉入两侧展开的焰峰或冰晶。焦痕减淡，余烬保留。实测[三路点燃](../../captures/art-review/r78/ignite/motion.avi)的伤害、余热续档与到期清除，以及[左上角冰霜](../../captures/art-review/r78/corner/motion.avi)的两路边界和原冻结时长。独立脚本加载时改从运行场景取得画片，[地雷十字范围](../../captures/art-review/r78/mine/motion.avi)随之复测。

## 第七十九轮：白、蓝、紫常规卡框

沿用原纸纹、蓝漆与紫晶，把内侧角花收近斜面，降低四角明度与紫卡扫光。保留已验收的窄边版本、蓝紫铲子骑士和蓝色慢嚼卡。实测普通窗和小窗的上架、卡片图文与详情焦点。[标准窗](../../captures/art-review/r79/market/badges-0-purple.png) · 小窗[白](../../captures/art-review/r79/small/badges-0-white.png)、[蓝](../../captures/art-review/r79/small/badges-0-blue.png)、[紫](../../captures/art-review/r79/small/badges-0-purple.png)。

## 第八十轮：翼人收翼、读报僵尸退场

翼人振翅过渡帧的画幅比常规帧大，直接沿用缩放倍数会让落地人物突然缩小。改按实际身高衔接伸靴、撑地与坐倒，围巾随之落下。读报僵尸贴近坚果时抬高报纸，攻击时压低。整报直接退场和已撕报的暴怒状态分别检查，只有仍拿报纸的角色再次产生纸屑。碎片检查从实际释放后 100 毫秒取样，保留前移距离和上下位置要求。

[中路与首行](../../captures/art-review/r80/reader/motion.avi) · [小窗振翅换帧](../../captures/art-review/r80/reader-small/motion.avi) · [收翼撑地](../../captures/art-review/r80/reader/landing-210.png) · [眼镜滑落](../../captures/art-review/r80/reader/landing-310.png) · [双人撕报及暂停](../../captures/art-review/r80/tear/motion.avi) · [真实空投](../../captures/art-review/r80/flight/motion.avi) · [混合退场与奖励](../../captures/art-review/r80/mixed/motion.avi)。翼人 8.76 → 9.04，读报僵尸 8.76 → 9.05。

## 第八十一轮：Boss 过门的承重动作

作家双手合书贴胸再夹到肋下，翼人伸靴后屈膝收翼，舞王指门后收拳压步。三个角色的暗化延后，门槛遮挡、战斗冻结、六项失守数据和重开入口实测通过。巨人沿用原过场。

- 作家：[标准窗](../../captures/art-review/r81/writer-large/motion.avi) · [小窗](../../captures/art-review/r81/writer-small/motion.avi)
- 翼人：[标准窗](../../captures/art-review/r81/winged-large/motion.avi) · [小窗](../../captures/art-review/r81/winged-small/motion.avi)
- 舞王：[标准窗](../../captures/art-review/r81/dancer-large/motion.avi) · [小窗](../../captures/art-review/r81/dancer-small/motion.avi) · [巨人对照](../../captures/art-review/r81/gargantuar/motion.avi)

## 第八十二轮：巨人负重行走

按行走距离轮换提靴、脚跟触地、身体压上前脚三个姿势，影子随承重脚偏移。首版上排锤头进入卡槽，按实际净空收小。实测[首行小窗](../../captures/art-review/r82/rack/motion.avi)、[中路与薄荷保护](../../captures/art-review/r82/weight/motion.avi)，含持锤暂停、自然接敌、蓄力续档、落点与收锤。

## 第八十三轮：金色徽章奖励

复用普通奖励的短说明牌，标明预览或已选徽章。浏览其他候选后移开，说明恢复到已选效果。实测[更换和领取](../../captures/art-review/r83/full/motion.avi)、[小窗](../../captures/art-review/r83/compact/gold-2.png)和[普通七卡刷新](../../captures/art-review/r83/ordinary/motion.avi)。

## r84–86 · 前 50 项复评收尾

暴走读报增加探手到收拳的过渡，保留踏槛时的门灯。[小窗](../../captures/art-review/r84/small/motion.avi)与[大窗](../../captures/art-review/r84/large/motion.avi)均从实际受伤开始，合并另外八条特殊路线复评 9.02。补给铺收暗棚边、留出中央天光，核对[小窗长说明](../../captures/art-review/r85/day-small/shop.png)和[大窗交易](../../captures/art-review/r85/day-large/motion.avi)，9.05。普通帮工重绘持镐步态，加入一次屈膝换脚，检查[接敌到退场](../../captures/art-review/r86/step/motion.avi)及[首行](../../captures/art-review/r86/step-top/worker-contact.png)，9.02。

## r87–89 · 补齐八项证据

独立审阅巨人举锤与落锤、路障和铁桶帮工脱帽、小鬼和自爆僵尸步态。巨人投出的小鬼[原先直接出现在落点](../../captures/art-review/r87/throw/motion.avi)，增加[中排弧线](../../captures/art-review/r88/arc/motion.avi)与[首行低抛](../../captures/art-review/r88/top/motion.avi)，碰撞位置照旧，受击或接敌时立即回到判定位置。7.87 → 8.94，仍需专用空中姿势。飘叶从[原先的浅色小点](../../captures/art-review/r87/leaf/motion.avi)改为受光、转暗和淡出，复看[种子台](../../captures/art-review/r89/seeds/motion.avi)及[补给铺](../../captures/art-review/r89/shop/motion.avi)，8.30 → 8.91。

## r90–93 · 卡牌货架

最后 69 张未评分卡按 9 对商品摆在上下两层，横向依次为白、蓝、紫、金。另含 3 张已评对照。小窗逐张检查名称、品阶、悬浮的实际效果、锁定和解锁。25 张低分卡改用分栏底板或收暗金饰，给名称和价签之间留出距离。[背水一战与购物目录改前](../../captures/art-review/r90/editions/last_stand.png) → [改后](../../captures/art-review/r93/editions/last_stand.png)；[白阶价签调整前](../../captures/art-review/r91/editions/penny_pincher.png) → [调整后](../../captures/art-review/r93/editions/penny_pincher.png)。

尖刺坚果的小徽章单独用项目已有的长刺立绘，战场保留原沟纹壳。[四档并排](../../captures/art-review/r93/editions/thorn_nut.png)与[购买后能力列表](../../captures/art-review/r92/thorn/shelf-small.png)。本轮覆盖的是补评组，全表 380 张卡仍有 171 张待整改。

## r94–97 · 档位、开发者菜单与焦点

导入先在[独立档位板](../../captures/art-review/r97/click/import-slot.png)选择目标。文件窗去除工具栏上误套的木按钮，改用中文目录、深色列表和木框。[改前](../../captures/art-review/r94/routes/import-picker.png) → [选中 JSON](../../captures/art-review/r97/click/import-selected.png)。只在隔离测试目录检查点选与取消；未执行导入。文件窗 6.65 → 8.82，目录行密度和图标待调。

[战斗](../../captures/art-review/r97/full/dev-menu.png)和[商店](../../captures/art-review/r97/click/dev-shop.png)按功能分行，实测跳关、商品和僵尸面板。战报[键盘焦点](../../captures/art-review/r97/full/button-focus.png)加金边暗影。复查[退出确认](../../captures/art-review/r97/full/quit-confirm.png)、[商店暂停](../../captures/art-review/r97/full/pause-shop.png)、[种子台次按钮](../../captures/art-review/r98/seed/seeds.png)和[三枚选中章](../../captures/art-review/r83/ordinary/reward.png)。

## r98–101 · 同屏攻击与离场

大嘴花、杨桃和玉米投手在同三排待机、发动攻击并被吃。[改前](../../captures/art-review/r98/plants/motion.avi) → [尖角起射与弹勺出粒](../../captures/art-review/r100/volley/motion.avi)。普通星弹在五个尖角分开，玉米和黄油从勺口出现，在弧顶前回归原轨迹；实测[首行三弹](../../captures/art-review/r100/triple/motion.avi)、[黄油](../../captures/art-review/r100/butter/motion.avi)与[星弹命中](../../captures/art-review/r100/plain/motion.avi)。玉米投手 8.11 → 8.99，弹勺仍跟随全身回弹。

[撑杆完整过程](../../captures/art-review/r98/pole/motion.avi)补录弃杆后受击与离场，第二株前长时间腾空扑咬，8.73。[帮工地底](../../captures/art-review/r101/ridge/motion.avi)改用矿工土脊随移动距离换帧。原画与特效图页另外补完 63 项静态首评，源图的动势、线面衔接按单图判断，实战时序仍在动画和动态特效项中单评。旧失守字图 failure_brains 在当前脚本、场景和配置中未找到引用，保留原分和对照图。

## r102–106 · 接地、选中与抛出

- 撑杆弃杆后双脚落地，咬合跟随实际扣血。[第二株前连续两口](../../captures/art-review/r102/middle/motion.avi) · [首行接地](../../captures/art-review/r102/edge/vaulter-bite.png)。文件窗在[大窗](../../captures/art-review/r103/wide/import-picker.png)与[小窗选中](../../captures/art-review/r103/list/import-selected.png)核对了路径、图标和选中行，取消后保留原档。
- [角色源图](../../captures/art-review/r104/pairs/winged-01.png) · [场地与特效](../../captures/art-review/r104/pairs/lawn_mower-01.png) · [道具](../../captures/art-review/r104/pairs/item_coin_magnet-01.png)。飞翼和自爆在实战及预览使用振翅、跨步图集；割草机与辣椒已有新图，窝瓜右格仅为地面边缘。旧图仍单列。[旧失守字图](../../captures/art-review/r104/pairs/wordmark.png)按横幅宽度复核，保留缩略图初评。
- [空投触地](../../captures/art-review/r105/puff/motion.avi)在两侧尘团下补土粒，[首行](../../captures/art-review/r105/puff/top-dust.png)检查靴底与草皮的接触。
- 小鬼[跑动接敌](../../captures/art-review/r106/normal/motion.avi)和[首行小窗](../../captures/art-review/r106/small/motion.avi)加入摆臂和反向跨步。[中排抛出](../../captures/art-review/r106/arc/motion.avi)与[首行抛出](../../captures/art-review/r106/top/motion.avi)先举手收腿再伸脚，保留原弧线、图鉴与判定。

## r107–108 · 玉米弹形与自爆步态

玉米粒用尖胚芽和弧形暗面区分两端，[首行三粒](../../captures/art-review/r107/grain/triple-corn-edge.png)分开穿过弧顶。黄油加宽金黄前侧，[大窗同排](../../captures/art-review/r107/butter/motion.avi)和[首行小窗](../../captures/art-review/r107/small/motion.avi)检查转动、命中与状态结束。自爆僵尸换步时绕踩地靴摆肩，点燃后稳住，[大窗](../../captures/art-review/r108/run/motion.avi) · [小窗](../../captures/art-review/r108/small/motion.avi)，爆炸判定和南瓜护盾数值保持。

## r109–111 · 货架层次、图鉴反馈与铲子

- 优先整理分数最低的易混卡面：白卡缩浅边、紫卡用深凹槽、金卡压低箔光。保留图章、名称和价格。[白卡对照](../../captures/art-review/r109/before/white-petals.png) → [白卡小窗](../../captures/art-review/r109/after-small/white-petals.png)，另查[星流与火焰](../../captures/art-review/r109/after-small/star-and-fire.png)及[金币与玉米](../../captures/art-review/r109/after-wide/shop-weights.png)。下架（主动道具栏）的阳光电池按四档并排复查。两种窗口均核对悬浮说明和锁定、解锁。
- 开发者条目把选中章加大、悬停边框提暖。[小窗悬停](../../captures/art-review/r110/small/developer-hover.png) · [大窗悬停](../../captures/art-review/r110/wide/developer-hover.png)。[无结果](../../captures/art-review/r110/small/developer-empty.png)时在清除按钮旁给出简短搜索提示；实际清除后焦点回到搜索框。
- 铲柄与铲头之间加深铜箍，扩宽银刃，选中时在战术栏仍能看清红柄。[小窗挖起](../../captures/art-review/r111/tool-small/dug-lift.png) · [大窗连续操作](../../captures/art-review/r111/tool-wide/motion.avi)。两档实测返还 40 阳光，挖坑动画中可重种；原铲击伤害及冷却通过。

## r112–114 · 飘叶避让、心种与读报步态

- [补给铺连续录屏](../../captures/art-review/r112/shop/motion.avi)里，飘叶从檐口两侧穿过，锁定、换货和金币不足的提示保持清楚。[种子台](../../captures/art-review/r112/seeds/motion.avi)在玻璃缝隙保留飘动，并复查点选、编队重排与满十株进入。
- 再生组织保留红心绿苗，加清双叶的叶脉和嫩茎。[改前](../../captures/art-review/r113/before/season.png) → [改后小窗](../../captures/art-review/r113/after-small/season.png)，并复查[金阶及紧急修补](../../captures/art-review/r113/after-small/healing.png)。阳光膨胀、蓄力射击、高危地雷、一毛不拔和急速坚果的低分品阶收窄物框或压低金箔，保留原价和说明；[压力组](../../captures/art-review/r113/after-wide/pressure.png) · [工具组](../../captures/art-review/r113/after-small/tools.png)。
- 报纸僵尸步态增加承重脚短暂停留。[大窗](../../captures/art-review/r114/wide/motion.avi) · [小窗](../../captures/art-review/r114/small/motion.avi)，核对读报、原地惊讶、丢报、怒跑和原属性。

## r115–117 · 急速卡、伴舞换步与三线双发

- 22 个原来容易混在框里的版本复查，白卡与紫、蓝卡扩大画芯，金卡把金箔亮度退到图标后方。[改前急速白卡](../../captures/art-review/r115/before/speed-white.png) → [改后](../../captures/art-review/r115/after-small/speed-white.png)；[金阶](../../captures/art-review/r115/after-small/speed-gold.png) · [植物](../../captures/art-review/r115/after-wide/garden.png) · [商贸](../../captures/art-review/r115/after-wide/market.png) · [三清与冷椒](../../captures/art-review/r115/after-small/trinity.png) · [星流和辣椒](../../captures/art-review/r115/after-small/stars.png)。两种窗口核对悬浮说明、品阶、名称与锁定。
- 伴舞的长步补上换肩摆臂，旋转沿承重鞋，和领舞的走法分开。[大窗编队](../../captures/art-review/r116/wide/motion.avi) · [小窗编队](../../captures/art-review/r116/small/motion.avi)。实测同刻召出、原相对位置、原咬伤、半血补召。
- 三线双发加裂荚维持前侧三双口和后侧一个单口，重新画亮孔沿和暗中缝。[小窗待机](../../captures/art-review/r117/small/split-idle.png) · [六前一后](../../captures/art-review/r117/small/split-recover.png) · [大窗连贯实录](../../captures/art-review/r117/wide/motion.avi)。实测种植栏、选位预览、战场三处共用纹理，保护边随植株弯曲，实弹照常命中。

## r118–120 · 空徽章战报、全草坪热浪和三线正向口径

- 失守时无徽章提示提高字号与明度，保留浅木「再开一轮」，将「返回标题」收成暗木。[800×480 焦点环](../../captures/art-review/r118/800x480/report-focus.png) · [1200×720](../../captures/art-review/r118/1200x720/report.png)。从实际进屋到战报核对六个零值、Tab、回标题及再开一轮。
- 全草坪樱桃爆破把规则亮线换成弧向的分段火屑，爆后外沿淡下。[近圈](../../captures/art-review/r119/small/nuke-ash-near.png) · [远圈](../../captures/art-review/r119/wide/nuke-ash-far.png) · [完整录屏](../../captures/art-review/r119/small/motion.avi)。两种尺寸保留中心与草坪外击中、判定范围、余烬消退。
- 三线单发、双发统一半侧视角，扩大下方两头的眼部明暗并拆开相邻双孔。保留共用原画路径及原发射方向。[小窗首行单管](../../captures/art-review/r120/front/pea-single-small.png) · [双管](../../captures/art-review/r120/front/pea-double-small.png) · [同帧三处炮口](../../captures/art-review/r120/front/pea-double-release.png)。

## r121–122 · 货架能力分层与战报徽章

十六个低分品阶保留原徽图，换用窄边画芯或暗金箔。[护根与坚果](../../captures/art-review/r121/after-small/roots.png) · [阳光与金币](../../captures/art-review/r121/after-small/sun.png) · [武装与冲击](../../captures/art-review/r121/after-wide/force.png) · [选择与谋略](../../captures/art-review/r121/after-small/planning.png)。用真实货架逐张对照品阶、价格区、完整悬浮说明以及锁定、解锁。

Boss猎人加粗铜色刻线，超音波豌豆用三束浅色尾线衬绿豆。[货架四档与普通档购买](../../captures/art-review/r122/market/motion.avi) · [800×480 战报猎人说明](../../captures/art-review/r122/visual-800x480/report-boss_hunter.png) · [超音波说明](../../captures/art-review/r122/visual-800x480/report-supersonic_pea.png) · [1200×720 战报](../../captures/art-review/r122/visual-1200x720/report.png)。核对原战报数字，插槽和悬浮使用同一原画。

## r123–125 · 暂停库存、售罄和普通星弹

- 暂停库存随内容收拢：空栏为横条，一件或两件只占所需高度，长列表仍独立滚动。[空库存](../../captures/art-review/r123/pause/pause-empty.png) · [单行小窗](../../captures/art-review/r123/pause/pause-one-row.png) · [多能力](../../captures/art-review/r123/pause/pause-small.png) · [补给铺暂停](../../captures/art-review/r123/pause/pause-shop.png)。实测键盘、原退出确认和保存路径。
- 售罄票内收并压暗蓝档的亮边，金卡铜锁退离边角。[小窗落票](../../captures/art-review/r124/small/motion.avi) · [大窗锁定](../../captures/art-review/r124/wide/shop-lock-long.png)。实测扣费一次、锁定保持、售罄后的价格区和悬浮说明。
- 普通星弹加深金橙立面、缩小中心白亮。[小窗五向飞行](../../captures/art-review/r125/small/plain-flight.png) · [大窗出射至命中](../../captures/art-review/r125/wide/motion.avi)，星尖轮廓、原方向和伤害保持。

## r126–128 · 矿工脱盔、货架窄边和星光语义

- 帮工矿工原地冒土、右走并掉落最后一片装备时，先双脚落稳握住镐，再接回步态。[落脚小窗](../../captures/art-review/r126/small/worker-plant-step.png) · [大窗全过程](../../captures/art-review/r126/wide/motion.avi)。实测装备分段、受击、帽落方向及原镐。
- 复查十六档货架局部：白蓝边缘收窄、紫档加凹托、金档压箔光，名称及悬浮说明保留。[籽粒和豆荚](../../captures/art-review/r127/after-small/grain.png) · [急速系列](../../captures/art-review/r127/after-small/clock.png) · [商贸与沙漏](../../captures/art-review/r127/after-wide/ledger.png) · [火焰和阳光](../../captures/art-review/r127/after-small/warm.png)。
- 星光增幅去掉易与燃烧混淆的火尾，金色果片背后留白色细光带与星芒。[金阶小窗](../../captures/art-review/r128/market/ranged-gold.png) · [蓝阶大窗](../../captures/art-review/r128/wide/ranged-blue.png)，检查四档以及相邻寒星。

## r129–131 · 辣椒火屑、能力账板与战报徽章

- 单行火势和跨三行火势均换成随火舌方向推出的大小火屑，后景的坚果和接敌仍可辨。[单行小窗](../../captures/art-review/r129/single/motion.avi) · [三行拥挤实录](../../captures/art-review/r129/crowded/motion.avi)。原单行无余温、三行余温时长，以及带余温续档和到期清场通过。
- 能力账板用暗绿织面和细木边，保持原两栏。[空板](../../captures/art-review/r130/small/shop-build-empty.png) · [28 项](../../captures/art-review/r130/small/shop-build-many.png) · [末项说明](../../captures/art-review/r130/wide/shop-owned-tip.png)。允许出售但未选中时显示「选后出售」，选中后启用；[售出](../../captures/art-review/r130/wide/shop-sale-used.png)后金币和能力列表同步更新，一店一次。
- 自动拾取阳光加强双太阳与编篮的剪影，土豆连锁拉开两枚红钮和浅色冲痕。[同架对照](../../captures/art-review/r131/shelf/mixed-shelf.png) · [阳光窄槽](../../captures/art-review/r131/report/report-auto_collect_sun.png) · [土豆窄槽](../../captures/art-review/r131/report/report-potato_chain.png)。核对真实说明、普通价格区、蓝档购买与失守后的战报插槽。

## r132–134 · 果园卡面、作家收笔与冰椒

- 十六个品阶保留主体图，处理挤到边上的小装饰和暖色箔光。[玉米与地雷](../../captures/art-review/r132/small/corn.png) · [杨桃家族](../../captures/art-review/r132/small/star.png) · [辣椒与谋略](../../captures/art-review/r132/wide/pepper.png) · [阳光与坚果](../../captures/art-review/r132/wide/sun.png)。大小窗口逐张核对原名、原价格区域、悬浮说明和锁定。
- 作家的落笔墨池和收笔墨滴加薄亮边，[中排整行](../../captures/art-review/r133/row-1200x720/motion.avi) · [首行整行](../../captures/art-review/r133/row-800x480-small/motion.avi) · [右沿单株](../../captures/art-review/r133/edge-800x480/motion.avi)。额外复测第 10 关[补种坚果墙](../../captures/art-review/r133/replant-confirmed/motion.avi)：无啃食，按时划除，随后继续走。
- 冷椒尾部从亮白改成浅蓝细霜，眉眼更清楚。[小窗种植](../../captures/art-review/r134/edge/ice-portrait.png) · [大窗冰霜](../../captures/art-review/r134/wide/motion.avi)。卡牌、种植预览和场上共用，同样冻结首两行，未变更伤害。

## r137–140 · 重新验收啃食与死亡

撤回普通僵尸原 9.07 分及同类动作的达标结论。啃食须连续看清取食、屈肘、手到嘴、合颌和回位；只见前倾或命中闪光时，动作项不通过。装备须随头稳定，冻结和实际扣血时点须对得上。已完成的其他动作保留，新动作优先按体型共用骨架和动作，用分层立绘换装。

- [普通、路障、铁桶三轮咬合](../../captures/art-review/r139/bites/motion.avi) · [小窗](../../captures/art-review/r138/bites-small/motion.avi)；小鬼、橄榄球、弃杆和三类帮工见逐项表。现有送食关键姿势仍有跳帧，连续性留待复验。
- [六种末击](../../captures/art-review/r139/ash/motion.avi) · [小窗](../../captures/art-review/r139/ash-small/motion.avi) · [豌豆倒地](../../captures/art-review/r139/falls/motion.avi)。按最后一次有效伤害区分；爆米花非致死、玉米粒补刀仍倒地。窝瓜击杀同帧清除角色和影子。焦化、掉灰和消散使用战斗时钟。

## r141–144 · 普通体型关节样板

r141 旧瘦高分件已停用；r142 更换为新版棕外套九格分件；r143 检查发现扣血时合牙停留偏短，r144 延长合牙后再咀嚼。[实战连续录像](../../captures/art-review/r144/compact/motion.avi) · [常规尺寸](../../captures/art-review/r144/normal_walker_film/ordinary-bite.png) · [来源与挂点](../动画与资源复用.md)。

普通、路障、铁桶用同一套步态、双臂和额头挂点。五行三轮实测指尖、抓取中间位置、合颌、扣血、装备破损、暂停和回收。另测冻结、开发者预览、六种末击。密集场景 45 株、45 只、最多 468 枚弹体，1639×984，帧耗时中位 13.05 ms、P95 16.57 ms（[日志](../../captures/art-review/r144/performance/log.txt)）。暂留低分，复看最后一口、不同植物高度及失衡接地。

### r145–r157｜取食高度、连续首击、末击与帮工

普通三型按实际植株画面取食。[五种高度和最后一口](../../captures/art-review/r148/mix/motion.avi) · [三轮啃食与装备](../../captures/art-review/r148/meal/motion.avi) · [长距离首击](../../captures/art-review/r155/contact/motion.avi)。r153 曾在接触前一帧掉手；r155 对齐碰撞边界，逐帧检查送口到真实扣血。普通受击从[当前关节姿势倒地](../../captures/art-review/r146/ground/motion.avi)，[多源末击](../../captures/art-review/r151/exit/motion.avi)检查星星、同排错时灰化和压没。复评第 2、6、12、13 项待全局复查。

[普通帮工](../../captures/art-review/r157/plain/motion.avi)和[带帽帮工](../../captures/art-review/r157/worker/motion.avi)接敌复用骨架，保留专画跑姿和坐倒。收镐首帧肩位、帽檐及换脚还有落差，三项仍低于门槛。植物被吃的正反向测试以实际弯曲的茎检查倾角。[密集场景](../../captures/art-review/r154/perf/log.txt)同 r144 规格，帧耗时中位 13.43 ms、P95 17.09 ms，未稳定在 16.67 ms 内。

### r158–r169｜特殊体型的手臂网格与末击

复用四块现有接触画片，拆分手、食物、前臂、下颌，脚底固定。[小鬼首击和回收](../../captures/art-review/r169/imp/motion.avi) · [破盔、取食和倒地](../../captures/art-review/r169/football/motion.avi) · [撑杆两次接触](../../captures/art-review/r169/vaulter/motion.avi) · [高低抓取、冻结、灰化及后仰](../../captures/art-review/r169/mix/motion.avi)。第 33 项小鬼及橄榄球待全局复查；起跳杆尖仍未通过。[自爆者烟团和同格波及](../../captures/art-review/r169/soot/motion.avi)不再混播普通倒地。

同机 45 株、45 个取食网格、最多 468 发、1639×984，按帧耗时中位/P95 计：[逐部件绘制](../../captures/art-review/r166/field/log.txt) 26.03/29.90 ms → [索引合批和有限缓存](../../captures/art-review/r169/field/log.txt) 12.45/16.10 ms；[错相](../../captures/art-review/r169/stagger/log.txt) 12.80/16.88 ms。错相尾帧仍略高于 60 Hz 帧预算。

## 本批复评进度

前 50 项累计 **47 项达标待全局复查**。总表 **801 项，679 项达标待全局复查、122 项低于门槛、0 项待评级、0 项待取证**。本批只在工程内运行，未发布。

### r181｜货架比价与卡面分组复评

[72 项对照表](../../captures/art-review/r181/cards.csv)保留改前证据、扣分和两种状态印章的覆盖量。58 项锁定曾挡图，其中 5 项选中也挡图；另有 14 项原本就没有这两种遮挡。r180 修的是状态章，不是这 72 张图的原有配色、细线和构图。r181 另修同层悬停遮价：380 个在售版本按测试顺序四列排布，有交叠的卡位 284→0，碰到的相邻价签格累计 567→0。首版把说明移到右边后仍压住满列表，已改为预留整行并在离开时恢复。[改前](../../captures/art-review/r181/before/shop-0-0.png) · [改后](../../captures/art-review/r181/small/shop-0-0.png) · [商店连续实录](../../captures/art-review/r181/shop.avi) · [回归](../../captures/art-review/r181/checks.txt)

在 800×480 和 1200×720 的商店、奖励实机场景各复看 24 个版本，比较旧图、悬停说明、锁定、领取前选中及取消。只更新白色铲子骑士，蓝/紫急速杨桃，蓝/紫卫星环绕，紫色向阳而生、杨桃罐头、我不满意和金色消食片。金色消食片原锁章未挡图，依据是旧金叶与现版细边的价签对照。9 行按原六维权重计算，仅列入待全局复查；其余 63 张卡不动。索引中 g-i 对应 small、wide 下的 shop-g-i 与 reward-g-i；未保留重复画面的样本可用测试同编号复现。独立徽章和三种帮工动画未调分。

### r179｜慢咬与特殊体型复验

本轮只更新 `motion:chomper-slow`。对照 [r35 旧实录](../../captures/art-review/r35/after/slow/slow.avi)、[r176 近身](../../captures/art-review/r176/near-after/motion.avi)、[r179 远距](../../captures/art-review/r179/jaw-far/motion.avi)和[小窗首行](../../captures/art-review/r179/jaw-top/motion.avi)。合口和回位之间不再直接切回待机，近身逐帧冠顶最大纵跳 14→7 px，首行与中排根点实测不漂；咬击位置与两处受击反馈可辨。近身锤柄和颚尖仍挨得近，双点尾光短暂交叠，保留演出扣分。按动作、连贯、空间、反馈、演出依次 9.0/9.0/9.0/9.2/8.9，加权 9.015，仅列入待全局复查。

撑杆修复首行抬膝挡脸，但由持杆跑到立杆换向仍急；三种帮工收镐时肩位、帽檐和脚步的变化仍能看出。没有用测试通过替这几项提分。[回归记录](../../captures/art-review/r179/checks.txt)及[复用说明](../动画与资源复用.md)。

## 交付记录

2026-12-07：第一轮已替换 E 盘现用 Godot 0.3.1 入口，并启动独立 EXE 核对标题。日常构建保留版本号、个人存档与历史归档。战役前两关、商店交易、暂停存档续回商店、30 关胜利转场以及两种终局分辨率已验证。整轮审查仍按总表门槛推进。

2026-12-07：第二轮现用 EXE 更新并在 E 盘启动核对，保留 0.3.1 和历史归档。验证了装备换帧、正常／破损／脱落、帮工出土走向、两种标题分辨率及前两关战役、商店与续档。

2026-12-07：第三轮继续只替换 E 盘现用 0.3.1 EXE。先启动独立候选包，再从原快捷方式指向的文件实际启动并取[安装实图](../../captures/art-review/r03/after/installed-title.png)。录像和状态检查由测试战役触发；安装启动用隔离的用户目录。

2026-12-07：第四轮继续只替换现用 0.3.1 EXE，未打包归档。E 盘原入口所指的可执行文件已独立启动，见[安装实图](../../captures/art-review/r04/after/installed-title.png)；图册两种窗口尺寸和两种报纸僵尸入屋路线由隔离测试战役验证。

2026-12-07：第五轮只更新 E 盘现用 0.3.1 EXE，[独立启动实图](../../captures/art-review/r05/after/installed-title.png)。可玩检查覆盖舞王出场、咬击、补位、两种入屋以及小窗筛选；另完成 30 关计时与转场检查。战役存档和历史版本保留。

2026-12-07：第六轮只更新 E 盘现用 0.3.1 EXE，[独立启动实图](../../captures/art-review/r06/after/installed-title.png)。战斗及三档存读档定向检查通过，并完成翼人两段实机录像与首行空降画面检查；个人存档和历代版本保留。

2026-12-07：第七轮只更新 E 盘现用 0.3.1 EXE，从原快捷方式指向的独立程序启动，用隔离用户目录留取了[安装实图](../../captures/art-review/r07/after/installed-title.png)。撑杆战斗与跨槛录像、800×480 战报的零／少／多徽章、战斗及 30 关计时转场检查通过；个人存档、Pygame 和历史归档保留。

2026-12-07：第八轮只更新 E 盘现用 0.3.1 EXE，并实际启动原快捷方式指向的程序，留取[安装实图](../../captures/art-review/r08/after/installed-title.png)。橄榄球半血与读档、三条入屋路线、原自爆规则和 30 关计时转场检查通过。个人存档、Pygame 和历史归档保留。

2026-12-07：第九轮只更新 E 盘现用 Godot 0.3.1 EXE，[独立启动实图](../../captures/art-review/r09/after/installed-title.png)。矿工出土、存读档时机、挥镐和换行重返，以及作家单株、整排、入屋与战报的定向实机检查通过。个人存档、Pygame 和历史归档保留。

2026-12-07：第十轮只更新 E 盘现用 Godot 0.3.1 EXE，[独立启动实图](../../captures/art-review/r10/after/installed-title.png)。实测三种发射和真实命中、种植栏配色、作家大小窗口的标记和划除，并通过战斗和存档回归。个人存档、Pygame 和历史归档保留。

2026-12-07：第十一轮只更新 E 盘现用 Godot 0.3.1 EXE，[独立启动实图](../../captures/art-review/r11/after/installed-title.png)。玉米三种真实抛射、空中读档、爆米花相邻行和翼人免疫、黄油解冻与状态分层通过实机检查；战斗与存档回归通过。个人存档、Pygame 和历史归档保留。

2026-12-07：第十二轮只更新 E 盘现用 Godot 0.3.1 EXE，并从原快捷方式指向的程序留取[独立启动实图](../../captures/art-review/r12/after/installed-title.png)。窝瓜、樱桃余震、全场爆炸和紫阶地雷的四段实机验收，以及战斗和三档存档定向检查通过。个人存档、Pygame 和历史归档保留。

2026-12-07：第十三轮只更新 E 盘现用 Godot 0.3.1 EXE，[从原入口启动实图](../../captures/art-review/r13/after/installed-title.png)。实机验证种植与道具点击、三行火焰、首行寒霜、余温续档与到期、角落西瓜和翼人免疫；战斗与三档存档定向检查通过。个人存档、Pygame 和历史归档保留。

2026-12-07：第十四轮只更新 E 盘现用 Godot 0.3.1 EXE，[从原入口启动实图](../../captures/art-review/r14/after/installed-title.png)。吞食、范围咬击、防御受损与破盾实机检查通过；战斗与三档存档定向检查通过。个人存档、Pygame 和历史归档保留。

2026-12-08：第十五轮只更新 E 盘现用 Godot 0.3.1 EXE，[从原入口启动实图](../../captures/art-review/r15/after/installed-title.png)。种植、铲除退款、重种、铲子骑士、薄荷保护和战斗退场实机验收通过；战斗与三档存档定向检查通过。个人存档、Pygame 和历史归档保留。

2026-12-08：第十六轮只更新 E 盘现用 Godot 0.3.1 EXE，[原入口启动实图](../../captures/art-review/r16/after/installed-title.png)。完成小窗操作与纸签滚动验收，常规窗口鼠标点击复测和战役商店暂停续档检查通过。个人存档、Pygame 和历史归档保留。

2026-12-08：第十七轮只更新 E 盘现用 Godot 0.3.1 EXE，[原入口启动实图](../../captures/art-review/r17/after/installed-title.png)。两个窗口尺寸、长说明、28 项能力名单滚动、无贸易奇才／出售后隐藏及战役商店续档已检查。个人存档、Pygame 和历史归档保留。

2026-12-09：第十八轮只更新 E 盘现用 Godot 0.3.1 EXE，[原入口启动实图](../../captures/art-review/r18/after/installed-title.png)。三线种植栏、预览和战场一致性、射击和裂荚续档已检查。个人存档、Pygame 和历史归档保留。

2026-12-09：第十九轮只更新 E 盘现用 Godot 0.3.1 EXE，原快捷方式仍可用，[安装后启动实图](../../captures/art-review/r19/after/installed-title.png)。保留个人存档、Pygame 和历史归档。

## 怎么继续

1. 用下方命令保存新一轮运行画面；取证目录名称每轮不同，旧图可直接比较。取证脚本覆盖导航、两种窗口大小、一批战斗和开发者状态、终局录像及目录图页。
2. 以实际画面和上表参考逐项对比。把双版本维度分、具体扣分、前后证据、下一步写入 `reviewed.csv`，然后生成总表。代码检查和截图存在都不会自动给审美分。
3. 继续按低分处理其余卡面、现用特效和动画。商店目录、电池、冰冻蘑菇及复制手套的旧源图仍单列，待补齐从游戏实际入口到现用纹理的对应证据。
4. `--check` 仍失败时，先按最低分和可见性安排下一轮。不提高宽容度；遇到重制仍失败的素材，换画法或资产方案并保留记录。总表全部达标后再做全游戏视觉复查。

```powershell
pwsh -File "D:\Files\data\python\PVZ-Godot\tools\art_review.ps1" -RunName r61
python "D:\Files\data\python\PVZ-Godot\tools\art_inventory.py"
python "D:\Files\data\python\PVZ-Godot\tools\art_inventory.py" --check
```
