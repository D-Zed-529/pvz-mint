param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[a-zA-Z0-9_-]+$')]
    [string]$RunName,
    [string]$GodotRoot = 'D:\Tools\Godot\4.7.2-stable'
)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $GodotRoot 'Godot_v4.7.2-stable_win64_console.exe'
$output = Join-Path $project "captures/art-review/$RunName"
if (Test-Path -LiteralPath $output) { throw "Take a new run name: $output" }
$gallery = (New-Item -ItemType Directory -Force -Path "$output/gallery").FullName
$small = (New-Item -ItemType Directory -Force -Path "$output/small").FullName
$env:APPDATA = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("pvz-review-" + [guid]::NewGuid().ToString('N')))).FullName

function Capture([string[]]$arguments) {
    $log = (& $godot --path $project --windowed @arguments 2>&1 | Out-String)
    $code = $LASTEXITCODE
    $log.Trim()
    if ($code -or $log -match 'SCRIPT ERROR|(^|\n)ERROR:') { throw "Capture failed: $arguments" }
}
Capture @('--script','res://tests/play_scene.gd','--quit-after','900','--','title',"$output/title.png",'1200x720')
Capture @('--script','res://tests/play_scene.gd','--quit-after','900','--','title',"$small/title.png",'800x480')
Capture @('--script','res://tests/art_gallery.gd','--quit-after','900','--',$gallery)
Capture @('--script','res://tests/visual_routes.gd','--quit-after','1650','--',$output)
Capture @('--script','res://tests/fitted_walker_checks.gd','--quit-after','650','--',$output)
Capture @('--script','res://tests/developer_browser_checks.gd','--quit-after','1650','--',$output)
Capture @('--script','res://tests/writer_and_seed_look_checks.gd','--quit-after','1200','--',$output)
foreach ($scene in 'battle','giant','imp','kit','pause','seeds','shop','reward') {
    Capture @('--script','res://tests/play_scene.gd','--quit-after','1600','--',$scene,"$output/$scene.png",'1200x720')
}
foreach ($scene in 'seeds','shop','loss-empty') {
    Capture @('--script','res://tests/play_scene.gd','--quit-after','1600','--',$scene,"$small/$scene.png",'800x480')
}
foreach ($kind in 'normal','conehead','buckethead_damaged','imp','gargantuar') {
    Capture @('--write-movie',"$output/porch-$kind.avi",'--fixed-fps','30','--script','res://tests/play_scene.gd',
        '--quit-after','350','--','loss',"$output/loss-$kind.png",'1200x720',$kind)
}
Capture @('--write-movie',"$output/worker-surface.avi",'--fixed-fps','30','--script','res://tests/fitted_walker_checks.gd',
    '--quit-after','330','--',$output,'film')
foreach ($attack in 'row','single') {
    Capture @('--write-movie',"$output/writer-$attack.avi",'--fixed-fps','30',
        '--script','res://tests/writer_film.gd','--quit-after','240','--',$attack)
}
Get-Item -LiteralPath $output | Select-Object -ExpandProperty FullName
