# Boss 立绘清边复查

这轮没有改写 Boss 原 PNG，也没有重排动画图集。处理对象是游戏实际使用的 21 张动作图集，而不是没有走到的 `portraits_v2/zombies` 旧图。作家/矿工/舞王/翼人/巨人的机制、步速、出招时机、碰撞、裁切和脚底锚一致。

## 逐部件审查

| 角色 | 实际素材（`assets/combat/`，均为 PNG） | 重点 |
|---|---|---|
| 作家 | `writer_walk_porch`、`writer_ink_pose`、`writer_reaction` | 头帽、羽毛、鼻口；翻页手指和书脊；衣尾、鞋底。压掉帽子/衣襟旁旧的淡底；保留笔尖、书页、衣袍的大片明暗，不改写作特效。 |
| 矿工 | `miner_emerge`、`miner_stride`、`miner_swing`、`miner_rest` | 头灯和头盔下压的阴影；持镐手与袖口接缝；工装和厚底鞋。削减旧抠图彩边和领袖的碎纹；地洞、破土、尘和脚底阴影不属于立绘，不处理。 |
| 舞王 | `disco_lead`、`disco_finale`、`disco_door` | 发团轮廓、眼皮和牙缝；衣领、金坠、手势和喇叭裤脚。减少红黄外沿和彩色纤维噪点，不同步替换伴舞的脸或动作。 |
| 翼人 | `aviator_flight`、`aviator_wing_transfer`、`aviator_porch`、`aviator_landing` | 护目镜亮面、嘴和皮帽护耳；翼膜、翼梁扣件、围巾尾；收翼与双脚接地。透明底雾收干净，翅尖/手指等细轮廓保留，不改空投伞或电镀细节。 |
| 巨人 | `giant_iron_hammer`、`giant_stride`、`giant_hammer_low`、`giant_hammer_strike`、`giant_grounded_defeat`、`giant_iron_door` | 锤头分面、束带铆钉、锤柄与手掌；前胸/手臂暗部；鞋底与跪姿。去碎石纹尖点，不磨平结构块面；低姿起落和接地锚保持不变。 |
| 共用过门 | `boss_threshold` | 作家收书、舞王转身、翼人收翼，仍取原来的过门帧。 |

## 改动与证据

- 以上 PNG 如旧，仅 `.png.import` 的 mipmap 开关改动。取样器通过两次近邻层级采样压低弱对比的高频纹理；边缘用 alpha 路径清掉抠图残色。已有高反差的线、结构阴影和轮廓不做均匀模糊。Boss 专用的材质缓存同时保持命中闪白和冻结的原颜色。
- `captures/art-review/r317-boss-refinish/source-cels.png`：21 张原图的接触表，每行从左到右按上表顺序，可查看原有服装、腕袖、鞋底与肢体姿势。
- `captures/art-review/r317-boss-refinish/final/boss_finish_qa-{small,large}-headless/boss-fringe-battle-ab.png`：按 800×480、1200×720 的典型立绘大小计算的 CPU 采样对照，上旧、下新；从左到右为作家、矿工、舞王、翼人、巨人。这是采样概念与轮廓检查，不是实际 GPU 截屏。两档轮廓在半透明阈值 0.5 下代表姿势重合约 98.3%–99.8%、99.6%–99.8%。
- `tests/boss_finish_qa.gd`：隔离存档，进入主界面→后院→选卡→战斗。检查实际图鉴/小图/放置光标、走路/飞行、命中材质、进屋步幅与倒地帧；补验白名单旧图和已重绘图各走对应分支。该脚本和 CPU 对照不会发布进游戏。

## 同批老全身立绘接入

对读报、橄榄球、撑杆和部分老动作变体只做更轻的采样（只对白名单纹理，不是角色一刀切）；进入图鉴、光标、草坪、入屋读取相同来源。已通过重绘的 `imp_stride_mend`、`imp_transfer`、`disco_crew`、`disco_crew_counterstep`、`exploder_stride_clean`、`helper_stride` 不套旧图的清边材质。通用植物、弹道、街装三只与技能特效不走此材质。

未在这轮单独开实体窗口。最终 OpenGL 画面与高并发帧率要走统一实机验收；不能用上述离线取样图冒充录屏，也不因本轮通过而声称 1–30 完整通关。
