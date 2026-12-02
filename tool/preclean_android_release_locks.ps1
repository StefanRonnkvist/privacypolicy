$ErrorActionPreference = "SilentlyContinue"

. (Join-Path $PSScriptRoot "..\scripts\lib\BuildEnvironment.ps1")
. (Join-Path $PSScriptRoot "..\scripts\lib\FileSystem.ps1")

$projectRoot = $script:ProjectRoot
$projectName = Split-Path -Leaf $projectRoot
$safeProjectName = ($projectName -replace '[^A-Za-z0-9._-]', '_')
if ([string]::IsNullOrWhiteSpace($safeProjectName)) {
    $safeProjectName = 'app'
}

Stop-BuildProcesses

Remove-PathRobust "build\app\outputs\bundle\release"
Remove-PathRobust "build\app\outputs\flutter-apk"
Remove-PathRobust "build\app\outputs\apk\release"
Remove-PathRobust "build\app\intermediates"
Remove-PathRobust "windows\flutter\ephemeral\.plugin_symlinks"

Remove-PathRobust ".android_build\app\outputs\bundle\release"
Remove-PathRobust ".android_build\app\outputs\flutter-apk"
Remove-PathRobust ".android_build\app\outputs\apk\release"
Remove-PathRobust ".android_build\app\intermediates"

$androidBuildRoot = Join-Path $env:LOCALAPPDATA "Temp\$safeProjectName`_android_build"
Remove-PathRobust (Join-Path $androidBuildRoot "app\outputs\bundle\release")
Remove-PathRobust (Join-Path $androidBuildRoot "app\outputs\flutter-apk")
Remove-PathRobust (Join-Path $androidBuildRoot "app\outputs\apk\release")
Remove-PathRobust (Join-Path $androidBuildRoot "app\intermediates")
