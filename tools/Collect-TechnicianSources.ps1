# Radiophobia 3 + Seb's Pack source collector
# Put this file in the game root (the folder containing gamedata), then run:
# powershell -NoProfile -ExecutionPolicy Bypass -File .\Collect-TechnicianSources.ps1
# Read-only: does not modify game files.

[CmdletBinding()]
param(
    [string]$GameRoot = "",
    [int]$MaxFileMB = 4,
    [int]$MaxTotalMB = 18
)

$ErrorActionPreference = "Stop"
$script:Skipped = New-Object System.Collections.Generic.List[string]
$script:Included = New-Object System.Collections.Generic.List[object]
$script:TotalBytes = 0L
$maxFileBytes = [int64]$MaxFileMB * 1MB
$maxTotalBytes = [int64]$MaxTotalMB * 1MB
$fence = [string]::new([char]96, 3)

function Add-ReportLine([System.Text.StringBuilder]$Builder, [string]$Value) {
    [void]$Builder.AppendLine($Value)
}
function Get-RelativePath([string]$Base, [string]$Path) {
    $baseFull = [IO.Path]::GetFullPath($Base).TrimEnd('\') + '\'
    $pathFull = [IO.Path]::GetFullPath($Path)
    return $pathFull.Substring($baseFull.Length).Replace('\','/')
}

if ([string]::IsNullOrWhiteSpace($GameRoot)) { $GameRoot = (Get-Location).Path }
$GameRoot = (Resolve-Path -LiteralPath $GameRoot).Path
$gameData = Join-Path $GameRoot "gamedata"
if (-not (Test-Path -LiteralPath $gameData -PathType Container)) {
    Write-Host "Не найдена папка gamedata в: $GameRoot" -ForegroundColor Red
    Write-Host "Запусти скрипт из корня установленной Radiophobia 3."
    exit 2
}

$outDir = Join-Path $GameRoot "_technician_audit_output"
$stageDir = Join-Path $outDir "source_bundle"
New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
Get-ChildItem -LiteralPath $stageDir -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force

$report = New-Object System.Text.StringBuilder
Add-ReportLine $report "# Technician source audit"
Add-ReportLine $report ""
Add-ReportLine $report ("Generated: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss zzz"))
Add-ReportLine $report ("Game root: " + $GameRoot)
Add-ReportLine $report ("Computer: " + $env:COMPUTERNAME)
Add-ReportLine $report ("PowerShell: " + $PSVersionTable.PSVersion)
Add-ReportLine $report ""
Add-ReportLine $report "## Collection policy"
Add-ReportLine $report "Read-only scan. No game files are modified. Only text/config/script files under gamedata are copied."
Add-ReportLine $report ("Per-file cap: {0} MB; total text cap: {1} MB." -f $MaxFileMB,$MaxTotalMB)
Add-ReportLine $report "Executables, DLLs, saves, logs, credentials, user data and binary assets are excluded."
Add-ReportLine $report ""

$priorityNames = @(
    "system.ltx","actor.ltx","outfit.ltx","item_upgrades.ltx",
    "stalkers_upgrade_info.ltx","inventory_upgrades.ltx","inventory_upgrades.script",
    "trade_manager.script","xr_effects.script","xr_conditions.script","xr_logic.script","trade_barman.ltx","trade_trader.ltx",
    "trade_generic.ltx","trade_military.ltx","trade_dolg.ltx",
    "trade_freedom.ltx","trade_bandit.ltx","trade_ecolog.ltx",
    "trade_stalker.ltx","trade_monolith.ltx","trade_nebo.ltx",
    "trade_isg.ltx","trade_merc.ltx","trade_csky.ltx",
    "death_items_count.ltx","death_generic.ltx","damages.ltx",
    "weapons.ltx","w_ak74.ltx","w_abakan.ltx","w_garand.ltx",
    "ogse_repair.script","rad_repair.script","z_repair_bar_relationships.script",
    "remkit_main.script","ui_remkit.script","ui_remkit_select.script","rx_wmgr.script",
    "ui_repair.xml","dialogs_repair.xml","stable_repair_dialogs.xml",
    "dialogs_repair_gameplay_text.xml","ui_repair_ui_text.xml",
    "mod_system_weapon_addons_garand.ltx","mod_system_liz_outfitanimations.ltx",
    "rx_weapon_mgr.ltx","rx_weapon_mgr_ws.ltx"
)
$allowedExtensions = @(".ltx",".script",".xml",".ini",".txt",".json",".lua")
$files = Get-ChildItem -LiteralPath $gameData -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object {
        ($allowedExtensions -contains $_.Extension.ToLowerInvariant()) -and
        $_.FullName -notmatch '\\(logs?|saves?|screenshots?|userdata|cache|shader_cache)\\'
    } |
    Sort-Object @{
        Expression = { if ($priorityNames -contains $_.Name.ToLowerInvariant()) { 0 } else { 1 } }
    }, FullName

Add-ReportLine $report "## File inventory"
Add-ReportLine $report ""
Add-ReportLine $report "| Relative path | Bytes | SHA256 |"
Add-ReportLine $report "|---|---:|---|"

foreach ($file in $files) {
    $rel = Get-RelativePath $GameRoot $file.FullName
    try { $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash }
    catch { $hash = "HASH_ERROR" }
    Add-ReportLine $report ("| **{0}** | {1} | {2} |" -f $rel,$file.Length,$hash)

    if ($file.Length -gt $maxFileBytes) {
        $script:Skipped.Add($rel + [char]9 + "FILE_OVER_LIMIT" + [char]9 + $file.Length)
        continue
    }
    if (($script:TotalBytes + $file.Length) -gt $maxTotalBytes) {
        $script:Skipped.Add($rel + [char]9 + "TOTAL_LIMIT" + [char]9 + $file.Length)
        continue
    }

    $dest = Join-Path $stageDir $rel
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
    $script:Included.Add([pscustomobject]@{Path=$rel;Bytes=$file.Length;SHA256=$hash})
    $script:TotalBytes += $file.Length
}

Add-ReportLine $report ""
Add-ReportLine $report "## Included source files"
Add-ReportLine $report ""
foreach ($entry in $script:Included) {
    Add-ReportLine $report ("- **{0}** ({1} bytes, SHA256 {2})" -f $entry.Path,$entry.Bytes,$entry.SHA256)
}
Add-ReportLine $report ""
Add-ReportLine $report "## Skipped files"
Add-ReportLine $report ""
if ($script:Skipped.Count -eq 0) { Add-ReportLine $report "None." }
else { foreach ($line in $script:Skipped) { Add-ReportLine $report ("- " + $line) } }

Add-ReportLine $report ""
Add-ReportLine $report "## Key file contents"
Add-ReportLine $report ""
$keyCandidates = $script:Included | Where-Object {
    $priorityNames -contains [IO.Path]::GetFileName($_.Path).ToLowerInvariant()
}
foreach ($entry in $keyCandidates) {
    $sourcePath = Join-Path $stageDir $entry.Path
    Add-ReportLine $report ("### " + $entry.Path)
    Add-ReportLine $report ""
    $ext = [IO.Path]::GetExtension($entry.Path).TrimStart('.').ToLowerInvariant()
    Add-ReportLine $report ($fence + $ext)
    try { Add-ReportLine $report (Get-Content -LiteralPath $sourcePath -Raw -Encoding UTF8) }
    catch { Add-ReportLine $report ("[READ ERROR] " + $_.Exception.Message) }
    Add-ReportLine $report $fence
    Add-ReportLine $report ""
}

$reportPath = Join-Path $outDir "technician_source_report.md"
$report.ToString() | Set-Content -LiteralPath $reportPath -Encoding UTF8

$zipPath = Join-Path $outDir "technician_source_bundle.zip"
if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
Compress-Archive -Path (Join-Path $stageDir "*") -DestinationPath $zipPath -CompressionLevel Optimal

$summaryPath = Join-Path $outDir "README.txt"
@"
Radiophobia 3 / Seb's Pack source collection finished.

Upload these two files to the GitHub repository:
1. technician_source_report.md - readable inventory + key file contents
2. technician_source_bundle.zip - selected original text files, preserving folder paths

Collected files: $($script:Included.Count)
Collected source bytes: $script:TotalBytes
Skipped files: $($script:Skipped.Count)

No game files were changed. No executables, DLLs, saves, logs, credentials or binary assets were collected.
"@ | Set-Content -LiteralPath $summaryPath -Encoding UTF8

Write-Host ""
Write-Host "DONE. Files created:" -ForegroundColor Green
Write-Host $reportPath
Write-Host $zipPath
Write-Host $summaryPath
Write-Host ""
Write-Host "Upload technician_source_report.md and technician_source_bundle.zip to GitHub."
