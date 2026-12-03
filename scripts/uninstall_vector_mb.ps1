param(
    [string]$GameRoot = "F:\SteamLibrary\steamapps\common\F1 25"
)

$ErrorActionPreference = 'Stop'
$addonId = 'custom.vector-motion-blur'
$swoftyRoot = Join-Path $GameRoot 'swofty'
$assetsPath = Join-Path $swoftyRoot 'assets.json'
$settingsPath = Join-Path $swoftyRoot 'settings.json'
$dxilDst = Join-Path $swoftyRoot 'postfx\vector_mb_00.dxil'

if (Test-Path "$assetsPath.vector_mb_v0_1.bak") {
    Copy-Item "$assetsPath.vector_mb_v0_1.bak" $assetsPath -Force
} elseif (Test-Path $assetsPath) {
    $assets = Get-Content $assetsPath -Raw | ConvertFrom-Json
    $assets.postfx = @($assets.postfx | Where-Object { $_.shader -ne 'postfx/vector_mb_00.dxil' -and $_.addon_id -ne $addonId })
    $assets | ConvertTo-Json -Depth 100 | Set-Content $assetsPath -Encoding UTF8
}

if (Test-Path "$settingsPath.vector_mb_v0_1.bak") {
    Copy-Item "$settingsPath.vector_mb_v0_1.bak" $settingsPath -Force
} elseif (Test-Path $settingsPath) {
    $settings = Get-Content $settingsPath -Raw | ConvertFrom-Json
    $settings.addons = @($settings.addons | Where-Object { $_.id -ne $addonId })
    $settings | ConvertTo-Json -Depth 100 | Set-Content $settingsPath -Encoding UTF8
}

if (Test-Path $dxilDst) { Remove-Item $dxilDst -Force }
Write-Host "Uninstalled Vector Motion Blur Experimental v0.1"
