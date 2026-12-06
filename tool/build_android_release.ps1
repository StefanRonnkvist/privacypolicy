param(
    [string]$AndroidSdkRoot = "",
    [string]$JavaHome = "C:\Program Files\Android\openjdk\jdk-21.0.8",
    [switch]$SkipAab,
    [switch]$SkipApk
)

$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "..\scripts\lib\BuildEnvironment.ps1")
. (Join-Path $PSScriptRoot "..\scripts\lib\FileSystem.ps1")

$ProjectRoot = $script:ProjectRoot

function Get-ProjectBuildName {
    param([Parameter(Mandatory = $true)][string]$ProjectRoot)

    $projectName = Split-Path -Leaf $ProjectRoot
    if ([string]::IsNullOrWhiteSpace($projectName)) { return 'app' }

    $safeName = $projectName -replace '[^A-Za-z0-9._-]', '_'
    if ([string]::IsNullOrWhiteSpace($safeName)) { return 'app' }

    return $safeName
}

function Resolve-AndroidBuildRoot {
    param([Parameter(Mandatory = $true)][string]$ProjectRoot)

    $projectBuildRoot = Join-Path $ProjectRoot ".android_build"
    if (Test-Path $projectBuildRoot) { return $projectBuildRoot }

    $localAppData = [Environment]::GetEnvironmentVariable('LOCALAPPDATA')
    if (-not [string]::IsNullOrWhiteSpace($localAppData)) {
        $buildName = Get-ProjectBuildName -ProjectRoot $ProjectRoot
        return Join-Path $localAppData "Temp\$buildName`_android_build"
    }

    return $projectBuildRoot
}

function Resolve-AndroidSdkRoot {
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [string]$PreferredPath
    )

    if (-not [string]::IsNullOrWhiteSpace($PreferredPath) -and (Test-Path $PreferredPath)) {
        return $PreferredPath
    }

    $localPropertiesPath = Join-Path $ProjectRoot "android\local.properties"
    if (Test-Path $localPropertiesPath) {
        $sdkLine = Select-String -Path $localPropertiesPath -Pattern '^\s*sdk\.dir\s*=\s*(.+?)\s*$' | Select-Object -First 1
        if ($sdkLine) {
            $rawPath = $sdkLine.Matches[0].Groups[1].Value.Trim()
            $decodedPath = ($rawPath -replace '\\\\', '\')
            if (Test-Path $decodedPath) { return $decodedPath }
        }
    }

    foreach ($candidate in @(
            [Environment]::GetEnvironmentVariable('ANDROID_SDK_ROOT'),
            [Environment]::GetEnvironmentVariable('ANDROID_HOME')
        )) {
        if (-not [string]::IsNullOrWhiteSpace($candidate) -and (Test-Path $candidate)) {
            return $candidate
        }
    }

    $localAppData = [Environment]::GetEnvironmentVariable('LOCALAPPDATA')
    if (-not [string]::IsNullOrWhiteSpace($localAppData)) {
        $commonDefault = Join-Path $localAppData 'Android\sdk'
        if (Test-Path $commonDefault) { return $commonDefault }
    }

    return $PreferredPath
}

function Resolve-JavaHome {
    param([string]$PreferredPath)

    if (-not [string]::IsNullOrWhiteSpace($PreferredPath) -and (Test-Path $PreferredPath)) {
        return $PreferredPath
    }

    $envJavaHome = [Environment]::GetEnvironmentVariable('JAVA_HOME')
    if (-not [string]::IsNullOrWhiteSpace($envJavaHome) -and (Test-Path $envJavaHome)) {
        return $envJavaHome
    }

    $programFiles = [Environment]::GetEnvironmentVariable('ProgramFiles')
    if (-not [string]::IsNullOrWhiteSpace($programFiles)) {
        foreach ($candidate in @(
                (Join-Path $programFiles 'Android\Android Studio\jbr'),
                (Join-Path $programFiles 'Android\Android Studio\jre'),
                (Join-Path $programFiles 'Android\openjdk\jdk-21.0.8'),
                (Join-Path $programFiles 'Android\openjdk\jdk-17.0.8')
            )) {
            if (Test-Path $candidate) { return $candidate }
        }

        $openJdkBase = Join-Path $programFiles 'Android\openjdk'
        if (Test-Path $openJdkBase) {
            $jdkDirectory = Get-ChildItem -Path $openJdkBase -Directory -ErrorAction SilentlyContinue |
                Sort-Object Name -Descending |
                Select-Object -First 1
            if ($jdkDirectory -and (Test-Path $jdkDirectory.FullName)) {
                return $jdkDirectory.FullName
            }
        }
    }

    return $PreferredPath
}

