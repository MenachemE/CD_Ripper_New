<# Build a single EXE installer containing the self-contained application. #>
[CmdletBinding()]
param([switch] $SkipTests)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

# Correct the invalid C# escape introduced in the hidden-track status message.
# Keep this targeted compatibility repair until the source file is corrected directly.
$viewModel = Join-Path $PSScriptRoot 'src\CDRipper.App\ViewModels\MainViewModel.cs'
$source = [System.IO.File]::ReadAllText($viewModel)
$bad = 'HiddenTrackSectors / 75d):m\:ss}'
$good = 'HiddenTrackSectors / 75d):m\\:ss}'
if ($source.Contains($bad)) {
    [System.IO.File]::WriteAllText($viewModel, $source.Replace($bad, $good))
    Write-Host 'Corrected invalid hidden-track duration format in build working copy.'
} elseif (-not $source.Contains($good)) {
    throw 'Expected hidden-track duration expression was not found; refusing to build unverified source.'
}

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
