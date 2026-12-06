param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('apk', 'appbundle', 'web', 'windows', 'msix', 'all')]
    [string]$Target = 'all'
)

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'lib\BuildEnvironment.ps1')
. (Join-Path $PSScriptRoot 'lib\FileSystem.ps1')

Add-BuildToolsToPath
Set-Location $script:ProjectRoot

# Every release stamps the policy's effective date with the build date and
# embeds the app's identity, on every platform, because the app is the same
# policy the hosted site publishes.
$appDefineArguments = New-AppDefineArguments
Write-Host "Policy effective date: $(Get-BuildDate)"

$buildFunctions = [ordered]@{
    apk       = { Invoke-Flutter -Arguments (@('build', 'apk', '--release') + $appDefineArguments) }
    appbundle = { Invoke-Flutter -Arguments (@('build', 'appbundle', '--release') + $appDefineArguments) }
    web       = { Invoke-Flutter -Arguments (@('build', 'web', '--release') + $appDefineArguments) }
    windows   = {
        # The Windows runner keeps a locked output folder; clear it up front.
        Reset-ProjectPaths -ProjectRoot $script:ProjectRoot -RelativePaths @('build\windows')
        Invoke-Flutter -Arguments (@('build', 'windows', '--release') + $appDefineArguments)
    }
    msix      = { Invoke-Flutter -Arguments @('run', 'msix:create', '--build-windows=false') }
}

if ($Target -ne 'all' -and -not $buildFunctions.Contains($Target)) {
    throw "Unknown build target: $Target"
}

$selected = if ($Target -eq 'all') { @($buildFunctions.Keys) } else { @($Target) }

foreach ($name in $selected) {
    Write-Host "Building $name..."
    & $buildFunctions[$name]
}

Write-Host "Finished: $($selected -join ', ')"
