# Distribution and release verification

The GitHub Actions CI workflow builds `CD-Ripper-Setup.exe` using `Build-Distributable.ps1`. The EXE is a WiX bootstrapper that embeds the MSI and self-contained application. It is an installer, not a portable single-process executable.

## Before releasing

1. Confirm the Windows CI job succeeds and the EXE artifact exists.
2. Match `Directory.Build.props` `Version` to the release tag, e.g. `2.1.0` and `v2.1.0`. The release workflow rejects mismatches.
3. Download the artifact and test it on a clean Windows 10/11 x64 VM with no .NET SDK installed.
4. Install the EXE and verify the Start menu shortcut opens the app.
5. Verify the FLAC encoder is present in the installed `tools` folder; rip a test audio CD and confirm the resulting file plays.
6. Install a newer version over the previous version, confirm settings persist, then uninstall and confirm the application files are removed.
7. Verify the app detects the published GitHub Release and presents the correct installer URL.
8. Sign the final EXE using a trusted code-signing certificate before distributing publicly. Without signing, Windows SmartScreen may warn users. Signing credentials must be provisioned securely in CI and must not be committed to the repository.

## Limitations

The update checker currently displays the latest installer URL; it does not silently download or install an update. Clean-machine installation and upgrade tests require a Windows test machine or VM and have not been automated. Do not mark a release as tested until these steps have passed.
