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
  [string]$OutDir,
  # Rendered size of every symbol. Tiles top out around 160 dp, so 384 px covers
  # a 2.4x density screen with headroom, at half the weight of a 512 px asset.
  [int]$Size = 384,
  # Subject fills this fraction of the frame. SymbolStix-style symbols read as
  # one family because the subject always occupies the same share of the tile.
  # 0.92 leaves only a hairline of breathing room: the tile provides the padding.
  [double]$Fill = 0.98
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

# Every symbol is placed on the same white square canvas, scaled so the subject
# fills $Fill of the frame and centred. This is what makes a board of ARASAAC
# symbols read as one set: identical aspect, identical optical size, no crop
# surprises, and no dependence on how tightly ARASAAC cropped the original.
function Save-TileImage {
  param(
    [Parameter(Mandatory = $true)][string]$SourcePath,
    [Parameter(Mandatory = $true)][string]$TargetPath,
    [int]$CanvasSize = 384,
    [double]$SubjectFill = 0.8
  )

  Add-Type -AssemblyName System.Drawing
  $source = [System.Drawing.Image]::FromFile($SourcePath)
  try {
    $canvas = New-Object System.Drawing.Bitmap($CanvasSize, $CanvasSize)
    try {
      $graphics = [System.Drawing.Graphics]::FromImage($canvas)
      try {
        # Transparent, not white: the symbol sits on the pastel tile fill, so a
        # white canvas would draw a bright box around every picture — the single
        # most "clip-art" looking detail on the board.
        $graphics.Clear([System.Drawing.Color]::Transparent)
        $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceOver
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $target = $CanvasSize * $SubjectFill
        $scale = [Math]::Min($target / $source.Width, $target / $source.Height)
        $width = [int][Math]::Round($source.Width * $scale)
        $height = [int][Math]::Round($source.Height * $scale)
        $x = [int][Math]::Round(($CanvasSize - $width) / 2)
        $y = [int][Math]::Round(($CanvasSize - $height) / 2)
        $graphics.DrawImage($source, $x, $y, $width, $height)
      } finally {
        $graphics.Dispose()
      }
      $canvas.Save($TargetPath, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
      $canvas.Dispose()
    }
  } finally {
    $source.Dispose()
  }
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

    $imageUri = "https://static.arasaac.org/pictograms/$id/$($id)_500.png"
    $temp = "$target.tmp"
    try {
      Invoke-WebRequest -Uri $imageUri -OutFile $temp -UseBasicParsing -TimeoutSec 30
      try {
        Save-TileImage -SourcePath $temp -TargetPath $target -CanvasSize $Size -SubjectFill $Fill
      } catch {
        # If image processing is unavailable, ship the raw ARASAAC PNG rather
        # than losing the symbol entirely.
        Move-Item -LiteralPath $temp -Destination $target -Force
      }
      Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
      $downloaded++
      Write-Host ("  ok  {0,-22} <- {1} ({2})" -f $slug, $id, $terms[0])
    } catch {
      Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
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
