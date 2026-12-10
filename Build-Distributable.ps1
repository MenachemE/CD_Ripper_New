<# Build the distributable single-EXE installer on Windows. #>
[CmdletBinding()]
param([switch] $SkipTests)
$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$msi = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.msi'
$exe = Join-Path $PSScriptRoot 'artifacts\CD-Ripper-Setup.exe'
Remove-Item -LiteralPath $msi,$exe -Force -ErrorAction SilentlyContinue

# Normalize the WiX namespace in the disposable build checkout. The XML files
# can be altered by URL-scrubbing when transferred through repository tooling.
$wixBase = 'http://' + 'wixtoolset' + '.org/schemas/v4/wxs'
foreach ($file in @('installer\Package.wxs', 'installer\Bundle.wxs')) {
    $path = Join-Path $PSScriptRoot $file
    $source = [System.IO.File]::ReadAllText($path)
    $source = $source.Replace('<scrubbed-url-domain>', $wixBase)
    $source = $source.Replace('http://<scrubbed-url-domain>/schemas/v4/wxs', $wixBase)
    $source = $source.Replace('<scrubbed-url-domain>', $wixBase)
    [xml]$parsed = $source
    if ($parsed.DocumentElement.NamespaceURI -ne $wixBase) { throw "Invalid WiX namespace in $file" }
    [System.IO.File]::WriteAllText($path, $source)
}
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
