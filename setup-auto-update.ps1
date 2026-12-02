$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$PackUrl = "https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack.toml"
$BootstrapUrl = "https://github.com/packwiz/packwiz-installer-bootstrap/releases/download/v0.0.3/packwiz-installer-bootstrap.jar"
$LegacyMods = @(
    "bettercombat-forge-1.9.0+1.20.1.jar",
    "player-animation-lib-forge-1.0.2-rc1+1.20.jar",
    "TC4Continuation.ThaumcraftUpdater-1.0.jar"
)

Write-Host "=== Настройка автообновления Epochs of Arcana ===" -ForegroundColor Cyan

$Here = $PSScriptRoot
$InstanceDir = $null
$InstanceCfg = $null
$McDir = $null

$HereCfg = Join-Path $Here "instance.cfg"
$ParentDir = Split-Path -Parent $Here
$ParentCfg = if ($ParentDir) { Join-Path $ParentDir "instance.cfg" } else { $null }

if (Test-Path -LiteralPath $HereCfg) {
    $InstanceDir = $Here
    $InstanceCfg = $HereCfg
    if (Test-Path -LiteralPath (Join-Path $InstanceDir ".minecraft")) {
        $McDir = Join-Path $InstanceDir ".minecraft"
    } elseif (Test-Path -LiteralPath (Join-Path $InstanceDir "minecraft")) {
        $McDir = Join-Path $InstanceDir "minecraft"
    } else {
        $McDir = Join-Path $InstanceDir ".minecraft"
    }
} elseif ($ParentCfg -and (Test-Path -LiteralPath $ParentCfg)) {
    $InstanceDir = $ParentDir
    $InstanceCfg = $ParentCfg
    $McDir = $Here
} else {
    if (Test-Path -LiteralPath (Join-Path $Here ".minecraft")) {
        $McDir = Join-Path $Here ".minecraft"
    } elseif (Test-Path -LiteralPath (Join-Path $Here "minecraft")) {
        $McDir = Join-Path $Here "minecraft"
    } else {
        $McDir = $Here
    }
}

if (-not (Test-Path -LiteralPath $McDir)) {
    New-Item -ItemType Directory -Force -Path $McDir | Out-Null
}
$ModsDir = Join-Path $McDir "mods"
if (-not (Test-Path -LiteralPath $ModsDir)) {
    New-Item -ItemType Directory -Force -Path $ModsDir | Out-Null
}

Write-Host "[1/4] Папка Minecraft: $McDir"

# 1. Скачиваем packwiz-installer-bootstrap.jar
$BootstrapJar = Join-Path $McDir "packwiz-installer-bootstrap.jar"
$PartJar = "$BootstrapJar.part"
Remove-Item -LiteralPath $PartJar -Force -ErrorAction SilentlyContinue
Write-Host "[2/4] Загрузка packwiz-installer-bootstrap.jar..."
if (Get-Command "curl.exe" -ErrorAction SilentlyContinue) {
    & curl.exe -fL --retry 3 --retry-delay 2 -A "EpochsOfArcanaUpdater/1.0" -o $PartJar $BootstrapUrl
    if ($LASTEXITCODE -ne 0) { throw "Не удалось скачать packwiz-installer-bootstrap.jar (код $LASTEXITCODE)" }
} else {
    Invoke-WebRequest -Uri $BootstrapUrl -OutFile $PartJar -Headers @{ "User-Agent" = "EpochsOfArcanaUpdater/1.0" } -UseBasicParsing
}
Move-Item -LiteralPath $PartJar -Destination $BootstrapJar -Force

# 2. Удаляем устаревшие моды (до перехода на packwiz)
foreach ($oldMod in $LegacyMods) {
    $oldPath = Join-Path $ModsDir $oldMod
    if (Test-Path -LiteralPath $oldPath) {
        Remove-Item -LiteralPath $oldPath -Force
        Write-Host "  [DEL] Удалён устаревший мод: $oldMod" -ForegroundColor Yellow
    }
}
foreach ($oldArtifact in @("config\thaumcraftupdater.toml", ".thaumcraftupdater")) {
    $oldArtifactPath = Join-Path $McDir $oldArtifact
    if (Test-Path -LiteralPath $oldArtifactPath) {
        Remove-Item -LiteralPath $oldArtifactPath -Recurse -Force
        Write-Host "  [DEL] Удалён артефакт ThaumcraftUpdater: $oldArtifact" -ForegroundColor Yellow
    }
}

# 3. Прописываем PreLaunchCommand в instance.cfg (FreesmLauncher / Prism Launcher)
if ($InstanceCfg) {
    Write-Host "[3/4] Настройка $InstanceCfg..."
    $BakPath = "$InstanceCfg.bak"
    if (-not (Test-Path -LiteralPath $BakPath)) {
        Copy-Item -LiteralPath $InstanceCfg -Destination $BakPath -Force
    }

    $PreLaunchValue = '"$INST_JAVA" -jar packwiz-installer-bootstrap.jar ' + $PackUrl
    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $Lines = [System.Collections.Generic.List[string]]::new()
    foreach ($line in [System.IO.File]::ReadAllLines($InstanceCfg, [System.Text.Encoding]::UTF8)) {
        $Lines.Add($line)
    }

    $FoundOverride = $false
    $FoundPreLaunch = $false
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        if ($Lines[$i] -match '^\s*OverrideCommands\s*=') {
            $Lines[$i] = "OverrideCommands=true"
            $FoundOverride = $true
        } elseif ($Lines[$i] -match '^\s*PreLaunchCommand\s*=') {
            $Lines[$i] = "PreLaunchCommand=$PreLaunchValue"
            $FoundPreLaunch = $true
        }
    }
    if (-not $FoundOverride) { $Lines.Add("OverrideCommands=true") }
    if (-not $FoundPreLaunch) { $Lines.Add("PreLaunchCommand=$PreLaunchValue") }

    [System.IO.File]::WriteAllLines($InstanceCfg, $Lines.ToArray(), $Utf8NoBom)
    Write-Host "  [OK] PreLaunchCommand записан в instance.cfg" -ForegroundColor Green
} else {
    Write-Host "[3/4] Файл instance.cfg не найден — настройка лаунчера пропущена (синхронизирую только файлы)." -ForegroundColor Yellow
}

# 4. Первичная синхронизация, если в системе доступна Java
$JavaCmd = Get-Command "java" -ErrorAction SilentlyContinue
if ($JavaCmd) {
    Write-Host "[4/4] Первичная синхронизация сборки..." -ForegroundColor Cyan
    Push-Location -LiteralPath $McDir
    try {
        & $JavaCmd.Source -jar $BootstrapJar -g $PackUrl
        if ($LASTEXITCODE -ne 0) {
            throw "packwiz-installer-bootstrap.jar завершился с кодом $LASTEXITCODE"
        }
    } finally {
        Pop-Location
    }
    Write-Host "[OK] Сборка синхронизирована!" -ForegroundColor Green
} else {
    Write-Host "[4/4] Системная java не найдена в PATH — первичная синхронизация выполнится автоматически при первом запуске игры в лаунчере." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Готово! Если FreesmLauncher / Prism Launcher сейчас открыт — ПОЛНОСТЬЮ ЗАКРОЙ и открой его заново, чтобы подхватился instance.cfg, затем просто жми Играть." -ForegroundColor Green
