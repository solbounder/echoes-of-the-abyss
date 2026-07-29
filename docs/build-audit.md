# Phase 0 build audit

Audit date: 2026-07-14. Host: Windows 11 x64.

## Result

Phase 0 is green. The exact PMDODump `v0.8.12` graph restored and published
successfully, and the resulting client reached the Lua startup marker in a
15-second developer-mode smoke test.

| Check | Result |
|---|---|
| PMDODump root | `f7f79d1b2ebaf13633a4387cdb8deba73353a533` |
| Recursive submodules | 15 present, 0 drifted |
| .NET SDK | `8.0.422` (`34560b12f2`) |
| Restore | exit code 0 |
| Release publish | exit code 0, `win-x64` |
| Runtime | `C:\src\pmd-eota\runtime\win-x64` |
| Executable | `PMDC.exe`, 117,376,446 bytes |
| Executable SHA-256 | `9EC4E226E45182648A69A4E4E8BAC4036094855919D34F8E12B329F437D779B4` |
| Smoke | stable for 15 seconds, then intentionally terminated |
| Upstream worktree | clean after build |

The published executable is named `PMDC.exe`. The upstream `dev.bat` at this
pin still refers to `PMDO.exe`, so project tooling intentionally does not use
that batch file.

## Reproduction

From this repository:

```powershell
.\tools\Get-Upstream.ps1
.\tools\Install-DotNetSdk.ps1
.\tools\Build-Upstream.ps1
```

The build script requires a fresh, empty NuGet cache beside each runtime
output, verifies every restored `.nupkg` signature, verifies the signed archive
hash against a source-controlled whole-graph lock and its NuGet content hash
against `project.assets.json`, verifies the pinned graph, requires
the exact SDK/runtime pack versions, and publishes only the PMDC entry project.

## SDK evidence

| Artifact | Evidence |
|---|---|
| Bootstrap code | no remote script is executed; the pinned SDK ZIP is downloaded directly |
| SDK ZIP size | 285,058,907 bytes |
| SDK ZIP SHA-256 | `0DFF8AB15DDAC965944F7311453F79023A550C23062F5A7FA9B5E137B5B3639D` |
| SDK ZIP SHA-512 | `6F5667AB09BF62A0F6A459035E1F67149DE162F645D3846ADBDEB877A26E1FDC892C54AE3ED17072280F67B29C1DA6F1910C234831300F7125539DCFA2758966` |
| Official SHA-512 source | `https://builds.dotnet.microsoft.com/dotnet/Sdk/8.0.422/dotnet-sdk-8.0.422-win-x64.zip.sha512` |
| Official comparison | match |

## Runtime evidence

The smoke log is kept outside the product repository at
`C:\src\pmd-eota\runtime\win-x64\LOG\2026-07-14.txt`. It records:

```text
Version: 0.8.12.0
.NET 8.0.28
FNA3D Driver: D3D11
D3D11 Adapter: Intel(R) UHD Graphics 620
[SE]:Initialized Lua 5.4
[SE]: **- Lua engine started! -**
```

Upstream compiler/analyzer warnings remain, but there were no restore,
publish, or startup errors.

## Package 0 portability proof

Audit date: 2026-07-16.

The required RogueEssence changes are no longer dependent on the original
external checkout. A new empty root at
`C:\src\pmd-eota\handoff-proof-20260716` was bootstrapped from the official
remote with the product repository's current scripts.

| Check | Result |
|---|---|
| Fresh recursive clone | PMDODump plus all 15 locked submodule entries |
| Portable patch application | 4 patches, exact head `5ece6d0625e71ea36c74e5854911c931f220a478` |
| Resulting RogueEssence tree | `6770401f546a00fdc8754af7512c23cd73963378` |
| Repeated bootstrap | same locked head/tree; passed |
| Dirty-worktree protection | isolated negative test rejected local changes |
| Clean publish | SDK `8.0.422`, Release, `win-x64`, exit code 0 |
| Published executable | 117,380,542 bytes |
| Executable SHA-256 | `3E993168D9EBCA2B69EB12433AAA30D74FAB737B109174BEE286A6E1DCCC810C` |
| Fast profile | 24 passed, 0 failed |
| Runtime profile | 32 passed, 0 failed |

The Runtime profile used only the fresh checkout, fresh published runtime,
and Quest source installed from this repository. It covered real PMDC process
restarts for victory, defeat, Give Up, save deserialization, native New Game,
intro, hub migration, ten reloads, station reachability, and boundary
collision. Base-game saves remained byte-identical. Known upstream compiler
and analyzer warnings remained, but restore, publish, and both verification
profiles completed without errors.

## Public playtest runtime reproducibility

Audit date: 2026-07-19.

Two separately cloned release roots (`pmd-eota-release-v0.7.0-a` and
`pmd-eota-release-v0.7.0-b`) restored the official PMDO 0.8.12 graph, applied
the exact five-patch EOTA series, and published with SDK 8.0.422 and the pinned
self-contained .NET 8.0.28 runtime packs. Source paths are normalized and
checkout-dependent PDBs are disabled for the player binary.

| Check | Result |
|---|---|
| Clean patched head | `fb9503846be7f468439042d322e439e0722ea055` |
| Patched tree | `ebc9c835affdf4dff8d2b580b20c3b7be329a0a5` |
| Independent builds | 2 |
| Executable bytes | 117,385,662 |
| Executable SHA-256 | `85F793A6DC9F8CAABD0B28D5A3E16674F706748B03DB291C7CC227CABB1809CD` |
| Byte-identical | yes |
| Release PDB files | 0 |

`tools/Test-RuntimeBuildReproducibility.ps1` also compares the complete
attested runtime-pack and locally verified NuGet package identities, not only
the executable. The current helper is fixed to the EOTA executable and
attestation identity. Each accepted build uses a separate initially empty
cache.

The EOTA-only release profile is locked in `patches/runtime-profiles.json`.
`PMDO-EOTA.exe` uses the eleven-patch EOTA series and its own attestation and
package boundary.

## License and path gates

- The short external path is required because Windows Long Paths is disabled.
- PMDODump, PMDC, and RogueEssence include MIT license files.
- DumpAsset refers third-party assets to its credits.
- Missing or URL-only NuGet license metadata is not accepted as an offline
  notice. The three locked packages affected have the exact required license
  text and SHA-256 provenance under `licenses/nuget-url-only`.
- RawAsset contains no general `LICENSE`, `LICENSE.txt`, or `README.md` at the
  pinned commit and is not redistributed. The player overlay carries only the
  attested sidecar runtime, Quest delta, and complete collected notices.
