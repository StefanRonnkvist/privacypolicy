param(
    [switch]$OpenReport
)

# Audits this app's user-facing documentation against the app itself:
#   store_listing/short-description.txt
#   store_listing/full-description.txt
#   lib/privacy_kit.dart   (the in-app policy and Help content)
#   README.md
#
# Facts are read out of the source so the docs cannot quietly drift from the
# app. Every check writes a PASS or SKIP line; the script exits 1 if any check
# FAILED, so it can gate a build.

$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'lib\BuildEnvironment.ps1')
$root = $script:ProjectRoot

function Get-RequiredFile([string]$relative) {
    $path = Join-Path $root $relative
    if (-not (Test-Path $path)) {
        throw "$relative was not found at $path"
    }
    return $path
}

function Get-DocText([string]$relative) {
    return (Get-Content -Path (Get-RequiredFile $relative) -Raw)
}

$pubspec = Get-DocText 'pubspec.yaml'
$readme = Get-DocText 'README.md'
$short = Get-DocText 'store_listing\short-description.txt'
$full = Get-DocText 'store_listing\full-description.txt'
# The privacy feature now lives in one portable file, lib/privacy_kit.dart. The
# policy body and the Help guidance are separate const lists in it, so each is
# sliced out before its section titles are read; otherwise both regexes would
# match every title in the file.
$privacyKit = Get-DocText 'lib\privacy_kit.dart'

function Get-DeclaredBlock([string]$source, [string]$declaration) {
    $start = $source.IndexOf($declaration)
    if ($start -lt 0) { throw "Could not find $declaration in lib\privacy_kit.dart" }
    # The block ends at the first `];` that closes the declaration.
    $end = $source.IndexOf('];', $start)
    if ($end -lt 0) { throw "Could not find the end of $declaration" }
    return $source.Substring($start, $end - $start)
}

$policy = Get-DeclaredBlock $privacyKit 'const privacyPolicySections'
$help = Get-DeclaredBlock $privacyKit 'const privacyHelpSections'

$failures = New-Object System.Collections.Generic.List[string]
$checks = New-Object System.Collections.Generic.List[string]

function Add-Check([string]$name, [bool]$passed, [string]$detail) {
    $status = if ($passed) { 'PASS' } else { 'FAIL' }
    $checks.Add("[$status] $name -- $detail")
    if (-not $passed) {
        $failures.Add("$name -- $detail")
    }
}

# --- The app's own facts, read from source -----------------------------------

if ($pubspec -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+)\s*$') {
    $appVersion = $Matches[1]
} else {
    throw 'Could not read the version from pubspec.yaml'
}

# The policy sections are the PrivacySection titles declared in the policy tab.
$policySections = [regex]::Matches($policy, "(?m)^\s*title:\s*'(?<title>[^']+)',") |
    ForEach-Object { $_.Groups['title'].Value }

# The Help tab sections are the titles declared in privacyHelpSections.
$helpSections = [regex]::Matches($help, "(?m)^\s*title:\s*'(?<title>[^']+)',") |
    ForEach-Object { $_.Groups['title'].Value }

if (-not $policySections) { throw 'Could not read any section titles from privacyPolicySections' }
if (-not $helpSections) { throw 'Could not read any section titles from privacyHelpSections' }

# --- 1. The policy carries its core sections ---------------------------------

$requiredSections = @(
    'Information Collection',
    'Data Storage',
    'How Information Is Used',
    'Information Sharing',
    'Third-Party Services',
    'Warranty Disclaimer',
    'Policy Changes'
)
$missingSections = @($requiredSections | Where-Object { $policySections -notcontains $_ })
$sectionDetail = if ($missingSections.Count -eq 0) {
    "$($policySections.Count) sections, including all $($requiredSections.Count) core sections"
} else {
    "missing: $($missingSections -join ', ')"
}
Add-Check -name 'Policy carries every core section' -passed ($missingSections.Count -eq 0) -detail $sectionDetail

# --- 2. The Help tab explains what the policy does ---------------------------

Add-Check -name 'Help tab has guidance sections' -passed ($helpSections.Count -ge 4) -detail (
    "$($helpSections.Count) sections: $($helpSections -join '; ')"
)

# --- 3. The store listing is within Google Play's field limits ---------------

$shortText = $short.Trim()
$fullText = $full.Trim()
Add-Check -name 'Short description fits Google Play' `
    -passed ($shortText.Length -gt 0 -and $shortText.Length -le 80) `
    -detail "$($shortText.Length) of 80 characters used"
Add-Check -name 'Full description is present' `
    -passed ($fullText.Length -gt 0) `
    -detail "$($fullText.Length) characters"

# --- 4. The store listing does not contradict the policy ---------------------

# The policy states that no third-party services are used. A store description
# that advertises analytics, ads, or tracking would contradict it.
$contradictions = @('analytics', 'advertising', 'tracks you', 'tracking')
$foundContradictions = @($contradictions | Where-Object { $fullText -match [regex]::Escape($_) })
Add-Check -name 'Store listing agrees with the no-third-party policy' `
    -passed ($foundContradictions.Count -eq 0) `
    -detail $(if ($foundContradictions.Count -eq 0) {
        'no analytics or tracking claims in the description'
    } else {
        "mentions: $($foundContradictions -join ', ')"
    })

# --- 5. The README names the version and the store listing -------------------

Add-Check -name 'README points at the store listing copy' -passed ($readme -match 'store_listing/') `
    -detail 'README should name the store_listing/ folder'
Add-Check -name 'README names the app version' -passed ($readme -match [regex]::Escape($appVersion)) `
    -detail "README should mention pubspec version $appVersion"

# --- Report ------------------------------------------------------------------

$reportPath = Join-Path $root 'build\docs-audit.txt'
$reportDirectory = Split-Path -Parent $reportPath
if (-not (Test-Path $reportDirectory)) {
    New-Item -ItemType Directory -Path $reportDirectory -Force | Out-Null
}
$report = @(
    "Privacy Policy documentation audit"
    "Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    "App version: $appVersion"
    ''
) + $checks
Set-Content -Path $reportPath -Value $report

$checks | ForEach-Object { Write-Host $_ }
Write-Host ''
Write-Host "Report written to $reportPath"

if ($OpenReport) {
    Start-Process notepad.exe -ArgumentList $reportPath
}

if ($failures.Count -gt 0) {
    Write-Host ''
    Write-Host "Documentation is out of step with the app in $($failures.Count) place(s):" -ForegroundColor Yellow
    $failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
    exit 1
}

Write-Host 'Documentation matches the app.' -ForegroundColor Green