function Assert-PathExists {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Description
    )

    if (-not (Test-Path $Path)) { throw "$Description not found: $Path" }
}

<#  Builds one Android artifact, then copies it to build\app\outputs under its
    canonical name. Flutter may redirect output to the Android build root, and
    may report a non-zero exit after still producing the file, so the artifacts
    are located after the fact rather than trusted from the exit code alone. #>
function Invoke-AndroidBuild {
    param(
        [Parameter(Mandatory = $true)][string]$SubCommand,
        [Parameter(Mandatory = $true)][string]$ArtifactName,
        [Parameter(Mandatory = $true)][string[]]$OutputRelativePaths,
        [Parameter(Mandatory = $true)][string]$TargetOutputRelative
    )

    Write-Host "Building release $SubCommand..."
    Invoke-Flutter -Arguments (@('build', $SubCommand, '--release') + (New-AppDefineArguments))

    $candidates = @(
        $OutputRelativePaths | ForEach-Object {
            Join-Path $androidBuildRoot (Join-Path $_ $ArtifactName)
            Join-Path $ProjectRoot (Join-Path $_ $ArtifactName)
        }
    )
    $source = Resolve-ExistingPath -Candidates $candidates
    if (-not $source) {
        throw "Release $ArtifactName was not found in expected output folders."
    }

    $copied = Copy-ArtifactWithAliases `
        -SourcePath $source `
        -TargetDirectory (Join-Path $ProjectRoot $TargetOutputRelative) `
        -CanonicalName $ArtifactName

    $sizeMb = [math]::Round($copied.Canonical.Length / 1MB, 2)
    Write-Host "$ArtifactName source: $source"
    Write-Host "$ArtifactName canonical copy: $($copied.Canonical.FullName) ($sizeMb MB)"
}

Write-Host "Project root: $ProjectRoot"
Write-Host "Policy effective date: $(Get-BuildDate)"

$AndroidSdkRoot = Resolve-AndroidSdkRoot -ProjectRoot $ProjectRoot -PreferredPath $AndroidSdkRoot
$JavaHome = Resolve-JavaHome -PreferredPath $JavaHome

Write-Host "Android SDK: $AndroidSdkRoot"
Write-Host "JAVA_HOME: $JavaHome"

Assert-PathExists -Path $ProjectRoot -Description "Project root"
Assert-PathExists -Path $AndroidSdkRoot -Description "Android SDK root"
Assert-PathExists -Path $JavaHome -Description "Java home"
Assert-PathExists -Path (Join-Path $ProjectRoot "pubspec.yaml") -Description "pubspec.yaml"

$env:ANDROID_HOME = $AndroidSdkRoot
$env:ANDROID_SDK_ROOT = $AndroidSdkRoot
$env:JAVA_HOME = $JavaHome
$env:Path = "$JavaHome\bin;$AndroidSdkRoot\cmdline-tools\latest\bin;$AndroidSdkRoot\platform-tools;" + $env:Path

$androidBuildRoot = Resolve-AndroidBuildRoot -ProjectRoot $ProjectRoot
Write-Host "Resolved Android build root: $androidBuildRoot"

# Clear the intermediates this project's build has historically needed cleared
# before an Android release, then refresh packages.
Write-Host "Running Android prebuild cleanup..."
Stop-BuildProcesses
foreach ($intermediates in @(
        (Join-Path $ProjectRoot 'build\app\intermediates'),
        (Join-Path $androidBuildRoot 'app\intermediates'),
        (Join-Path $ProjectRoot 'build\app\outputs\apk\release'),
        (Join-Path $androidBuildRoot 'app\outputs\apk\release')
    )) {
    Remove-PathRobust -Path $intermediates
}
Invoke-Flutter -Arguments @('pub', 'get')

$targets = @()
if (-not $SkipAab) {
    $targets += @{
        SubCommand           = 'appbundle'
        ArtifactName         = 'app-release.aab'
        OutputRelativePaths  = @('app\outputs\bundle\release')
        TargetOutputRelative = 'build\app\outputs\bundle\release'
    }
}
if (-not $SkipApk) {
    $targets += @{
        SubCommand           = 'apk'
        ArtifactName         = 'app-release.apk'
        OutputRelativePaths  = @('app\outputs\flutter-apk', 'app\outputs\apk\release')
        TargetOutputRelative = 'build\app\outputs\flutter-apk'
    }
}

foreach ($target in $targets) {
    Invoke-AndroidBuild @target
}

Write-Host "Android release build finished successfully."
