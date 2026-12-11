# Radiophobia 3 / Seb's Pack focused technician source collector
# Run from the game root:
# powershell -NoProfile -ExecutionPolicy Bypass -File .\Collect-TechnicianFocus.ps1
# Read-only. Does not modify game files.

[CmdletBinding()]
param(
    [string]$GameRoot = "",
    [int]$MaxFileMB = 4,
    [int]$MaxTotalMB = 40
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($GameRoot)) { $GameRoot = (Get-Location).Path }
$GameRoot = (Resolve-Path -LiteralPath $GameRoot).Path
$gameData = Join-Path $GameRoot "gamedata"
if (-not (Test-Path -LiteralPath $gameData -PathType Container)) {
    Write-Host "ERROR: gamedata folder not found: $GameRoot" -ForegroundColor Red
    exit 2
}

$outDir = Join-Path $GameRoot "_technician_focus_output"
$stageDir = Join-Path $outDir "source_bundle"
New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
Get-ChildItem -LiteralPath $stageDir -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force

$maxFileBytes = [int64]$MaxFileMB * 1MB
$maxTotalBytes = [int64]$MaxTotalMB * 1MB
$included = New-Object System.Collections.Generic.List[object]
$skipped = New-Object System.Collections.Generic.List[string]
$totalBytes = 0L
$fence = [string]::new([char]96, 3)

$priorityNames = @(
    "outfit.ltx","actor.ltx","system.ltx","weapons.ltx",
    "inventory.script","bind_stalker.script","db.script","id_cleaner.script",
    "fake_outfit.script","trade_manager.script","xr_effects.script",
    "xr_conditions.script","xr_logic.script","ogse_repair.script",
    "rad_repair.script","remkit_main.script","ui_remkit.script",
    "ui_remkit_select.script","z_repair_bar_relationships.script",
    "ogse_signals.script","custom_storage.ltx","custom_storage.script"
)
$extensions = @(".ltx",".script",".xml",".ini",".txt",".json",".lua")
$upgradePattern = '(?im)(^\s*\[(?:up_[^\]]+|upgrade_scheme_[^\]]+)\]|upgrade_scheme|installed_upgrades|precondition_functor|effect_functor|upgrade_mechanic|upgrade_allowed|available_upgrades|item_upgrade|upgrades\s*=|STATE_Write|STATE_Read|on_save|on_load|ogse_signals|custom_data)'
$pathPattern = '(?i)(upgrade|inventory|save|load|outfit|weapon|trade|repair|signal|storage|persistent|custom|bind_stalker|id_cleaner|fake_outfit|xr_conditions|xr_effects|xr_logic|db\.script)'

$allFiles = Get-ChildItem -LiteralPath $gameData -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object {
        ($extensions -contains $_.Extension.ToLowerInvariant()) -and
        $_.FullName -notmatch '\\(logs?|saves?|screenshots?|userdata|cache|shader_cache)\\'
    }

$candidates = New-Object System.Collections.Generic.List[object]
foreach ($file in $allFiles) {
    $relative = $file.FullName.Substring($GameRoot.Length).TrimStart('\').Replace('\','/')
    $name = $file.Name.ToLowerInvariant()
    $isPriority = $priorityNames -contains $name
    $pathMatch = $relative -match $pathPattern
    $contentMatch = $false

    if (-not $isPriority -and ($file.Extension -in @(".ltx",".script",".xml",".lua"))) {
        try {
            $raw = Get-Content -LiteralPath $file.FullName -Raw -ErrorAction Stop
            if ($raw -match $upgradePattern) { $contentMatch = $true }
        } catch {}
    }

    if ($isPriority -or $pathMatch -or $contentMatch) {
        $upgradePath = $relative -match '(?i)upgrade'
        $rank = if ($isPriority) { 0 } elseif ($upgradePath) { 1 } elseif ($contentMatch) { 2 } else { 3 }
        $candidates.Add([pscustomobject]@{
            File = $file
            Relative = $relative
            Rank = $rank
            Bytes = $file.Length
        })
    }
}

$candidates = $candidates | Sort-Object Rank, Relative
$report = New-Object System.Text.StringBuilder
[void]$report.AppendLine("# Focused technician source audit")
[void]$report.AppendLine("")
[void]$report.AppendLine(("Generated: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss zzz")))
[void]$report.AppendLine(("Game root: " + $GameRoot))
[void]$report.AppendLine(("Candidates: " + $candidates.Count))
[void]$report.AppendLine(("Max file: {0} MB; max total: {1} MB" -f $MaxFileMB,$MaxTotalMB))
[void]$report.AppendLine("")
[void]$report.AppendLine("## Included files and contents")
[void]$report.AppendLine("")

foreach ($candidate in $candidates) {
    $file = $candidate.File
    if ($file.Length -gt $maxFileBytes) {
        $skipped.Add($candidate.Relative + [char]9 + "FILE_OVER_LIMIT" + [char]9 + $file.Length)
        continue
    }
    if (($totalBytes + $file.Length) -gt $maxTotalBytes) {
        $skipped.Add($candidate.Relative + [char]9 + "TOTAL_LIMIT" + [char]9 + $file.Length)
        continue
    }

    $dest = Join-Path $stageDir $candidate.Relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    $included.Add([pscustomobject]@{Path=$candidate.Relative;Bytes=$file.Length;SHA256=$hash})
    $totalBytes += $file.Length

    [void]$report.AppendLine(("## " + $candidate.Relative))
    [void]$report.AppendLine("")
    [void]$report.AppendLine(("Bytes: {0}; SHA256: {1}" -f $file.Length,$hash))
    [void]$report.AppendLine("")
    $ext = $file.Extension.TrimStart('.').ToLowerInvariant()
    [void]$report.AppendLine(($fence + $ext))
    try {
        $source = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8
        [void]$report.AppendLine($source)
    } catch {
        [void]$report.AppendLine("[READ ERROR] " + $_.Exception.Message)
    }
    [void]$report.AppendLine($fence)
    [void]$report.AppendLine("")
}

[void]$report.AppendLine("## Skipped files")
[void]$report.AppendLine("")
if ($skipped.Count -eq 0) { [void]$report.AppendLine("None.") }
else { foreach ($entry in $skipped) { [void]$report.AppendLine("- " + $entry) } }

$reportPath = Join-Path $outDir "technician_focus_report.md"
$report.ToString() | Set-Content -LiteralPath $reportPath -Encoding UTF8

$zipPath = Join-Path $outDir "technician_focus_bundle.zip"
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
Compress-Archive -Path (Join-Path $stageDir "*") -DestinationPath $zipPath -CompressionLevel Optimal

$manifestPath = Join-Path $outDir "technician_focus_manifest.txt"
@"
Focused technician source collection complete.
Included: $($included.Count)
Source bytes: $totalBytes
Skipped: $($skipped.Count)

Upload technician_focus_report.md and technician_focus_bundle.zip to the repository.
The report contains source text; the ZIP preserves original relative paths.
No game files were modified.
"@ | Set-Content -LiteralPath $manifestPath -Encoding UTF8

Write-Host ""
Write-Host "DONE. Focused source files created:" -ForegroundColor Green
Write-Host $reportPath
Write-Host $zipPath
Write-Host $manifestPath
Write-Host ("Included: {0}; skipped: {1}; bytes: {2}" -f $included.Count,$skipped.Count,$totalBytes)
