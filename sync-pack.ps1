param(
    [ValidateSet("client", "server")]
    [string]$Side = "client",
    [string]$TargetDir = "",
    [switch]$NoSelfUpdate,
    [switch]$StrictOffline
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo = "Fluorouacil/epochs-of-arcana-pack"
$PackName = "Epochs of Arcana"
$UserAgent = "EpochsOfArcanaUpdater/2.0"

if ([string]::IsNullOrWhiteSpace($TargetDir)) {
    $TargetDir = $PSScriptRoot
}
$TargetDir = [System.IO.Path]::GetFullPath($TargetDir)
if (-not (Test-Path -LiteralPath $TargetDir)) {
    New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
}

function Get-FileSha256([string]$Path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $stream = [System.IO.File]::OpenRead($Path)
        try {
            $hashBytes = $sha.ComputeHash($stream)
            return ([BitConverter]::ToString($hashBytes) -replace '-', '').ToLowerInvariant()
        } finally {
            $stream.Dispose()
        }
    } finally {
        $sha.Dispose()
    }
}

$HasCurl = [bool](Get-Command "curl.exe" -ErrorAction SilentlyContinue)

function Download-Text([string]$Url, [int]$TimeoutSec = 20) {
    if ($HasCurl) {
        $tmp = [System.IO.Path]::GetTempFileName()
        try {
            $prev = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            & curl.exe -fsSL --retry 2 --retry-delay 1 --max-time $TimeoutSec -A $UserAgent -o $tmp $Url 2>$null
            $rc = $LASTEXITCODE
            $ErrorActionPreference = $prev
            if ($rc -ne 0) { throw "curl.exe exited with $rc for $Url" }
            return [System.IO.File]::ReadAllText($tmp, [System.Text.Encoding]::UTF8)
        } finally {
            Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
        }
    }
    $resp = Invoke-WebRequest -Uri $Url -Headers @{ "User-Agent" = $UserAgent } -TimeoutSec $TimeoutSec -UseBasicParsing
    if ($resp.Content -is [byte[]]) {
        return [System.Text.Encoding]::UTF8.GetString($resp.Content)
    }
    return [string]$resp.Content
}

function Download-File([string]$Url, [string]$DestPath) {
    $partPath = "$DestPath.part"
    Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
    if ($HasCurl) {
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & curl.exe -fsSL --retry 3 --retry-delay 2 --max-time 180 -A $UserAgent -o $partPath $Url
        $rc = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($rc -ne 0) {
            Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
            throw "Не удалось скачать $Url (код $rc)"
        }
    } else {
        Invoke-WebRequest -Uri $Url -OutFile $partPath -Headers @{ "User-Agent" = $UserAgent } -TimeoutSec 180 -UseBasicParsing
    }
    return $partPath
}

Write-Host "=== Синхронизация $PackName ($Side) ===" -ForegroundColor Cyan

# 1. Получаем актуальный SHA коммита main (обход кэша CDN raw.githubusercontent.com)
$Ref = "main"
$CacheBust = "?t=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"
try {
    $commitJson = Download-Text "https://api.github.com/repos/$Repo/commits/main" 15 | ConvertFrom-Json
    if ($commitJson.sha -match '^[0-9a-f]{40}$') {
        $Ref = $commitJson.sha
        $CacheBust = ""
    }
} catch {
    # Fallback на main + cache-busting query string
}

# 2. Самообновление sync-pack.ps1
if (-not $NoSelfUpdate -and $PSCommandPath) {
    try {
        $selfUrl = "https://raw.githubusercontent.com/$Repo/$Ref/sync-pack.ps1$CacheBust"
        $remoteScript = Download-Text $selfUrl 20
        if ($remoteScript -and $remoteScript -match 'pack-manifest\.json') {
            $tmpSelf = "$PSCommandPath.new"
            $utf8Bom = [System.Text.UTF8Encoding]::new($true)
            [System.IO.File]::WriteAllText($tmpSelf, $remoteScript.Replace("`r`n", "`n").Replace("`n", "`r`n"), $utf8Bom)
            $curHash = Get-FileSha256 $PSCommandPath
            $newHash = Get-FileSha256 $tmpSelf
            if ($curHash -ne $newHash) {
                Move-Item -LiteralPath $tmpSelf -Destination $PSCommandPath -Force
                Write-Host "[SELF-UPDATE] Обновлён sync-pack.ps1, перезапуск..." -ForegroundColor Yellow
                $prev = $ErrorActionPreference
                $ErrorActionPreference = "Continue"
                & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Side $Side -TargetDir $TargetDir -NoSelfUpdate
                $rc = $LASTEXITCODE
                $ErrorActionPreference = $prev
                exit $rc
            }
            Remove-Item -LiteralPath $tmpSelf -Force -ErrorAction SilentlyContinue
        }
    } catch {
        # Если не удалось самообновиться — продолжаем текущим скриптом
    }
}

