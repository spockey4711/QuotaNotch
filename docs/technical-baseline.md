# QuotaNotch technical baseline

**Validated:** 2026-08-11  
**Scope:** GitHub issue #1  
**Status:** Approved implementation baseline

This document pins the upstream versions and external contracts used for QuotaNotch V1. Later upgrades must update this document and rerun the validation steps before changing either minimum version. The post-reduction dependency graph and license inventory are maintained separately in [`dependencies.md`](dependencies.md); the package inventory below records the original upstream baseline and its planned dispositions.

## Decisions

| Area | V1 baseline |
| --- | --- |
| Boring Notch | `v2.7.3`, commit `16b0f11f51c79d42e27c10d77fd9e53c11410fdb` |
| CodexBar CLI | Minimum `v0.49.2`, release commit `330ae4384b182e531c483fa9d132ea85a74c204b` |
| CodexBar invocation | `codexbar usage --provider <codex|claude> --format json --json-only` |
| Generic media | Embedded MediaRemoteAdapter plus private `MediaRemote.framework` on macOS 15.4 or newer |
| Fallback media | Spotify AppleScript when the generic path is unavailable and Spotify is running |
| Distribution | GPLv3 application, non-sandboxed, no automatic updater |

## Boring Notch upstream

Use Boring Notch `v2.7.3` as the fork point. GitHub identifies it as the latest stable release at validation time, and the tag resolves to commit `16b0f11f51c79d42e27c10d77fd9e53c11410fdb`.

The release already declares macOS 14 as its application deployment target and contains the display, hover, media, Spotify, and MediaRemoteAdapter paths required by the PRD. It also contains the features QuotaNotch intends to remove. This makes it a better fork point than reconstructing those retained paths independently.

Primary sources:

