# Shared file-system helpers for the clean-up and build scripts.

<#  Removes a file or folder, clearing the read-only bit first and retrying,
    because Gradle and the Flutter tool hold handles open just long enough to
    make a single Remove-Item fail. Falls back to rmdir, which can delete some
    paths PowerShell cannot. #>
function Remove-PathRobust {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [int]$MaxAttempts = 5
    )

    if (-not (Test-Path $Path)) { return }

    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        if (Test-Path $Path) {
            attrib -R "$Path\*" /S /D 2>$null
        }

        try {
            Remove-Item -Recurse -Force $Path -ErrorAction Stop
        }
        catch {
            cmd /c "rmdir /s /q \"$Path\"" | Out-Null
        }

        if (-not (Test-Path $Path)) { return }

        Start-Sleep -Milliseconds (250 * $attempt)
    }

    Write-Warning "Failed to fully remove path after retries: $Path"
}

<#  Stops the processes that keep build outputs locked. #>
function Stop-BuildProcesses {
    Get-Process aapt2, dart, flutter, java, javaw, gradle, kotlin, adb -ErrorAction SilentlyContinue |
        Stop-Process -Force -ErrorAction SilentlyContinue
}

<#  Removes the given paths relative to the project root, reporting each one. #>
function Reset-ProjectPaths {
    param(
        [Parameter(Mandatory = $true)][string]$ProjectRoot,
        [Parameter(Mandatory = $true)][string[]]$RelativePaths
    )

    Push-Location $ProjectRoot
    try {
        foreach ($path in $RelativePaths) {
            if (Test-Path $path) {
                Remove-PathRobust -Path $path
                Write-Host "Reset: $path"
            }
        }
    }
    finally {
        Pop-Location
    }
}