# 3. Загружаем pack-manifest.json
$ManifestUrl = "https://raw.githubusercontent.com/$Repo/$Ref/pack-manifest.json$CacheBust"
$Manifest = $null
try {
    $ManifestRaw = Download-Text $ManifestUrl 25
    $Manifest = $ManifestRaw | ConvertFrom-Json
} catch {
    if ($StrictOffline) {
        throw "Не удалось загрузить $ManifestUrl : $_"
    }
    Write-Host "[WARN] Нет связи с GitHub — обновление пропущено, запускаю с текущими файлами." -ForegroundColor Yellow
    exit 0
}

# 4. Очистка устаревших модов и артефактов ThaumcraftUpdater
$LegacyMods = @(
    "bettercombat-forge-1.9.0+1.20.1.jar",
    "player-animation-lib-forge-1.0.2-rc1+1.20.jar",
    "TC4Continuation.ThaumcraftUpdater-1.0.jar"
)
$ModsDir = Join-Path $TargetDir "mods"
foreach ($oldMod in $LegacyMods) {
    $oldPath = Join-Path $ModsDir $oldMod
    if (Test-Path -LiteralPath $oldPath) {
        Remove-Item -LiteralPath $oldPath -Force
        Write-Host "  [DEL] Удалён устаревший мод: $oldMod" -ForegroundColor Yellow
    }
}
foreach ($oldArtifact in @("config\thaumcraftupdater.toml", ".thaumcraftupdater")) {
    $oldArtifactPath = Join-Path $TargetDir $oldArtifact
    if (Test-Path -LiteralPath $oldArtifactPath) {
        Remove-Item -LiteralPath $oldArtifactPath -Recurse -Force
        Write-Host "  [DEL] Удалён артефакт ThaumcraftUpdater: $oldArtifact" -ForegroundColor Yellow
    }
}

# 5. Синхронизация файлов по SHA-256
$TargetEntries = @()
foreach ($entry in $Manifest.files) {
    if ($Side -eq "server" -and $entry.side -ne "both") {
        continue
    }
    $TargetEntries += $entry
}

$CurrentPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$UpdatedCount = 0
$OkCount = 0
$RemovedCount = 0

foreach ($entry in $TargetEntries) {
    $relPosix = [string]$entry.path
    [void]$CurrentPaths.Add($relPosix)
    $expectedSha = ([string]$entry.sha256).ToLowerInvariant()
    $localPath = Join-Path $TargetDir ($relPosix -replace '/', '\')

    $isValid = $false
    if (Test-Path -LiteralPath $localPath -PathType Leaf) {
        if ((Get-FileSha256 $localPath) -eq $expectedSha) {
            $isValid = $true
        }
    }
    if ($isValid) {
        $OkCount++
        continue
    }

    $parentDir = Split-Path -Parent $localPath
    if ($parentDir -and -not (Test-Path -LiteralPath $parentDir)) {
        New-Item -ItemType Directory -Force -Path $parentDir | Out-Null
    }

    if ($entry.source -eq "url" -and $entry.url) {
        $dlUrl = [string]$entry.url
    } else {
        $encodedSegments = ($relPosix -split '/') | ForEach-Object { [Uri]::EscapeDataString($_) }
        $dlUrl = "https://raw.githubusercontent.com/$Repo/$Ref/" + ($encodedSegments -join '/') + $CacheBust
    }

    Write-Host "  [SYNC] $relPosix"
    $partPath = Download-File $dlUrl $localPath
    $gotSha = Get-FileSha256 $partPath
    if ($gotSha -ne $expectedSha) {
        Remove-Item -LiteralPath $partPath -Force -ErrorAction SilentlyContinue
        throw "Ошибка контрольной суммы SHA-256 для $relPosix (ожидалось $expectedSha, получено $gotSha)"
    }
    Move-Item -LiteralPath $partPath -Destination $localPath -Force
    $UpdatedCount++
}

# 6. Удаление файлов, убранных из сборки (личные файлы не затрагиваются)
$StateFile = Join-Path $TargetDir ".epochs-sync-state.json"
if (Test-Path -LiteralPath $StateFile -PathType Leaf) {
    try {
        $prevState = [System.IO.File]::ReadAllText($StateFile, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
        foreach ($oldRel in $prevState.files) {
            if (-not $CurrentPaths.Contains([string]$oldRel)) {
                $oldFull = Join-Path $TargetDir (([string]$oldRel) -replace '/', '\')
                if (Test-Path -LiteralPath $oldFull -PathType Leaf) {
                    Remove-Item -LiteralPath $oldFull -Force
                    Write-Host "  [DEL] Удалён устаревший файл сборки: $oldRel" -ForegroundColor Yellow
                    $RemovedCount++
                }
            }
        }
    } catch {
        # Игнорируем повреждённый state-файл
    }
}

$NewState = @{
    format = 1
    commit = $Ref
    side = $Side
    files = @($CurrentPaths | Sort-Object)
} | ConvertTo-Json -Depth 3
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[System.IO.File]::WriteAllText($StateFile, $NewState, $Utf8NoBom)

$ShortRef = if ($Ref.Length -ge 7) { $Ref.Substring(0, 7) } else { $Ref }
Write-Host "[OK] Синхронизация завершена ($Side, $ShortRef): обновлено $UpdatedCount, актуально $OkCount, удалено $RemovedCount." -ForegroundColor Green
