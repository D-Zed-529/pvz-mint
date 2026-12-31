# 植物大战僵尸薄荷版 (PVZ Mint)

Windows 64 位免安装同人策略塔防游戏（Godot 4.7.2 引擎）。本仓库现已包含 `v0.3.8` 完整 Godot 工程源码、美术/音频源文件、自动化测试与设计文档。

## 最新版本下载

前往 [Releases 页面](https://github.com/mintoool/pvz-mint/releases/latest) 下载最新免安装压缩包：

- **最新版**：[v0.3.8 (Windows x64 解压即玩)](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.8)

### 开始游玩
1. 下载压缩包并选择「全部解压缩」到任意可写入目录。
2. 双击文件夹内的 `PVZ-Mint-Preview-0.3.8.exe` 即可直接开始游戏，无需安装运行库或联网。
3. 存档目录：`%APPDATA%\PVZ Mint Godot`；快捷键：`Q` 切换铲子、`Tab` 切换倍速、`Esc` 暂停与图鉴、`1-6` 使用道具、`Ctrl + K` 打开开发者模式（战斗/商店/智慧树可用）。

## v0.3.8 更新亮点

- 咖啡菇新增「阳光菇」被动；瓜子机关枪的产速代价减半。
- 道具栏可收起，铲子常驻。双头大嘴花共用一簇叶子，左右独立吞咽。
- 优化植物与僵尸骨骼、抛射动画及胜负战报，修复道具误耗、商店误购和结算漏收阳光等问题。

[完整更新日志](CHANGELOG.md)

特别感谢 [@D-Zed-529](https://github.com/D-Zed-529) 在 [Fork](https://github.com/D-Zed-529/pvz-mint) 上细致打磨动作并提交 [PR #1](https://github.com/mintoool/pvz-mint/pull/1)。本版采纳并调整了其中的植物骨骼与动态发射口、僵尸步态与啃食、战场提示、商店交易和存档校验等改进。也谢谢你提供的逐帧对照和回归用例！

## 源码开发与运行（Godot 4.7.2）

- **引擎版本**：Godot 4.7.2 Standard（GL Compatibility）
- **目录结构**：
  - `project.godot` / `scenes/`：工程入口与核心场景
  - `scripts/battle/`：棋盘、出怪、植物与僵尸战斗规则
  - `scripts/campaign/`：跨关流程、奖励、商店、存档与智慧树逻辑
  - `scripts/ui/`、`ui/`：战斗演出、动画表现与界面主题
  - `data/`：植物/僵尸/被动/道具/智慧树配置 JSON
  - `assets/`：全部美术帧、立绘、UI、字体与音效源文件
  - `tests/`、`tools/`：自动化回归测试、动画对比脚本与构建脚本
  - `docs/`：动画复用规范与历次美术验收记录（含 `docs/art-review/`）
- **首次检出运行**：
  ```powershell
  # 首次导入资源（自动重建 .godot/ 缓存）
  powershell -File tools/godot.ps1 -Action import -GodotRoot "<你的 Godot 4.7.2 目录>"
  # 运行核心回归测试
  powershell -File tools/godot.ps1 -Action test -GodotRoot "<你的 Godot 4.7.2 目录>"
  # 启动游戏
  powershell -File tools/godot.ps1 -Action play -GodotRoot "<你的 Godot 4.7.2 目录>"
  ```

## 历史里程碑归档

| 版本 | 说明 | 下载 |
| --- | --- | --- |
| **v0.3.8** | 最新版 · 阳光菇、双头大嘴花与战场体验更新 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.8) |
| **v0.3.75** | 战斗顶栏、暂停、存档和无尽模式修复 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.75) |
| **v0.3.74** | Bug 修复、地下矿工与土豆雷判定及战斗/续档回归 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.74) |
| **v0.3.73** | 修复爆炸灰化、Boss 血条与多项战斗/商店/存档缺陷 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.73) |
| **v0.3.72** | 138 项被动扩展大版本（咖啡菇进阶被动 + 8 项新多档被动） | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.72) |
| **v0.3.70** | 新植物「咖啡菇」4 阶进化体系、统一护盾条与快捷键 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.70) |
| **v0.3.66** | 无尽守夜模式与庭院成就勋章体系大版本 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.66) |
| **v0.3.62** | Godot 4 引擎重构早期里程碑 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v0.3.62) |
| **v1.3.0-pygame** | 初代经典 Pygame 完整版 | [Release](https://github.com/mintoool/pvz-mint/releases/tag/v1.3.0-pygame) |
