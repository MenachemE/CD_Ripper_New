<# Builds one distributable Windows EXE that embeds the full self-contained app and FLAC encoder inside an MSI. Requires Windows and .NET 10 SDK. #>
[CmdletBinding()]
param([switch] $SkipTests)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$buildArgs = @('-AcceptWixEula')
if ($SkipTests) { $buildArgs += '-SkipTests' }
& "$PSScriptRoot\Build.ps1" @buildArgs
if ($LASTEXITCODE -ne 0) { throw "Base build failed (exit $LASTEXITCODE)." }
$msi = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.msi'
if (-not (Test-Path $msi)) { throw 'Cannot create the single EXE: the MSI build failed or the installer is missing.' }
$version = ([xml](Get-Content (Join-Path $PSScriptRoot 'Directory.Build.props'))).Project.PropertyGroup.Version
$bundle = Join-Path $PSScriptRoot 'installer\CDRipper.Bundle.wixproj'
& dotnet build $bundle -c Release -p:AcceptEula=wix7 "-p:ProductVersion=$version" "-p:MsiPath=$msi" -o (Join-Path $PSScriptRoot 'artifacts')
if ($LASTEXITCODE -ne 0) { throw "EXE bundle build failed (exit $LASTEXITCODE)." }
$exe = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.exe'
if (-not (Test-Path $exe)) { throw 'Bundle build did not produce CD-Ripper-Setup.exe.' }
Write-Host "Single-file distributable ready: $exe" -ForegroundColor Green
