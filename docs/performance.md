# Godot 导出与性能回归

## 资源边界

- 保留完整 PNG 母版。大幅彩绘贴图通过同名 `.import` 选择 Godot 的有损 WebP 导入，战斗图集质量 0.93，其他大图 0.90。保持图集尺寸、透明通道、裁切坐标和原有 mipmap 设置。小图、部分特效及程序取色素材维持原导入方式。
- `export_presets.cfg` 只在导出时排除旧立绘、已替换的界面原稿、旧版逐帧街道僵尸和未使用的字体。街道僵尸现由 `PuppetRig` 驱动，头像、落地头盔和工具仍使用原图。重新启用 `painted_street_cels.gd` 时应同步恢复 `street341` 的行走、进食和收势图集。
- 立绘、徽章、失守演出和旧骨骼按需加载。实战仍使用的读报和舞王图集在进入战斗时准备，避免首次出场同步解码。不要根据文件名的文本搜索结果批量删除素材，多个界面会按 ID 拼接路径。

## 复测

使用 Godot 4.7.2 Standard。测试环境应使用单独的用户数据目录。在工程根目录执行以下 PowerShell 命令。测试脚本由本机目录提供，实际场景、数据和资源从导出包读取。

```powershell
$engine = 'D:\Tools\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe'
$dir = Join-Path $env:TEMP ("MintBenchmark-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $dir | Out-Null
$env:APPDATA = $dir
$pack = Join-Path $dir 'benchmark.pck'
& $engine --headless --path . --editor --import
& $engine --headless --path . --export-pack 'Windows Desktop' $pack
& $engine --headless --main-pack $pack --script "$PWD/tests/export_assets.gd"
& $engine --main-pack $pack --windowed --audio-driver Dummy --fixed-fps 60 --script "$PWD/tests/performance.gd" -- wide play cadence snapshot
```

- 也可传入嵌入 PCK 的 Windows EXE。资源检查应输出 PASS，日志中不应出现脚本或加载错误。
- 把 `wide play` 分别改为 `wide field`、`wide play night`、`wide stems`，可测密集战斗、夜景和混合植株。保留 `cadence snapshot` 可复核计时和终态。两版使用相同的外部测试脚本，交替运行至少三次，比较各轮中位数和 P95。
- 每次固定种子 21，模拟 210 帧，前 30 帧预热。固定步长仅决定模拟时间。帧耗时使用真实时钟，包含渲染和调度。无头模式适合分析逻辑与画面准备开销，不能用于估计玩家帧率。
- 先核对 `FINAL`、`MOTION seed`、击杀数、金币和峰值弹体，再比较速度。单独录制画质对照，避免把截图回读计入帧耗时。
