param(
    [switch]$OpenReport
)

# Audits this app's user-facing documentation against the app itself:
#   store_listing/short-description.txt
#   store_listing/full-description.txt
#   assets/privacy_text.txt (the policy text bundled in the app)
#   assets/appdata.csv (the bundled project directory)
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
# The policy text is bundled as tagged text; validate its section titles directly.
$policy = Get-DocText 'assets\privacy_text.txt'
$projectsCsv = Get-DocText 'assets\appdata.csv'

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

# Exclude the document heading; the remaining title tags name policy sections.
$policySections = [regex]::Matches($policy, '(?is)<title>(.*?)</title>') |
    ForEach-Object { $_.Groups[1].Value.Trim() } |
    Where-Object { $_ -ne 'Privacy Policy and Warranty' }

if (-not $policySections) { throw 'Could not read any policy section titles from assets\privacy_text.txt' }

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

# --- 2. The store listing fits Google Play's field limits --------------------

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

# --- 5. Bundled project data and documentation stay aligned -------------------

$projectRows = @($projectsCsv -split "`r?`n" | Where-Object { $_.Trim() } )
$hasProjectHeader = $projectRows.Count -ge 1 -and
    $projectRows[0] -match '(?i)^\s*developer\s*,\s*app_name\s*,\s*package_name\s*,\s*build_date\s*$'
$hasProjectData = $projectRows.Count -gt 1
Add-Check -name 'Bundled project CSV contains the expected header and records' `
    -passed ($hasProjectHeader -and $hasProjectData) `
    -detail "$($projectRows.Count) non-empty rows; expected header plus at least one project"

Add-Check -name 'README documents bundled project data and Help tab' `
    -passed ($readme -match 'assets/appdata\.csv' -and $readme -match 'Help tab') `
    -detail 'README should describe the CSV source and Help tab'

# --- 6. The README names the version and the store listing -------------------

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
