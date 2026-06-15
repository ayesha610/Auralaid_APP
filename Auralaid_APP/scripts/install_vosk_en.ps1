param(
  [string]$ProjectRoot = ".",
  [string]$ModelUrl = "https://alphacephei.com/vosk/models/vosk-model-small-en-us-0.15.zip"
)

$ErrorActionPreference = "Stop"

Set-Location $ProjectRoot

$target = ".\assets\models\vosk_en"
$zipPath = ".\vosk-en.zip"
$tmpPath = ".\tmp_vosk_en"

Write-Host "Downloading Vosk EN model..."
Invoke-WebRequest -Uri $ModelUrl -OutFile $zipPath

Write-Host "Extracting model archive..."
if (Test-Path $tmpPath) { Remove-Item $tmpPath -Recurse -Force }
Expand-Archive -Path $zipPath -DestinationPath $tmpPath -Force

Write-Host "Detecting extracted model root..."
$modelRoot = Get-ChildItem $tmpPath -Recurse -Directory |
  Where-Object { Test-Path (Join-Path $_.FullName "conf\model.conf") } |
  Select-Object -First 1

if (-not $modelRoot) {
  throw "Could not find model root with conf\model.conf inside extracted archive."
}

Write-Host "Replacing assets/models/vosk_en..."
if (Test-Path $target) { Remove-Item $target -Recurse -Force }
New-Item -ItemType Directory -Path $target | Out-Null
Copy-Item (Join-Path $modelRoot.FullName "*") $target -Recurse -Force

$hasModelConf = Test-Path "$target\conf\model.conf"
$hasFinalMdl = Test-Path "$target\am\final.mdl"
$hasHclg = Test-Path "$target\graph\HCLG.fst"
$hasSplitGraph = (Test-Path "$target\graph\HCLr.fst") -and (Test-Path "$target\graph\Gr.fst")

Write-Host "Validation:"
Write-Host " - conf/model.conf: $hasModelConf"
Write-Host " - am/final.mdl:    $hasFinalMdl"
Write-Host " - graph/HCLG.fst:  $hasHclg"
Write-Host " - graph HCLr+Gr:   $hasSplitGraph"

if (-not $hasModelConf -or -not $hasFinalMdl -or (-not $hasHclg -and -not $hasSplitGraph)) {
  throw "Model copy incomplete. Archive may be wrong or extraction failed."
}

Write-Host "Cleaning temporary files..."
if (Test-Path $tmpPath) { Remove-Item $tmpPath -Recurse -Force }
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

Write-Host "Refreshing Flutter assets..."
flutter pub get

Write-Host "Done. Rebuild and test offline captions."
