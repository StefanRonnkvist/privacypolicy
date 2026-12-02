# Builds the release Android App Bundle. The build itself lives in
# scripts/build-release.ps1 so every target stamps the same policy date.
& (Join-Path $PSScriptRoot "..\scripts\build-release.ps1") -Target appbundle
exit $LASTEXITCODE
