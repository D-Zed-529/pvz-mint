# 前 50 项美术审查｜实机取证与首评

范围：此前按玩家影响排定的 50 项，顺序保持不变。只取证和评分，游戏工程、安装、个人存档和历史包保持原样。

**首评结果：4 项达到门槛，46 项低于门槛。** 最低为「提示气泡」70.5/100，最高为「奖励背景」91.4/100。之后的[复评和现行进度](README.md#本批复评进度)另页记录；下表保留最初的取证和分数。

核对了当前 Godot 运行截图和连续帧；用独立测试场景触发装备脱落、Boss 攻击、跨门槛、道具使用等关键时点。部分战斗的布阵和伤害由测试设置，实际显示、动画、结算和输入仍走游戏现有代码。截图是原始运行画面，图页只做裁切、缩放与排版。

以 [项目的 2009 原版 PVZ 参考与权重](README.md#原版参考) 为尺度。分数为 100 分制；门槛是总分至少 90、各维至少 85，且无明显视觉缺陷。**†** 标识明显缺陷。此页按影响排名，分数反映当前完成度。

- 界面／组件维度：构图／可读／材质／风格／交互／完成度。
- 场景维度：构图／绘画／色光／融合／氛围。
- 动画／特效维度：动作／连贯／空间／反馈／演出。

## 最值得先讨论的四处

- **提示气泡**：种子台和战斗栏的默认提示压住其他卡的信息，补给铺自有的纸质详情可作为统一方向。
- **覆盖确认**：存档文字透在两行说明后，前后两层使用过于相似的长木条，正文应有独立底板。
- **场景切换**：进战斗的开始帧出现黑底加一排浮动 HUD；进奖励同样先切黑再显现。
- **巨人砸击**：现有大锤尺寸有效；缺口在从举锤到落地的过程，应该补的是下劈、触地和收锤的动作。

[实机图页与关键帧目录](../../captures/art-review/top50/review-plates/) · [完整取证目录](../../captures/art-review/top50/current/)

## 1–10｜上手与每局体验

| 排名 | 分项 | 分数 | 各维 /100 | 具体扣分 | 证据 |
| ---: | --- | ---: | --- | --- | --- |
| 1 | 普通关战斗栏 | 86.7 | 90 / 84 / 87 / 88 / 86 / 84 | 种植栏、资源与倒计时横向分区清楚。800 宽时带冷却的卡面数字、植物图和价格挤在同一小块；金币还缩在大阳光数字下面。 | [实机图](../../captures/art-review/top50/current/battle/view.png) · [补充图](../../captures/art-review/top50/current/small-battle/view.png) |
| 2 | 普通僵尸：走路、攻击、受击和离场 | 86.5 | 88 / 87 / 88 / 83 / 85 | 落脚时的鞋底与影子能对应，伸手咬坚果可辨。咬到后较长时间维持同一前倾姿势，受击整身泛白，倒下比迈步简略。 | [录像](../../captures/art-review/top50/current/ordinary/motion.avi) · [补充录像](../../captures/art-review/top50/current/direct-combat/motion.avi) |
| 3 | 豌豆射手：待机、射击和离场 | 85.6 | 84 / 85 / 90 / 84 / 85 | 喷管方向与豆弹路径一致；播片里头部前后回弹幅度很小，离开喷口的弹丸比发射准备动作更好读，退场也很短。 | [录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [局部图页](../../captures/art-review/top50/review-plates/detail-plant.png) |
| 4 | 阳光拾取与飞入计数栏 | 86.1 | 87 / 88 / 84 / 85 / 85 | 阳光从向日葵附近向右上飞。接近计数栏时与常驻太阳图标叠在一起，亮斑先合并，随后才靠小字和数字变化确认到账。 | [录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-combat/sun-flight.png) · [补充图](../../captures/art-review/top50/current/direct-combat/sun-credit.png) |
| 5 | 植物卡飞入、拖动编队 | 86.8 | 90 / 86 / 84 / 86 / 87 | 飞入小图和目标槽能对上；满编拖换时，十个相似槽的边界比目标位提示显眼，放手后才最容易确认新顺序。 | [录像](../../captures/art-review/top50/current/seed-input/motion.avi) · [补充图](../../captures/art-review/top50/current/seed-input/seeds-full.png) |
| 6 | 敌人受击与死亡反馈 | 81.2 | 80 / 81 / 84 / 82 / 79 | 普通僵尸有后仰，多个 Boss 则沿用当时的站姿或飞行姿势泛白、淡出；最后一击与普通受击的区别，更多靠飞出的金币读出来。 | [录像](../../captures/art-review/top50/current/final-boss-exits/motion.avi) · [补充录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [补充录像](../../captures/art-review/top50/current/final-small-foes/motion.avi) |
| 7 | 补给铺背景 | 89.0 | 88 / 92 / 87 / 88 / 90 | 屋檐、帆布、柜台画得完整；明黄斜纹帆布正好穿过货架标题和翻页附近，800 宽下会与浅色字、金边同时抢注意力。 | [实机图](../../captures/art-review/top50/current/shop/view.png) · [补充图](../../captures/art-review/top50/current/small-shop/view.png) |
| 8 | 提示气泡 | 70.5† | 72 / 71 / 68 / 67 / 74 / 71 | 种子台、战斗栏的通用提示是窄半透明黑条，直接盖住相邻卡名或价格，和补给铺的纸质悬浮卡材质割裂。 | [实机图](../../captures/art-review/top50/current/final-tooltip/battle-native-tooltip.png) · [补充图](../../captures/art-review/top50/current/final-tooltip/seed-native-tooltip.png) · [补充图](../../captures/art-review/top50/current/shop-input/shop-bag-tip.png) |
| 9 | Boss 战斗栏 | 84.9 | 86 / 82 / 87 / 87 / 83 / 84 | Boss 名能认出，波次旗与进度线却挤在右牌下沿，属于次级小字和细线。巨人与翼人两张实图的界面轮廓又与普通关非常接近，开场缺少醒目的 Boss 状态。 | [实机图](../../captures/art-review/top50/current/giant/view.png) · [补充图](../../captures/art-review/top50/current/small-giant/view.png) · [补充图](../../captures/art-review/top50/current/kit/view.png) |
| 10 | 向日葵：待机、产阳光和离场 | 85.5 | 84 / 86 / 88 / 84 / 85 | 花脸清楚、根叶贴地；一产阳光，发亮的大圆图会盖过花脸，角色自身的产出动作不够明显，离场主要靠轮廓消失。 | [录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-combat/sun-release.png) · [补充图](../../captures/art-review/top50/current/direct-combat/plants-exit.png) |

## 11–20｜高频战斗与操作反馈

| 排名 | 分项 | 分数 | 各维 /100 | 具体扣分 | 证据 |
| ---: | --- | ---: | --- | --- | --- |
| 11 | 温室背景 | 90.8 ✓ | 91 / 92 / 91 / 89 / 90 | 窗框、台面与上沿藤叶形成完整的室内空间。顶部偏亮的黄叶仍和标题牌边缘有些争；交互区主体保持清楚。 | [实机图](../../captures/art-review/top50/current/seeds/view.png) · [补充图](../../captures/art-review/top50/current/small-seeds/view.png) |
| 12 | 路障僵尸：移动、攻击、受击和离场 | 87.2 | 88 / 87 / 88 / 85 / 87 | 帽身随头一起摆动，完好、破损、脱帽可分；咬住坚果后俯身停留较久，装备抛落与身体换姿靠得太近。 | [录像](../../captures/art-review/top50/current/direct-armor/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-armor/attack.png) · [补充图](../../captures/art-review/top50/current/direct-armor/gear-flying.png) |
| 13 | 铁桶僵尸：移动、攻击、受击和离场 | 86.5 | 88 / 86 / 87 / 85 / 86 | 桶沿包住额头，破洞仍认得出；受击时金属与脸一起发白，桶沿重量感没有在停步、咬击和倒地之间持续表现。 | [录像](../../captures/art-review/top50/current/direct-armor/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-armor/damaged.png) · [补充图](../../captures/art-review/top50/current/direct-armor/defeat.png) |
| 14 | 破损装备脱落 | 82.8 | 83 / 84 / 80 / 84 / 83 | 橙色路障块和灰色桶片有翻转，但咬坚果时很快掠过手臂和坚果边缘；靠近地面后仍与小腿重叠，落点难看清。 | [录像](../../captures/art-review/top50/current/direct-armor/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-armor/gear-flying.png) · [补充图](../../captures/art-review/top50/current/direct-armor/gear-floor.png) |
| 15 | 坚果墙：待机、挨咬和离场 | 86.8 | 86 / 86 / 89 / 87 / 86 | 原地站得稳，挨咬的闪亮和脚下血条清楚。敌人贴住时坚果体块几乎不动，连续啃咬和最后消失主要靠闪白或画面清空区分。 | [录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-combat/normal-bite.png) · [补充图](../../captures/art-review/top50/current/direct-combat/plants-exit.png) |
| 16 | 金币飞行与数字滚动 | 85.6 | 88 / 86 / 84 / 85 / 84 | 战斗金币从击倒点飞向界面；商店金币能连续滚动。战斗的小金币到达后，增加量贴着已有金币数字，连续击杀时两个数字容易挤在一起。 | [录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [补充录像](../../captures/art-review/top50/current/shop-input/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-combat/coin-flight.png) |
| 17 | 种子悬停与回弹 | 86.1 | 87 / 86 / 85 / 86 / 86 | 画片抬升和卡面回位都存在；密排的种子卡之间缝隙很窄，鼠标移过时位移和倾角的视觉变化弱于相邻卡与详情页的同时切换。 | [录像](../../captures/art-review/top50/current/seed-input/motion.avi) · [补充图](../../captures/art-review/top50/current/seed-input/seeds-corn.png) |
| 18 | 普通品质卡框 | 88.0 | 88 / 90 / 87 / 89 / 87 / 86 | 浅色纤维边在商店里能与蓝、紫区分，暗色内页托得住图案。四角叶纹与浅边同亮，靠近窗棚的亮黄底时会显得花而偏薄。 | [实机图](../../captures/art-review/top50/current/seed-input/badges-0-white.png) · [局部图页](../../captures/art-review/top50/review-plates/ui-4.png) |
| 19 | 战术背包：满容量 | 83.8 | 84 / 80 / 85 / 87 / 85 / 82 | 六格能同时显示，但在 800 宽下，道具、数字快捷键、数量挤在窄横条里；测试中选中道具后的跟手图标贴到右上计时牌。 | [实机图](../../captures/art-review/top50/current/small-kit/view.png) · [补充图](../../captures/art-review/top50/current/kit/view.png) |
| 20 | 场景切换 | 72.5† | 72 / 74 / 70 / 74 / 73 | 从选档进战斗时，前一页直接消失，计时和种植栏先浮在近黑底上，草坪稍后才跟着亮起；战斗进奖励同样先暗再显，缺少前后层次的衔接。 | [录像](../../captures/art-review/top50/current/direct-transition/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-transition/entry-early.png) · [补充图](../../captures/art-review/top50/current/direct-transition/reward-fade-a.png) |

## 21–30｜开局、续档与战役高光

| 排名 | 分项 | 分数 | 各维 /100 | 具体扣分 | 证据 |
| ---: | --- | ---: | --- | --- | --- |
| 21 | 新战役档位选择 | 80.9 | 79 / 85 / 80 / 80 / 82 / 78 | 有存档和空档能读懂，但都用同样长的木条、同样大小的字；画面下部只剩大段草坪，档位信息没有自己的视觉层级。 | [实机图](../../captures/art-review/top50/current/final-interface/new-mixed.png) · [补充图](../../captures/art-review/top50/current/routes/new-slots.png) |
| 22 | 继续战役档位选择及禁用态 | 80.0 | 79 / 82 / 80 / 80 / 80 / 78 | 有效档可辨，禁用条是把整块木头与文字一同变暗。两个空档的状态字在暗棕底上灰，行长远大于内容。 | [实机图](../../captures/art-review/top50/current/final-interface/continue-mixed.png) · [补充图](../../captures/art-review/top50/current/routes/continue-slots.png) |
| 23 | 覆盖存档确认 | 74.5† | 73 / 71 / 77 / 78 / 77 / 70 | 前景说明的第二行与背后档位字落在同一位置，暗化后仍重叠；确认、取消两条等长木板混进背后的同形档位，风险提示缺少独立底板。 | [实机图](../../captures/art-review/top50/current/final-interface/overwrite-real.png) · [补充图](../../captures/art-review/top50/current/routes/slot-overwrite.png) |
| 24 | 空种子槽 | 90.4 ✓ | 91 / 91 / 92 / 90 / 88 / 89 | 十个深凹槽有厚边和芽形压印，比占位字符自然。最小窗里压印仍偏暗，池里空格多时基本靠凹槽轮廓辨认。 | [实机图](../../captures/art-review/top50/current/seed-input/seeds-empty.png) · [补充图](../../captures/art-review/top50/current/small-seeds/view-empty.png) |
| 25 | 禁用木按钮 | 82.3 | 88 / 78 / 81 / 84 / 82 / 80 | 未选满时『进入草坪』保留位置却只靠棕绿色压暗，字与底同时失去对比；可用和不可用的材质水准差距较明显。 | [实机图](../../captures/art-review/top50/current/seed-input/seeds-empty.png) · [补充图](../../captures/art-review/top50/current/seed-input/seeds-full.png) |
| 26 | Boss 关后的金色奖励 | 88.5 | 90 / 88 / 90 / 89 / 87 / 85 | 三张金卡、选中标、领取／跳过都分得开。未悬停、已选中时底部还显示同一句提示；宽说明牌占了很大面积，选中对象没有对应的即时摘要。 | [实机图](../../captures/art-review/top50/current/final-interface/reward-picked.png) · [补充图](../../captures/art-review/top50/current/final-interface/reward-settled.png) |
| 27 | 奖励背景 | 91.4 ✓ | 92 / 93 / 91 / 90 / 90 | 拱形窗、枝叶、工具和台面连成同一视角；中区压暗后给卡面留了干净空间。底部大说明牌仍遮住了一段好看的台面光影。 | [实机图](../../captures/art-review/top50/current/final-interface/reward-settled.png) · [补充图](../../captures/art-review/top50/current/reward/view.png) |
| 28 | 巨人搬锤、举锤蓄力与砸击 | 81.1 | 84 / 76 / 84 / 79 / 83 | 大锤份量与举锤姿势都清楚，但结算帧前仍是持锤高举，下一段已回到搬锤姿势、坚果消失；下劈、接触、回弹这三下很难逐步读出来。 | [录像](../../captures/art-review/top50/current/final-giant/motion.avi) · [补充图](../../captures/art-review/top50/current/final-giant/hammer-ready.png) · [补充图](../../captures/art-review/top50/current/final-giant/hammer-contact.png) |
| 29 | 作家落墨与碎片 | 89.7 | 91 / 90 / 87 / 90 / 90 | 单株和整行能从笔迹大小分辨，整行的墨线和碎叶前后相接。大手进入首部分时遮住部分植物，单株瞄准框与墨线在深色背景上仍可更分层。 | [录像](../../captures/art-review/top50/current/writer-row/motion.avi) · [补充录像](../../captures/art-review/top50/current/writer-single/motion.avi) · [补充图](../../captures/art-review/top50/current/writer-row/writer-row-crumble.png) |
| 30 | 舞王 Boss：移动、攻击、受击和离场 | 86.3 | 88 / 86 / 86 / 84 / 87 | 70 年代剪影有辨识度，召来的伴舞有明确分布。几只一起在近邻格起舞时，手脚轮廓和血条会叠，舞王受击／退场也主要用白闪淡出。 | [录像](../../captures/art-review/top50/current/dancer/motion.avi) · [补充图](../../captures/art-review/top50/current/final-boss-exits/dancer-fall.png) |

## 31–40｜Boss、失守过场与关键植物

| 排名 | 分项 | 分数 | 各维 /100 | 具体扣分 | 证据 |
| ---: | --- | ---: | --- | --- | --- |
| 31 | 作家 Boss：移动、攻击、受击和离场 | 86.2 | 87 / 85 / 86 / 86 / 87 | 持书走路与停笔身份明确；大手的演出很强，但脚边的作家本体转换较生硬，受击或死亡用同一个轮廓淡出，读不出不同力道。 | [录像](../../captures/art-review/top50/current/writer-row/motion.avi) · [补充图](../../captures/art-review/top50/current/final-boss-exits/writer-fall.png) · [补充图](../../captures/art-review/top50/current/writer-single/writer-single-warning.png) |
| 32 | 巨人 Boss：移动、攻击、受击和离场 | 85.2 | 88 / 82 / 87 / 82 / 87 | 巨人与受击前的普通植物尺度差很有气势；举锤到落击缺中段，退场仍举着同一把锤淡出，着地的重量感没有保住。 | [录像](../../captures/art-review/top50/current/final-giant/motion.avi) · [补充图](../../captures/art-review/top50/current/giant/view.png) · [补充图](../../captures/art-review/top50/current/final-giant/giant-fall.png) |
| 33 | 小鬼僵尸：移动、攻击、受击和离场 | 82.2 | 84 / 82 / 80 / 83 / 82 | 单独跑来时小体型和衣着能辨，咬坚果时头和手大半被盖住；最后一击的动作主要表现为同一小剪影淡掉。 | [录像](../../captures/art-review/top50/current/final-small-foes/motion.avi) · [补充图](../../captures/art-review/top50/current/final-small-foes/imp-bite.png) · [补充图](../../captures/art-review/top50/current/final-small-foes/imp-leave.png) |
| 34 | 矿工 Boss：移动、攻击、受击和离场 | 86.6 | 88 / 87 / 87 / 84 / 86 | 地表泥土到出土后的镐子和头灯有连续提示；左边缘的出土面积极小，起身最早一帧较难辨认，受击退场没有与钻地或挥镐挂钩。 | [录像](../../captures/art-review/top50/current/miner/motion.avi) · [补充图](../../captures/art-review/top50/current/final-boss-exits/miner-fall.png) |
| 35 | 翼人 Boss：移动、攻击、受击和离场 | 87.6 | 90 / 88 / 87 / 84 / 87 | 展开、收翼与落地影能读出高度，空投也有明确方向。翼人在受击直至消失时仍保留近水平飞姿，缺一个收翼或坠落的败退读点。 | [录像](../../captures/art-review/top50/current/winged/motion.avi) · [补充图](../../captures/art-review/top50/current/final-boss-exits/winged-fall.png) · [补充图](../../captures/art-review/top50/current/winged/winged-glide.png) |
| 36 | 路障／铁桶入屋 | 90.0 ✓ | 90 / 89 / 92 / 90 / 89 | 四条实机路线里帽子随头走、门框能挡住身体；从侧身到进门背向时，完好与破损版本的脚跟有一小段换姿偏快，仍能辨认跨槛与入内。 | [录像](../../captures/art-review/top50/current/breach-conehead/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-buckethead/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-conehead_damaged/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-buckethead_damaged/motion.avi) |
| 37 | Boss 入屋 | 88.3 | 88 / 87 / 90 / 88 / 89 | 巨人低身跨门最有说服力。舞王转背前脚的重心变化短，翼人收翼到伏身过渡快，作家合书后进入暗部较早，几条路线的尾段表现不齐。 | [录像](../../captures/art-review/top50/current/breach-writer/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-gargantuar/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-dancer/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-winged/motion.avi) |
| 38 | 特殊僵尸入屋 | 88.8 | 89 / 88 / 90 / 88 / 89 | 持杆和弃杆、橄榄球装备、伴舞各有清楚剪影。部分小体型或服装偏暗的路线跨进门后，脚底和门槛交接的读点太短；暴走读报僵尸进门也很快收敛成相近步幅。 | [录像](../../captures/art-review/top50/current/breach-imp/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-newspaper_angry/motion.avi) · [补充录像](../../captures/art-review/top50/current/breach-pole_vault/motion.avi) · [局部图页](../../captures/art-review/top50/review-plates/detail-porch.png) |
| 39 | 樱桃炸弹：待机、引爆和离场 | 86.0 | 85 / 86 / 85 / 89 / 86 | 红白爆心和余震分得开；角落测试里爆炸预警的细矩形和花状火星重叠，覆盖信息靠程序线框，爆前姿态也很快让位给特效。 | [录像](../../captures/art-review/top50/current/cherry/motion.avi) · [补充图](../../captures/art-review/top50/current/cherry/cherry-impact.png) · [补充图](../../captures/art-review/top50/current/cherry/cherry-echo.png) |
| 40 | 土豆地雷：待机、引爆和离场 | 86.8 | 87 / 86 / 87 / 88 / 86 | 埋伏与完全武装靠红钮和出土高度分辨，爆开后有碎土落在地面。紧贴一群铁桶时，地雷从可触发到消失很短，地上的小按钮难见。 | [录像](../../captures/art-review/top50/current/mine/motion.avi) · [补充图](../../captures/art-review/top50/current/mine/mine-armed-soon.png) · [补充图](../../captures/art-review/top50/current/mine/mine-impact.png) |

## 41–50｜专项反馈与常用组件

| 排名 | 分项 | 分数 | 各维 /100 | 具体扣分 | 证据 |
| ---: | --- | ---: | --- | --- | --- |
| 41 | 火爆辣椒：待机、引燃和离场 | 87.0 | 85 / 87 / 88 / 89 / 87 | 悬停、落位与扫线火焰都能看见。种下的辣椒身体与热浪之间缺少明显点燃动作，角色让位后主要由整行亮火接管；晚段焦痕比辣椒本体更抢眼。 | [录像](../../captures/art-review/top50/current/jalapeno-look/motion.avi) · [补充图](../../captures/art-review/top50/current/jalapeno-look/fire-portrait.png) · [补充图](../../captures/art-review/top50/current/jalapeno-look/fire-peak.png) |
| 42 | 读报僵尸：移动、攻击、受击和离场 | 87.6 | 90 / 87 / 86 / 86 / 88 | 读报、吃惊、暴怒的脸差别大，碎纸也有动作。靠坚果时纸的下角和前拳先被遮，暴怒到最后一击又回到通用淡出。 | [录像](../../captures/art-review/top50/current/final-small-foes/motion.avi) · [补充图](../../captures/art-review/top50/current/final-small-foes/paper-break.png) · [补充图](../../captures/art-review/top50/current/final-small-foes/paper-fall.png) |
| 43 | 普通帮工：移动、攻击、受击和离场 | 84.8 | 86 / 85 / 85 / 82 / 85 | 从泥里露出上身后向右走，矿镐与手有同一姿态。贴到坚果后镐头轮廓很容易被遮，咬击和挥工具之间的读点偏弱。 | [录像](../../captures/art-review/top50/current/final-workers/motion.avi) · [补充图](../../captures/art-review/top50/current/final-workers/workers-walk.png) · [补充图](../../captures/art-review/top50/current/final-workers/workers-bite.png) |
| 44 | 薄荷无敌描边 | 84.9 | 85 / 86 / 88 / 80 / 84 | 全体与后来种下的植物在同一轮闪光，保护范围清楚。脉冲亮时脸、叶和轮廓一起变白，接近普通受击泛白，忙时较难只凭色光分清。 | [录像](../../captures/art-review/top50/current/direct-combat/motion.avi) · [补充图](../../captures/art-review/top50/current/direct-combat/mint-start.png) · [补充图](../../captures/art-review/top50/current/direct-combat/mint-pulse.png) |
| 45 | 购物目录 | 85.9 | 86 / 85 / 88 / 87 / 84 / 84 | 选中背包目录后底部会出现专用木按钮，实际使用后能看见换货。这个按钮平时隐藏、出现时尺寸仍像次要按钮；结果主要靠顶端小字和货架变化确认。 | [实机图](../../captures/art-review/top50/current/final-interface/catalog-ready.png) · [补充图](../../captures/art-review/top50/current/final-interface/catalog-used.png) · [补充录像](../../captures/art-review/top50/current/shop-input/motion.avi) |
| 46 | 蓝色品质卡框 | 88.0 | 88 / 89 / 88 / 89 / 87 / 86 | 深蓝内衬托住浅色画片，白／蓝一眼可分。高亮银角在小卡上有些粗且碎，和冷色徽章靠近时会分走一部分图案注意力。 | [实机图](../../captures/art-review/top50/current/seed-input/badges-0-blue.png) · [局部图页](../../captures/art-review/top50/review-plates/ui-4.png) |
| 47 | 紫色品质卡框 | 87.8 | 87 / 88 / 90 / 88 / 87 / 86 | 紫晶材质辨识度高，中央深色带给名字留了空间。底角更亮，微斜的金紫纹贴近价格线，在小窗下会和小金币抢视线。 | [实机图](../../captures/art-review/top50/current/seed-input/badges-0-purple.png) · [局部图页](../../captures/art-review/top50/review-plates/ui-4.png) |
| 48 | 战术袋收纳槽 | 84.0 | 83 / 81 / 87 / 87 / 84 / 82 | 木匣、空格和边缘金属都有材质。单格高度很矮，常态、空槽、选中能分，但满载后快捷键和数量挤在同一条细边上。 | [实机图](../../captures/art-review/top50/current/kit/view.png) · [补充图](../../captures/art-review/top50/current/battle/view.png) · [补充图](../../captures/art-review/top50/current/small-kit/view.png) |
| 49 | 路障帮工：移动、攻击、受击和离场 | 85.5 | 87 / 85 / 86 / 83 / 86 | 橙帽和镐都能保留到对应状态，脱帽后仍朝右。咬击时扭身幅度和普通帮工相似，头盔飞件贴着人物与坚果，正忙时不容易读清。 | [录像](../../captures/art-review/top50/current/final-workers/motion.avi) · [补充录像](../../captures/art-review/top50/current/armor-workers/motion.avi) · [补充图](../../captures/art-review/top50/current/final-workers/workers-bare.png) |
| 50 | 铁桶帮工：移动、攻击、受击和离场 | 85.3 | 87 / 85 / 85 / 83 / 86 | 铁桶在钻出时仍贴头，出土从反光桶沿很好认。撞到坚果时上身重叠较多，掉下的桶片一度贴近坚果正脸，挤成一块金属色。 | [录像](../../captures/art-review/top50/current/final-workers/motion.avi) · [补充录像](../../captures/art-review/top50/current/armor-workers/motion.avi) · [补充图](../../captures/art-review/top50/current/final-workers/workers-hit.png) |

### 入屋和多角色记录范围

装备组复跑了路障、铁桶各自完好和破损四种状态。Boss 组复跑巨人、舞王、翼人和作家四条可自然触发的入屋路线；矿工在当前规则下出土后朝右，离开或返场，所以只在第 34 项审查其真实战斗表现。特殊组还对照小鬼、读报完好／暴怒、撑杆持杆／弃杆、自爆、伴舞、橄榄球完好／破损的实际跨槛。

以上记录只用于选择下一批工作。其余未评分项目和原先接近 90 分的项目维持原进度。
