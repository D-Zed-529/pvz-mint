param(
    [ValidateSet('editor', 'play', 'import', 'test', 'capture', 'build', 'export', 'package')]
    [string]$Action = 'play',
    [string]$GodotRoot = 'D:\Tools\Godot\4.7.2-stable'
)

$ErrorActionPreference = 'Stop'
$Project = Split-Path -Parent $PSScriptRoot
$Console = Join-Path $GodotRoot 'Godot_v4.7.2-stable_win64_console.exe'
$Gui = Join-Path $GodotRoot 'Godot_v4.7.2-stable_win64.exe'

function Invoke-Godot {
    & $Console --path $Project @args
    if ($LASTEXITCODE -ne 0) { throw "Godot exited with code $LASTEXITCODE" }
}

function Write-WindowsBuild {
    $dir = Join-Path $Project 'dist'
    New-Item -ItemType Directory -Force $dir | Out-Null
    $game = Join-Path $dir '植物大战僵尸薄荷版 Godot.exe'
    $notice = Join-Path $dir '开源许可.txt'
    Invoke-Godot --headless --export-release 'Windows Desktop' $game
    & $Console --path $Project --headless --script res://tools/write_engine_notices.gd -- $notice
    if ($LASTEXITCODE -ne 0) { throw "Unable to write engine notices" }
}

function Write-Package {
    $dir = Join-Path $Project 'dist'
    $path = Join-Path $dir '植物大战僵尸薄荷版-Godot-Windows-x64.zip'
    $stream = [IO.File]::Open($path, [IO.FileMode]::Create)
    try {
        $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $true, [Text.Encoding]::UTF8)
        try {
            foreach ($name in '植物大战僵尸薄荷版 Godot.exe','开源许可.txt') {
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $dir $name), $name, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
            }
        } finally { $archive.Dispose() }
    } finally { $stream.Dispose() }
}
switch ($Action) {
    'package' { Write-Package }
    'editor' { & $Gui --path $Project --editor }
    'play' { Invoke-Godot }
    'import' { Invoke-Godot --headless --editor --import }
    'test' {
        foreach ($check in 'check','battle_checks','save_checks','campaign_checks','acceptance') {
            Invoke-Godot --headless --script "res://tests/$check.gd" --quit-after 650
        }
    }
    'capture' {
        $dir = Join-Path $Project 'captures'
        New-Item -ItemType Directory -Force $dir | Out-Null
        foreach ($scene in 'battle','seeds','shop','reward') {
            & $Console --path $Project --windowed --script res://tests/play_scene.gd --quit-after 350 -- $scene (Join-Path $dir "$scene-preview.png")
            if ($LASTEXITCODE -ne 0) { throw "Screen test failed: $scene" }
        }
    }
    'build' { Write-WindowsBuild }
    'export' { Write-WindowsBuild; Write-Package }
}


