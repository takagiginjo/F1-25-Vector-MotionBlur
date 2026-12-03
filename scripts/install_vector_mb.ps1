param(
    [string]$GameRoot = "F:\SteamLibrary\steamapps\common\F1 25"
)

$ErrorActionPreference = 'Stop'
$addonId = 'custom.vector-motion-blur'
$sourceRoot = Split-Path -Parent $PSScriptRoot
$swoftyRoot = Join-Path $GameRoot 'swofty'
$assetsPath = Join-Path $swoftyRoot 'assets.json'
$settingsPath = Join-Path $swoftyRoot 'settings.json'
$postfxDir = Join-Path $swoftyRoot 'postfx'
$dxilSrc = Join-Path $sourceRoot 'postfx\vector_mb_00.dxil'
$dxilDst = Join-Path $postfxDir 'vector_mb_00.dxil'

if (!(Test-Path $assetsPath)) { throw "assets.json not found: $assetsPath" }
if (!(Test-Path $settingsPath)) { throw "settings.json not found: $settingsPath" }
if (!(Test-Path $dxilSrc)) { throw "Compiled DXIL not found. Run build_dxil.bat first: $dxilSrc" }

Copy-Item $assetsPath "$assetsPath.vector_mb_v0_1.bak" -Force
Copy-Item $settingsPath "$settingsPath.vector_mb_v0_1.bak" -Force
New-Item -ItemType Directory -Force -Path $postfxDir | Out-Null
Copy-Item $dxilSrc $dxilDst -Force

$assets = Get-Content $assetsPath -Raw | ConvertFrom-Json
if (-not $assets.postfx) { $assets | Add-Member -NotePropertyName postfx -NotePropertyValue @() }
if (-not $assets.postfx_textures) { $assets | Add-Member -NotePropertyName postfx_textures -NotePropertyValue @() }
$alreadyPass = $false
foreach ($p in $assets.postfx) {
    if ($p.shader -eq 'postfx/vector_mb_00.dxil' -or $p.addon_id -eq $addonId) { $alreadyPass = $true; break }
}
if (-not $alreadyPass) {
    $entry = [pscustomobject]@{
        shader   = 'postfx/vector_mb_00.dxil'
        name     = 'vector-mb-experimental'
        addon    = 'Vector Motion Blur Experimental'
        options  = @()
        budget_ms= 2.5
        addon_id = $addonId
        live     = @()
        inputs   = @('eaid://ego_package/dlss_motion_vectors.image','eaid://ego_package/dlss_linear_depth.image')
        output   = ''
        threads  = @(8,8)
        raw      = $false
    }
    $assets.postfx += $entry
}
$assets | ConvertTo-Json -Depth 100 | Set-Content $assetsPath -Encoding UTF8

$settings = Get-Content $settingsPath -Raw | ConvertFrom-Json
if (-not $settings.addons) { $settings | Add-Member -NotePropertyName addons -NotePropertyValue @() }
$alreadyAddon = $false
foreach ($a in $settings.addons) {
    if ($a.id -eq $addonId) { $alreadyAddon = $true; break }
}
if (-not $alreadyAddon) {
    $addon = [pscustomobject]@{
        id = $addonId
        name = 'Vector Motion Blur Experimental'
        version = '0.1.0'
        author = 'OpenAI / local test'
        description = 'Experimental Swofty post-processing pass for F1 25. Attempts to read the game''s DLSS motion vectors and apply a depth-aware vector motion blur before the HUD. Offline use only.'
        enabled = $true
        locked = $false
        folder = 'Graphics'
        dlls = @()
        enable_commands = @()
        options = @()
    }
    $settings.addons += $addon
}
$settings | ConvertTo-Json -Depth 100 | Set-Content $settingsPath -Encoding UTF8

Write-Host "Installed Vector Motion Blur Experimental v0.1"
Write-Host "Launch F1 25, then inspect loader.log for postfx loading / input-binding messages."
