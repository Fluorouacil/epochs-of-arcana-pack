$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Set-Location -LiteralPath $PSScriptRoot

$Repo = "Fluorouacil/epochs-of-arcana-pack"
$UserAgent = "EpochsOfArcanaServerUpdater/2.0"
$SyncScript = Join-Path $PSScriptRoot "sync-pack.ps1"
$SyncPart = "$SyncScript.part"
Remove-Item -LiteralPath $SyncPart -Force -ErrorAction SilentlyContinue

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
$Downloaded = $false
try {
    if (Get-Command "curl.exe" -ErrorAction SilentlyContinue) {
        $prev = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & curl.exe -fsSL --retry 3 --retry-delay 2 --max-time 30 -A $UserAgent -o $SyncPart $SyncUrl
        $rc = $LASTEXITCODE
        $ErrorActionPreference = $prev
        if ($rc -eq 0 -and (Test-Path -LiteralPath $SyncPart)) { $Downloaded = $true }
    } else {
        Invoke-WebRequest -Uri $SyncUrl -OutFile $SyncPart -Headers @{ "User-Agent" = $UserAgent } -UseBasicParsing
        if (Test-Path -LiteralPath $SyncPart) { $Downloaded = $true }
    }
} catch {}

if ($Downloaded) {
    Move-Item -LiteralPath $SyncPart -Destination $SyncScript -Force
} elseif (-not (Test-Path -LiteralPath $SyncScript)) {
    throw "Не удалось скачать sync-pack.ps1"
}

$prev = $ErrorActionPreference
$ErrorActionPreference = "Continue"
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $SyncScript -Side server -TargetDir $PSScriptRoot -NoSelfUpdate -StrictOffline
$rc = $LASTEXITCODE
$ErrorActionPreference = $prev
if ($rc -ne 0) { throw "Ошибка обновления (код $rc)" }
Write-Host "[OK] Сервер обновлён (world/ и server.properties не затронуты)." -ForegroundColor Green
