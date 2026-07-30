# Android Quest update

Quest 0.8.7 is delivered together with Android Player 0.1.12 (versionCode 13)
under runtime contract 3. In the
Android launcher choose **Mod-ZIP importieren** and select
`Echoes-of-the-Abyss-Android-Thor-Update-v0.8.7.zip`.

The archive contains one complete `Echoes_of_the_Abyss/` wrapper. The Android
importer stages it and atomically replaces only the Quest directory. Save
files, the imported PMDO 0.8.12 runtime, and other mods are not part of the
ZIP and are not replaced. Install the included 0.1.12 APK over the existing
app; do not uninstall the app.

The Quest-only update is built with `tools/New-AndroidQuestUpdate.ps1` and
audited byte-for-byte with `tools/Test-AndroidQuestUpdate.ps1`. The final
combined Android/Quest package is built with `tools/New-EotaThorRelease.ps1`
and audited with `tools/Test-EotaThorRelease.ps1`.
