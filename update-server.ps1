param(
    [string]$JavaPath = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-Location -LiteralPath $PSScriptRoot

$PackUrl = "https://raw.githubusercontent.com/Fluorouacil/epochs-of-arcana-pack/main/pack.toml"
$BootstrapUrl = "https://github.com/packwiz/packwiz-installer-bootstrap/releases/download/v0.0.3/packwiz-installer-bootstrap.jar"
$LegacyMods = @(
    "bettercombat-forge-1.9.0+1.20.1.jar",
    "player-animation-lib-forge-1.0.2-rc1+1.20.jar",
    "TC4Continuation.ThaumcraftUpdater-1.0.jar"
)

if (-not (Test-Path -LiteralPath "mods")) {
    New-Item -ItemType Directory -Force -Path "mods" | Out-Null
}

foreach ($oldMod in $LegacyMods) {
    $oldPath = Join-Path "mods" $oldMod
    if (Test-Path -LiteralPath $oldPath) {
        Remove-Item -LiteralPath $oldPath -Force
        Write-Host "[DEL] Удалён устаревший мод: $oldMod" -ForegroundColor Yellow
    }
}
foreach ($oldArtifact in @("config\thaumcraftupdater.toml", ".thaumcraftupdater")) {
    $oldArtifactPath = Join-Path $PSScriptRoot $oldArtifact
    if (Test-Path -LiteralPath $oldArtifactPath) {
        Remove-Item -LiteralPath $oldArtifactPath -Recurse -Force
        Write-Host "[DEL] Удалён артефакт ThaumcraftUpdater: $oldArtifact" -ForegroundColor Yellow
    }
}

$BootstrapJar = Join-Path $PSScriptRoot "packwiz-installer-bootstrap.jar"
if (-not (Test-Path -LiteralPath $BootstrapJar)) {
    Write-Host "[DL] Загрузка packwiz-installer-bootstrap.jar..."
    $PartJar = "$BootstrapJar.part"
    if (Get-Command "curl.exe" -ErrorAction SilentlyContinue) {
        & curl.exe -fL --retry 3 --retry-delay 2 -A "EpochsOfArcanaServerUpdater/1.0" -o $PartJar $BootstrapUrl
        if ($LASTEXITCODE -ne 0) { throw "Не удалось скачать packwiz-installer-bootstrap.jar" }
    } else {
        Invoke-WebRequest -Uri $BootstrapUrl -OutFile $PartJar -Headers @{ "User-Agent" = "EpochsOfArcanaServerUpdater/1.0" } -UseBasicParsing
    }
    Move-Item -LiteralPath $PartJar -Destination $BootstrapJar -Force
}

$JavaExe = $null
if ($JavaPath -and (Get-Command $JavaPath -ErrorAction SilentlyContinue)) {
    $JavaExe = $JavaPath
} else {
    $localJre = Get-ChildItem -Path (Join-Path $PSScriptRoot ".jre") -Filter "java.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($localJre) { $JavaExe = $localJre.FullName }
}
if (-not $JavaExe) {
    $sysJava = Get-Command "java" -ErrorAction SilentlyContinue
    if ($sysJava) { $JavaExe = $sysJava.Source }
}
if (-not $JavaExe) { throw "Java не найдена. Установите Java 17 или передайте -JavaPath." }

Write-Host "[SYNC] Обновление сервера из $PackUrl..." -ForegroundColor Cyan
& $JavaExe -jar $BootstrapJar -g -s server $PackUrl
if ($LASTEXITCODE -ne 0) { throw "Ошибка обновления (код $LASTEXITCODE)" }
Write-Host "[OK] Сервер обновлён (world/ и server.properties не затронуты)." -ForegroundColor Green
