<# Build the distributable single-EXE installer on Windows. #>
[CmdletBinding()]
param([switch] $SkipTests)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$msi = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.msi'
$exe = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.exe'
# Never reuse a stale installer after a failed build.
Remove-Item -LiteralPath $msi,$exe -Force -ErrorAction SilentlyContinue
if ($SkipTests) {
    & (Join-Path $PSScriptRoot 'Build.ps1') -Configuration Release -AcceptWixEula -SkipTests
} else {
    & (Join-Path $PSScriptRoot 'Build.ps1') -Configuration Release -AcceptWixEula
}
if (-not $?) { throw 'Base build failed.' }
if (-not (Test-Path -LiteralPath $msi)) { throw 'MSI build failed or installer missing; see WiX errors above.' }
$version = ([xml](Get-Content (Join-Path $PSScriptRoot 'Directory.Build.props'))).Project.PropertyGroup.Version
$bundle = Join-Path $PSScriptRoot 'installer\CDRipper.Bundle.wixproj'
& dotnet build $bundle -c Release -p:AcceptEula=wix7 "-p:ProductVersion=$version" "-p:MsiPath=$msi" -o (Join-Path $PSScriptRoot 'artifacts')
if ($LASTEXITCODE -ne 0) { throw "EXE bundle build failed (exit $LASTEXITCODE)." }
if (-not (Test-Path -LiteralPath $exe)) { throw 'Bundle build did not produce CD-Ripper-Setup.exe.' }
if ((Get-Item -LiteralPath $exe).Length -lt 1MB) { throw 'Installer EXE is unexpectedly small.' }
Write-Host "Single-file distributable ready: $exe" -ForegroundColor Green
