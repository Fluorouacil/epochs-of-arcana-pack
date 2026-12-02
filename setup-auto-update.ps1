$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo = "Fluorouacil/epochs-of-arcana-pack"
$PackName = "Epochs of Arcana"
$UserAgent = "EpochsOfArcanaUpdater/2.0"

Write-Host "=== Настройка автообновления $PackName ===" -ForegroundColor Cyan

$RunningLaunchers = Get-Process -Name "FreesmLauncher", "prismlauncher" -ErrorAction SilentlyContinue
if ($RunningLaunchers) {
    Write-Host "[ВНИМАНИЕ] Обнаружен запущенный FreesmLauncher / Prism Launcher!" -ForegroundColor Red
    Write-Host "Если лаунчер открыт во время записи instance.cfg, он может перезаписать настройки при закрытии." -ForegroundColor Yellow
    Write-Host "После завершения работы этого скрипта закрой и заново открой лаунчер (или закрой его сейчас и перезапусти setup-auto-update.bat)." -ForegroundColor Yellow
}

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
Write-Host "[1/4] Папка Minecraft: $McDir"

# 1. Устанавливаем актуальный sync-pack.ps1 (без зависимости от системной Java!)
$SyncScript = Join-Path $McDir "sync-pack.ps1"
$SyncPart = "$SyncScript.part"
Remove-Item -LiteralPath $SyncPart -Force -ErrorAction SilentlyContinue
Write-Host "[2/4] Загрузка sync-pack.ps1..."
$Ref = "main"
$CacheBust = "?t=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"
try {
    if (Get-Command "curl.exe" -ErrorAction SilentlyContinue) {
        $tmpCommit = [System.IO.Path]::GetTempFileName()
        try {
            $prev = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            & curl.exe -fsSL --max-time 15 -A $UserAgent -o $tmpCommit "https://api.github.com/repos/$Repo/commits/main" 2>$null
            $rc = $LASTEXITCODE
            $ErrorActionPreference = $prev
            if ($rc -eq 0) {
                $cJson = [System.IO.File]::ReadAllText($tmpCommit, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
                if ($cJson.sha -match '^[0-9a-f]{40}$') { $Ref = $cJson.sha; $CacheBust = "" }
            }
        } finally {
            Remove-Item -LiteralPath $tmpCommit -Force -ErrorAction SilentlyContinue
        }
    }
} catch {}

$SyncUrl = "https://raw.githubusercontent.com/$Repo/$Ref/sync-pack.ps1$CacheBust"
$DownloadedSync = $false
try {
    if (Get-Command "curl.exe" -ErrorAction SilentlyContinue) {
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & curl.exe -fsSL --retry 3 --retry-delay 2 --max-time 30 -A $UserAgent -o $SyncPart $SyncUrl
        $rc = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($rc -eq 0 -and (Test-Path -LiteralPath $SyncPart)) { $DownloadedSync = $true }
    } else {
        Invoke-WebRequest -Uri $SyncUrl -OutFile $SyncPart -Headers @{ "User-Agent" = $UserAgent } -UseBasicParsing
        if (Test-Path -LiteralPath $SyncPart) { $DownloadedSync = $true }
    }
} catch {}

if ($DownloadedSync) {
    Move-Item -LiteralPath $SyncPart -Destination $SyncScript -Force
} elseif (Test-Path -LiteralPath (Join-Path $Here "sync-pack.ps1")) {
    Copy-Item -LiteralPath (Join-Path $Here "sync-pack.ps1") -Destination $SyncScript -Force
} elseif (-not (Test-Path -LiteralPath $SyncScript)) {
    throw "Не удалось скачать sync-pack.ps1 с GitHub и локальная копия не найдена."
}

# 2. Прописываем PreLaunchCommand в instance.cfg (работает при каждом запуске игры без Java в PATH!)
if ($InstanceCfg) {
    Write-Host "[3/4] Настройка $InstanceCfg..."
    $BakPath = "$InstanceCfg.bak"
    if (-not (Test-Path -LiteralPath $BakPath)) {
        Copy-Item -LiteralPath $InstanceCfg -Destination $BakPath -Force
    }

    $PreLaunchValue = 'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "sync-pack.ps1" -Side client'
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
    Write-Host "[3/4] Файл instance.cfg не найден — настройка лаунчера пропущена (выполню прямую синхронизацию файлов)." -ForegroundColor Yellow
}

# 3. Немедленная синхронизация всех модов, конфигов, квестов и kubejs (включая перевод Таумономикона!)
Write-Host "[4/4] Полная синхронизация сборки (mods, config, kubejs, shaderpacks)..." -ForegroundColor Cyan
$prev = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $SyncScript -Side client -TargetDir $McDir -NoSelfUpdate -StrictOffline
$syncRc = $LASTEXITCODE
$ErrorActionPreference = $prev
if ($syncRc -ne 0) {
    throw "sync-pack.ps1 завершился с кодом $syncRc"
}

Write-Host ""
Write-Host "Готово! Все файлы (включая kubejs перевод Таумономикона и квесты) обновлены!" -ForegroundColor Green
Write-Host "Если FreesmLauncher / Prism Launcher сейчас открыт — ПОЛНОСТЬЮ ЗАКРОЙ и открой его заново, чтобы подхватился instance.cfg." -ForegroundColor Yellow
