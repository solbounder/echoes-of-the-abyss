# Android Quest update

Quest 0.8.1 does not require a new APK or another PMDO runtime import. In the
Android launcher choose **Mod-ZIP importieren** and select
`Echoes-of-the-Abyss-Android-Quest-Update-v0.8.1.zip`.

The archive contains one complete `Echoes_of_the_Abyss/` wrapper. The Android
importer stages it and atomically replaces only the Quest directory. Save
files, the imported PMDO 0.8.12 runtime, app version 0.1.5, and other mods are
not part of the ZIP and are not replaced. Do not uninstall the app.

The reproducible package is built with `tools/New-AndroidQuestUpdate.ps1` and
audited byte-for-byte with `tools/Test-AndroidQuestUpdate.ps1`.
