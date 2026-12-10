<# Build a single EXE installer containing the self-contained application. #>
[CmdletBinding()]
param([switch] $SkipTests)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

# Use named PowerShell parameters. Passing an array of strings positionally
# causes -AcceptWixEula to bind to Build.ps1's Configuration parameter.
if ($SkipTests) {
    & (Join-Path $PSScriptRoot 'Build.ps1') -Configuration Release -AcceptWixEula -SkipTests
} else {
    & (Join-Path $PSScriptRoot 'Build.ps1') -Configuration Release -AcceptWixEula
}
if (-not $?) { throw 'Base build failed.' }

$msi = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.msi'
if (-not (Test-Path -LiteralPath $msi)) { throw 'Cannot create the single EXE: the MSI build failed or the installer is missing.' }
$version = ([xml](Get-Content (Join-Path $PSScriptRoot 'Directory.Build.props'))).Project.PropertyGroup.Version
$bundle = Join-Path $PSScriptRoot 'installer\CDRipper.Bundle.wixproj'
& dotnet build $bundle -c Release -p:AcceptEula=wix7 "-p:ProductVersion=$version" "-p:MsiPath=$msi" -o (Join-Path $PSScriptRoot 'artifacts')
if ($LASTEXITCODE -ne 0) { throw "EXE bundle build failed (exit $LASTEXITCODE)." }
$exe = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw 'Bundle build did not produce CD-Ripper-Setup.exe.' }
Write-Host "Single-file distributable ready: $exe" -ForegroundColor Green
