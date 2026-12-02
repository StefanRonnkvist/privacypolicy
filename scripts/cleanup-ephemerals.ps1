param(
  [switch]$RunPubGet
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'lib\BuildEnvironment.ps1')
. (Join-Path $PSScriptRoot 'lib\FileSystem.ps1')

$root = $script:ProjectRoot
Set-Location $root

$targets = @(
  'ios\Flutter\ephemeral\Packages',
  'macos\Flutter\ephemeral\Packages'
)

foreach ($target in $targets) {
  if (Test-Path $target) {
    Remove-PathRobust -Path $target
    Write-Host "Removed: $target"
  } else {
    Write-Host "Not found: $target"
  }
}

if ($RunPubGet) {
  Write-Host 'Running: flutter pub get'
  Invoke-Flutter -Arguments @('pub', 'get')
}
