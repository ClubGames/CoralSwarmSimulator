# Сборка Windows-версии Coral Swarm Simulator (Godot 4.3).
# Использование (из корня репозитория):
#   powershell -ExecutionPolicy Bypass -File tools/build_windows.ps1
# Или укажите путь к Godot:  $env:GODOT_BIN = "C:\Godot\Godot_v4.3-stable_win64.exe"
$ErrorActionPreference = "Stop"

$Godot = $env:GODOT_BIN
if (-not $Godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { $Godot = $cmd.Source }
}
if (-not $Godot -or -not (Test-Path $Godot)) {
    Write-Host "Godot не найден. Скачайте Godot 4.3 с https://godotengine.org/download"
    Write-Host "и экспортируйте шаблоны (Editor -> Manage Export Templates -> Download and Install),"
    Write-Host "либо запустите: python tools/setup_godot.py"
    exit 1
}

New-Item -ItemType Directory -Force builds | Out-Null
& $Godot --headless --path . --import
if ($LASTEXITCODE -ne 0) { throw "Импорт проекта не удался" }
& $Godot --headless --path . --export-release "Windows Desktop" "builds/CoralSwarmSimulator-Windows-x86_64.exe"
if ($LASTEXITCODE -ne 0) { throw "Экспорт не удался" }
Write-Host "Готово: builds/CoralSwarmSimulator-Windows-x86_64.exe"
