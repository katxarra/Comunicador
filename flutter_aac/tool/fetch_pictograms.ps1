# Downloads ARASAAC pictograms used by the bundled boards.
#
#   powershell -ExecutionPolicy Bypass -File tool/fetch_pictograms.ps1
#   powershell -ExecutionPolicy Bypass -File tool/fetch_pictograms.ps1 -Force
#
# The slugs are the same values stored in buttons.icon_name, so a downloaded
# file automatically replaces the Material icon fallback in the app.
#
# ARASAAC symbols are (c) Gobierno de Aragon, licensed CC BY-NC-SA 4.0.
# See assets/pictograms/ATTRIBUTION.md - attribution must stay with the images.

[CmdletBinding()]
param(
  [switch]$Force,
  [string]$OutDir
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $OutDir) { $OutDir = Join-Path $scriptRoot '..\assets\pictograms' }

$manifestPath = Join-Path $scriptRoot 'pictograms.json'
$manifest = Get-Content -Raw -Encoding UTF8 $manifestPath | ConvertFrom-Json

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Find-PictogramId {
  param([string]$Term, [string]$Language)
  if ([string]::IsNullOrWhiteSpace($Term)) { return $null }
  $uri = 'https://api.arasaac.org/api/pictograms/{0}/search/{1}' -f $Language, [uri]::EscapeDataString($Term)
  try {
    $response = Invoke-RestMethod -Uri $uri -UseBasicParsing -TimeoutSec 30
  } catch {
    return $null
  }
  if ($null -eq $response) { return $null }
  $first = @($response)[0]
  if ($null -eq $first) { return $null }
  return [int]$first._id
}

$downloaded = 0
$skipped = 0
$missing = New-Object System.Collections.Generic.List[string]

foreach ($section in $manifest.PSObject.Properties) {
  if ($section.Name -like '_*') { continue }
  foreach ($entry in $section.Value.PSObject.Properties) {
    $slug = $entry.Name
    $terms = @($entry.Value)
    $target = Join-Path $OutDir "$slug.png"

    if ((Test-Path $target) -and -not $Force) {
      $skipped++
      continue
    }

    $id = Find-PictogramId -Term $terms[0] -Language 'es'
    if ($null -eq $id -and $terms.Count -gt 1) {
      $id = Find-PictogramId -Term $terms[1] -Language 'en'
    }
    if ($null -eq $id) {
      $missing.Add("$slug ($($terms[0]))")
      continue
    }

    $imageUri = "https://static.arasaac.org/pictograms/$id/$($id)_300.png"
    try {
      Invoke-WebRequest -Uri $imageUri -OutFile $target -UseBasicParsing -TimeoutSec 30
      $downloaded++
      Write-Host ("  ok  {0,-22} <- {1} ({2})" -f $slug, $id, $terms[0])
    } catch {
      $missing.Add("$slug (download failed: $($_.Exception.Message))")
    }
  }
}

Write-Host ''
Write-Host "Downloaded: $downloaded   already present: $skipped   missing: $($missing.Count)"
if ($missing.Count -gt 0) {
  Write-Host 'These slugs keep their Material icon fallback:'
  $missing | ForEach-Object { Write-Host "  - $_" }
}

# Regenerate the Dart manifest so the app knows which slugs have a bundled image.
$dartFile = Join-Path $scriptRoot '..\lib\core\assets\pictogram_assets.dart'
$slugs = Get-ChildItem -Path $OutDir -Filter *.png | Sort-Object Name | ForEach-Object { $_.BaseName }
$builder = New-Object System.Text.StringBuilder
[void]$builder.AppendLine('// GENERATED FILE - do not edit by hand.')
[void]$builder.AppendLine('// Regenerate with: powershell -ExecutionPolicy Bypass -File tool/fetch_pictograms.ps1')
[void]$builder.AppendLine('')
[void]$builder.AppendLine('/// Slugs that have a bundled ARASAAC image in assets/pictograms/.')
[void]$builder.AppendLine('const Set<String> pictogramSlugs = <String>{')
foreach ($slug in $slugs) { [void]$builder.AppendLine("  '$slug',") }
[void]$builder.AppendLine('};')
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dartFile) | Out-Null
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($dartFile, $builder.ToString(), $utf8NoBom)
Write-Host "Wrote $($slugs.Count) slugs to lib/core/assets/pictogram_assets.dart"
