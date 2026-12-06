 # Shared build configuration for the scripts in this folder.
# Dot-source it:  . (Join-Path $PSScriptRoot 'lib\BuildEnvironment.ps1')

$script:ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

# Flutter and Git are not always on PATH (run_app.cmd has always had to add
# them by hand), so resolve them once here rather than in every script.
function Resolve-ToolDirectory {
    param([string]$Candidate, [string]$ProbeFile)

    if ([string]::IsNullOrWhiteSpace($Candidate)) { return $null }
    if (Test-Path (Join-Path $Candidate $ProbeFile)) { return $Candidate }
    return $null
}

function Add-BuildToolsToPath {
    $flutterBin = Resolve-ToolDirectory -Candidate 'C:\flutter\bin' -ProbeFile 'flutter.bat'
    $gitCmd = Resolve-ToolDirectory -Candidate 'C:\Program Files\Git\cmd' -ProbeFile 'git.exe'

    $extra = @($flutterBin, $gitCmd) | Where-Object { $_ }
    if ($extra.Count -gt 0) {
        $env:Path = ($extra -join ';') + ';' + $env:Path
    }
}

<#  The policy's effective date is stamped into the app at compile time with
    --dart-define=BUILD_DATE=MM/dd/yyyy, matching the hosted site, which
    revises the date whenever a build is deployed. #>
function Get-BuildDate {
    return Get-Date -Format 'MM/dd/yyyy'
}

function New-BuildDateArgument {
    return "--dart-define=BUILD_DATE=$(Get-BuildDate)"
}

<#  Reads the app's own identity. The display name and developer come from the
    `app_info` block in pubspec.yaml; the package name is read from the Android
    applicationId, which is the identifier the app is actually installed under.
    Falls back to the same defaults as lib/privacy_kit.dart when a value is missing. #>
function Get-AppInfo {
    $info = @{
        DisplayName = 'Privacy Policy'
        Developer   = 'Stefan Ronnkvist'
        PackageName = 'com.stefanronnkvist.privacypolicy'
    }

    $pubspecPath = Join-Path $script:ProjectRoot 'pubspec.yaml'
    if (Test-Path $pubspecPath) {
        $inAppInfo = $false
        foreach ($line in Get-Content -Path $pubspecPath) {
            if ($line -match '^app_info:\s*$') { $inAppInfo = $true; continue }
            if ($inAppInfo -and $line -match '^\S') { $inAppInfo = $false }
            if (-not $inAppInfo) { continue }

            if ($line -match '^\s+display_name:\s*(.+?)\s*$') { $info.DisplayName = $Matches[1].Trim('"', "'") }
            elseif ($line -match '^\s+developer:\s*(.+?)\s*$') { $info.Developer = $Matches[1].Trim('"', "'") }
            elseif ($line -match '^\s+package_name:\s*(.+?)\s*$') { $info.PackageName = $Matches[1].Trim('"', "'") }
        }
    }

    $gradlePath = Join-Path $script:ProjectRoot 'android\app\build.gradle.kts'
    if (Test-Path $gradlePath) {
        $applicationId = Select-String -Path $gradlePath -Pattern 'applicationId\s*=\s*"([^"]+)"' |
            Select-Object -First 1
        if ($applicationId) { $info.PackageName = $applicationId.Matches[0].Groups[1].Value }
    }

    return $info
}

<#  The compile-time defines every build passes: the policy build date plus the
    app identity the Help tab displays. #>
function New-AppDefineArguments {
    $info = Get-AppInfo
    return @(
        (New-BuildDateArgument)
        "--dart-define=APP_NAME=$($info.DisplayName)"
        "--dart-define=PACKAGE_NAME=$($info.PackageName)"
        "--dart-define=DEVELOPER=$($info.Developer)"
    )
}

<#  Runs flutter from the project root. Returns nothing on success and throws
    on a non-zero exit code, so callers cannot miss a failed build. #>
function Invoke-Flutter {
    param([Parameter(Mandatory = $true)][string[]]$Arguments)

    Push-Location $script:ProjectRoot
    try {
        & flutter @Arguments
        if ($LASTEXITCODE -ne 0) {
            throw "flutter $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
        }
    }
    finally {
        Pop-Location
    }
}

<#  Returns the first candidate path that exists, or $null. Flutter redirects
    Android output to .android_build depending on the machine, so callers must
    check several locations. #>
function Resolve-ExistingPath {
    param([Parameter(Mandatory = $true)][string[]]$Candidates)

    foreach ($candidate in $Candidates) {
        if (Test-Path $candidate) { return $candidate }
    }

    return $null
}

<#  Copies a build artifact to its canonical name, optionally under a versioned
    alias, and returns both items. #>
function Copy-ArtifactWithAliases {
    param(
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][string]$TargetDirectory,
        [Parameter(Mandatory = $true)][string]$CanonicalName,
        [string]$VersionedName
    )

    New-Item -ItemType Directory -Path $TargetDirectory -Force | Out-Null

    $canonicalPath = Join-Path $TargetDirectory $CanonicalName
    Copy-Item -Path $SourcePath -Destination $canonicalPath -Force

    $versionedItem = $null
    if (-not [string]::IsNullOrWhiteSpace($VersionedName)) {
        $versionedPath = Join-Path $TargetDirectory $VersionedName
        Copy-Item -Path $SourcePath -Destination $versionedPath -Force
        $versionedItem = Get-Item $versionedPath
    }

    return @{
        Canonical = Get-Item $canonicalPath
        Versioned = $versionedItem
    }
}