- [Boring Notch v2.7.3 release](https://github.com/TheBoredTeam/boring.notch/releases/tag/v2.7.3)
- [Pinned source commit](https://github.com/TheBoredTeam/boring.notch/tree/16b0f11f51c79d42e27c10d77fd9e53c11410fdb)
- [GPLv3 license at the pinned commit](https://github.com/TheBoredTeam/boring.notch/blob/16b0f11f51c79d42e27c10d77fd9e53c11410fdb/LICENSE)
- [Third-party notices at the pinned commit](https://github.com/TheBoredTeam/boring.notch/blob/16b0f11f51c79d42e27c10d77fd9e53c11410fdb/THIRD_PARTY_LICENSES)

### Fork import requirement

The next implementation ticket must import the complete Boring Notch Git history and retain the pinned commit as an identifiable ancestor. Copying only the release tree does not satisfy the PRD.

## CodexBar CLI contract

### Minimum version

QuotaNotch V1 requires CodexBar CLI `0.49.2` or newer. This deliberately pins the current published generic usage schema after CodexBar's documented breaking removal of provider-specific usage keys.

The downloaded Apple Silicon release archive was verified against its published SHA-256 checksum:

```text
archive: CodexBarCLI-v0.49.2-macos-arm64.tar.gz
sha256: 78f9ea7bba02ecbdc8763c59948eeff380f08571c27ee3a13d7670c1938d80c8
version output: CodexBar 0.49.2
```

QuotaNotch must parse the numeric semantic version from `codexbar --version`. An absent, malformed, or older version is not allowed to reach the usage adapter.

Primary sources:

- [CodexBar v0.49.2 release](https://github.com/steipete/CodexBar/releases/tag/v0.49.2)
- [CLI documentation at v0.49.2](https://github.com/steipete/CodexBar/blob/v0.49.2/docs/cli.md)
- [Generic usage models at v0.49.2](https://github.com/steipete/CodexBar/blob/v0.49.2/Sources/CodexBarCore/UsageFetcher.swift)
- [CLI payload model at v0.49.2](https://github.com/steipete/CodexBar/blob/v0.49.2/Sources/CodexBarCLI/CLIPayloads.swift)
- [CLI error and ISO-8601 encoding at v0.49.2](https://github.com/steipete/CodexBar/blob/v0.49.2/Sources/CodexBarCLI/CLIErrorReporting.swift)
- [MIT license](https://github.com/steipete/CodexBar/blob/v0.49.2/LICENSE)

### Invocation

Run one process per provider with `Process`, never a shell:

```text
codexbar usage --provider codex --format json --json-only
codexbar usage --provider claude --format json --json-only
```

`--json-only` is required in addition to the PRD's base command. CodexBar documents that it suppresses non-JSON output and emits failures as JSON payloads. QuotaNotch must still enforce its own 30-second deadline, output-size limit, process-tree cancellation, and stderr disposal.

Do not pass source, account, login, debug, status, credits, or configuration flags. This preserves CodexBar's automatic source strategy and default resolved account. CodexBar remains an external MIT-licensed installation and is not copied or embedded.

### Relevant JSON shape

The command writes a top-level array. With one explicit provider and no account-selection flags, QuotaNotch accepts exactly one row for the requested provider.

Only these fields are relevant:

```text
[]
└─ provider                    required, exactly "codex" or "claude"
   source                      required, non-empty string
   version                     optional provider-helper version
   usage                       required on success
      primary                  optional or null session window
      secondary                optional or null weekly window
      updatedAt                required ISO-8601 timestamp
      primary/secondary
         usedPercent           required finite number when window exists
         windowMinutes         optional positive integer
         resetsAt              optional ISO-8601 timestamp
         resetDescription      optional string, not persisted
         isSyntheticPlaceholder optional boolean
   error                       present on failure
      code                     integer CLI exit category
      kind                     optional args/config/provider/runtime category
      message                  untrusted string, never shown, logged, or persisted
```

CodexBar's `primary` lane represents session usage and `secondary` represents weekly usage for Codex and Claude. A lane can be `null`. Claude can mark a synthetic zero session with `isSyntheticPlaceholder`; QuotaNotch must treat that lane as absent. CodexBar intentionally allows raw over-quota percentages, so validation requires a finite non-negative number while progress rendering clamps only the visual fill.

QuotaNotch ignores, does not log, and does not persist all other fields, including `account`, `identity`, `accountEmail`, `accountOrganization`, `loginMethod`, `credits`, `pace`, `status`, dashboard details, plan data, and future fields.

### Sanitized success examples

The examples preserve the released schema while excluding identities, credits, plan data, pace, status, and raw provider data.

Codex with both windows:

```json
[
  {
    "provider": "codex",
    "source": "oauth",
    "version": "1.2.3",
    "usage": {
      "primary": {
        "usedPercent": 72,
        "windowMinutes": 300,
        "resetsAt": "2026-08-11T18:00:00Z"
      },
      "secondary": {
        "usedPercent": 41,
        "windowMinutes": 10080,
        "resetsAt": "2026-08-15T09:00:00Z"
      },
      "updatedAt": "2026-08-11T16:00:00Z"
    }
  }
]
```

Claude with an absent weekly window and an unknown future field:

```json
[
  {
    "provider": "claude",
    "source": "cli",
    "usage": {
      "primary": {
        "usedPercent": 28,
        "windowMinutes": 300,
        "resetsAt": "2026-08-11T19:30:00Z"
      },
      "secondary": null,
      "updatedAt": "2026-08-11T16:01:00Z",
      "futureField": { "ignored": true }
    },
    "futureTopLevelField": true
  }
]
```

### Missing and additional fields

The QuotaNotch decoder must follow this policy:

- Treat missing, `null`, or synthetic `primary` and `secondary` lanes as unavailable. Never synthesize a percentage or reset.
- Reject a non-null lane without a finite non-negative `usedPercent`.
- Accept a missing `windowMinutes` or `resetsAt`; the UI then omits information it cannot support.
- Reject malformed timestamps when the corresponding timestamp field is present.
- Require a valid `updatedAt` for a successful usage payload.
- Ignore unknown keys at every accepted object level.
- Reject an empty array, multiple rows, a provider mismatch, mixed success and error data, invalid JSON, trailing non-JSON output, and oversized output.
- Strip identity and non-V1 fields during projection into QuotaNotch's own sanitized model rather than retaining a decoded upstream payload.

### Error classification

CodexBar's usage JSON exposes stable numeric exit categories but does not expose the coarse hook classifier as a field. Its error message is therefore untrusted compatibility input, not presentation text.

Apply this precedence:

| Observed condition | QuotaNotch category |
| --- | --- |
| CodexBar path absent, not a regular executable, or cannot launch | `CLI unavailable` |
| Parsed CodexBar version below `0.49.2` | `CodexBar update required` |
| QuotaNotch's 30-second deadline or CodexBar error code/exit code `4` | `Timed out` |
| CodexBar error code/exit code `2` | `CLI unavailable` |
| CodexBar error code/exit code `3`, malformed schema, invalid timestamp, provider mismatch, or invalid JSON | `Unsupported response` |
| Error code `1` with a recognized authentication, credential, token, cookie, API-key, login, or sign-in marker | `Authentication required` |
| Error code `1` with a recognized not-connected, connection-lost, cannot-connect, cannot-find-host, DNS, or offline marker | `Offline` |
| Any other non-success result | `Unsupported response` |

Raw `message`, stdout, and stderr must never cross the adapter boundary. Classification tests use synthetic strings only. This policy follows CodexBar's own coarse diagnostic and hook classifiers while failing closed for unknown messages.

The v0.49.2 binary was also run with an isolated home and no provider CLI. It returned a one-row JSON error for `codex`, `source: "cli"`, no usage object, `error.code: 1`, `error.kind: "provider"`, and process exit `1`. This confirms that `--json-only` preserves machine-readable failure output, but also confirms that code `1` alone cannot distinguish authentication, offline, and unknown failures.

## Media integration

### Generic Now Playing

Boring Notch v2.7.3 bundles three MediaRemoteAdapter artifacts:

- `mediaremote-adapter.pl`
- universal `MediaRemoteAdapter.framework`
- universal `MediaRemoteAdapterTestClient`

The framework and test client contain `arm64` and `x86_64` slices. The adapter script matches MediaRemoteAdapter `v0.7.2` byte-for-byte. The bundled framework reports version `0.1.0`, so the exact baseline is additionally pinned by checksum:

```text
MediaRemoteAdapter.framework binary sha256: 91eb19837ca9f2779e476dc8e67d12bc28331dd557c87a19b0e45463c739c2fc
MediaRemoteAdapterTestClient sha256:        f177cc4a7d79ea5d70f330eac6266884527039196215738373ea813034285c2a
mediaremote-adapter.pl sha256:             9ac5ed4532ad78431a85dd30e353efeca84391c4b84c760de74399c09cc2f2ca
```

MediaRemoteAdapter explains that direct MediaRemote access stopped working for ordinary app processes on macOS 15.4. Its workaround invokes the system Perl executable, dynamically loads the bundled helper framework, and streams JSON updates. Its `test` command returns `0` when the adapter is functional and supports a safe fallback decision.

QuotaNotch uses the adapter script both to stream metadata and to send playback commands. Each command runs asynchronously as a fixed-argument adapter process, and the script dynamically loads Apple's private `MediaRemote.framework`. This is not a public macOS API, so QuotaNotch remains outside the Mac App Store and future macOS updates can break the integration.

Primary sources:

- [MediaRemoteAdapter v0.7.2](https://github.com/ungive/mediaremote-adapter/tree/v0.7.2)
- [MediaRemoteAdapter README and compatibility explanation](https://github.com/ungive/mediaremote-adapter/blob/v0.7.2/README.md)
- [Boring Notch NowPlayingController at the pinned commit](https://github.com/TheBoredTeam/boring.notch/blob/16b0f11f51c79d42e27c10d77fd9e53c11410fdb/boringNotch/MediaControllers/NowPlayingController.swift)
- [Boring Notch adapter health check](https://github.com/TheBoredTeam/boring.notch/blob/16b0f11f51c79d42e27c10d77fd9e53c11410fdb/boringNotch/helpers/MediaChecker.swift)

### Spotify fallback

The pinned Spotify controller uses AppleScript for both metadata and playback commands. The application declares an Apple Events usage description. QuotaNotch V1 is non-sandboxed and has no app entitlement file, but macOS Transparency, Consent, and Control still requires user consent before controlling Spotify.

QuotaNotch presents its own preflight explanation before the operating-system permission request. It does not instantiate or query the Spotify AppleScript controller until Spotify is running and the generic adapter has failed. Declining the explanation disables only Spotify fallback behavior.

Primary sources:

- [Boring Notch SpotifyController at the pinned commit](https://github.com/TheBoredTeam/boring.notch/blob/16b0f11f51c79d42e27c10d77fd9e53c11410fdb/boringNotch/MediaControllers/SpotifyController.swift)
- [Apple QA1888 on scripting targets and sandbox access](https://developer.apple.com/library/archive/qa/qa1888/_index.html)

### Validation record

Runtime checks were performed on an Apple Silicon Mac running macOS 26.5.2 with Xcode 26.5:

| Check | Result |
| --- | --- |
| Bundled MediaRemoteAdapter `test` command | Exit `0`, no stderr |
| Adapter `get` command | Media present; mandatory bundle, playing, and title fields present; artist and artwork also present |
| Spotify running check | Running |
| Read-only Spotify AppleScript metadata check | Track, artist, and player state readable |

No title, artist, account identity, raw provider output, or permission database data was recorded.

This proves the generic path on a macOS version newer than 15.4 and proves the AppleScript contract on the validation host. Before release, the final compatibility matrix must rerun the Spotify procedure on macOS 14 and the generic procedure on the oldest supported macOS 15.4 installation. Source compatibility is established here, but this is not a substitute for that release certification.

### Reproducible media checks

From a checkout of the pinned Boring Notch commit, first verify the generic adapter without printing metadata:

```bash
script="$PWD/mediaremote-adapter/mediaremote-adapter.pl"
framework="$PWD/mediaremote-adapter/MediaRemoteAdapter.framework"
client="$PWD/mediaremote-adapter/MediaRemoteAdapterTestClient"
/usr/bin/perl "$script" "$framework" "$client" test >/dev/null
printf 'adapter exit: %s\n' "$?"
```

Expected result on macOS 15.4 or newer: exit `0`. Any other exit selects the Spotify fallback when Spotify is running.

On macOS 14 with Spotify already running, use a read-only permission and metadata probe:

```applescript
if application "Spotify" is running then
    tell application "Spotify"
        set stateReadable to (player state is playing or player state is paused or player state is stopped)
        set titleReadable to (name of current track is not missing value)
        return stateReadable and titleReadable
    end tell
else
    return false
end if
```

Then verify previous, play/pause, and next manually from QuotaNotch after its permission explanation. Do not automate those controls in a test that could disrupt the user's playback.

## Dependency and binary inventory

### Swift package baseline

This is the complete package lock inventory at Boring Notch v2.7.3. The candidate dispositions record the original reduction plan; [`dependencies.md`](dependencies.md) owns the current inventory after cleanup.

| Package | Version | License | Original candidate disposition |
| --- | ---: | --- | --- |
| AsyncXPCConnection | 1.3.0 | BSD-3-Clause | Reassess after HUD and helper removal |
| Defaults | 9.0.6 | MIT | Keep for retained preferences unless a simpler native seam replaces it |
| KeyboardShortcuts | 2.4.0 | MIT | Remove with configurable shortcut and gesture surfaces |
| LaunchAtLogin-Modern | 1.1.0 | MIT | Keep for Start at login |
| lottie-spm | 4.5.2 | Apache-2.0 | Remove with visualizers and upstream onboarding art |
| MacroVisionKit | 0.2.0 | MIT | Remove with mirror and webcam functionality |
| Pow | 1.0.5 | MIT | Remove if no retained interaction needs it |
| SkyLightWindow | 1.0.0 | MIT | Keep unless display validation proves it unnecessary |
| Sparkle | 2.8.0 | MIT plus bundled third-party notices | Remove completely |
| swift-collections | 1.3.0 | Apache-2.0 | Reassess as a transitive dependency |
| swift-syntax | 602.0.0 | Apache-2.0 | Reassess as a transitive build dependency |
| swiftui-introspect | 1.3.0 | MIT | Reassess after settings reduction |

License sources are the package repositories pinned by the release lockfile. Sparkle's license includes additional third-party notices that would have to remain if any Sparkle binary or source remained.

### Copied-code notices already carried upstream

The upstream third-party notice records:

| Component | License |
| --- | --- |
| MediaRemoteAdapter | BSD-3-Clause |
| Calendr-derived code | MIT |
| DynamicNotchKit-derived code | MIT |
| NotchDrop-derived code | MIT |
| Parrot-derived code | MPL-2.0 |

Removal tickets must determine whether copied code from these projects still exists after feature deletion. A notice may be removed only when the corresponding code is proven absent. MediaRemoteAdapter's BSD notice must remain.

### Embedded and repository binaries

| Artifact | Architecture or type | Original V1 disposition |
| --- | --- | --- |
| MediaRemoteAdapter framework binary | Universal `arm64` and `x86_64` dynamic library | Keep and document BSD-3-Clause |
| MediaRemoteAdapterTestClient | Universal `arm64` and `x86_64` executable | Keep for runtime health check and document BSD-3-Clause |
| Sparkle `generate_appcast` | Universal `arm64` and `x86_64` executable | Remove with automatic updates |
| `boring.m4a` | AAC/ALAC audio asset | Remove unless a retained, documented interaction proves it necessary |
| Upstream icons and brand images | PNG, WebP, and SVG assets | Replace or remove during QuotaNotch branding |

The CodexBar CLI is explicitly not part of this inventory because it remains a separately installed external executable under MIT.

## Security consequences

- The MediaRemote route uses a private Apple framework through the MediaRemoteAdapter workaround launched with `/usr/bin/perl`.
- The Spotify route sends Apple Events and can trigger a macOS Automation consent prompt.
- CodexBar can choose its own authenticated data source, but QuotaNotch itself performs no provider network or credential access.
- QuotaNotch V1 remains non-sandboxed because it launches a user-selected external CLI, invokes the adapter, and supports AppleScript.
- Every external process receives a fixed argument array and no shell. CodexBar queries must enforce the 30-second deadline and output-size limit defined above. The adapter health check has a 10-second timeout, each playback command has a 5-second timeout, and the media stream remains active until controller teardown.
- Raw stdout exists only long enough to validate and project the accepted fields. Raw stderr is discarded and never persisted.

## Upgrade gates

Changing either pinned upstream requires all of the following:

1. Review release notes and compare the exact source diff.
2. Rerun the sanitized CLI success and failure contract checks.
3. Rerun missing-field, unknown-field, malformed-output, timeout, and cancellation tests.
4. Rerun MediaRemoteAdapter health checks on the oldest supported generic-media macOS version.
5. Rerun Spotify permission and control checks on macOS 14.
6. Update checksums, dependency versions, licenses, and this document in the same change.
