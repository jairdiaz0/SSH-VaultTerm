# Linux monitoring + Docker management: audit, correction and redesign

Branch: main (uncommitted work, no commits requested)
Runner: `flutter test`
Objective: fix the build-phase exception, drop CasaOS, compute real CPU/RAM/temperature/storage
metrics, implement advanced Docker management and a Meta-inspired adaptive UI.

## Specs

- S1: No `ChangeNotifier` may notify synchronously during the initial widget mount or during a
  Flutter build/layout phase. `ServerAppsPanel.initState` must not trigger a rebuild in the same
  frame; guards use `addPostFrameCallback` + `mounted`, and the controller defers notifications
  raised during `SchedulerPhase.persistentCallbacks`.
- S2: CasaOS must not drive any active feature. Remove the panel/backup/update actions, the
  detection probe and the `CasaOsService`. Keep "Liberar espacio de imágenes"
  (`docker image prune -f`) and add an explicit `docker system prune` with confirmation.
- S3: CPU is `((totalDelta - idleDelta) / totalDelta) * 100` from two `/proc/stat` `cpu` samples
  500 ms apart; `idle` includes `iowait`; `guest`/`guest_nice` are excluded; the result is
  clamped to 0..100 and `totalDelta == 0` yields "unavailable".
- S4: RAM is `MemTotal - MemAvailable` from `/proc/meminfo`, with a documented conservative
  fallback (`MemFree + Buffers + Cached`) when `MemAvailable` is missing.
- S5: Temperature comes from real `thermal_zone*`/`hwmon` sensors, prioritising
  `x86_pkg_temp`, `k10temp`, `coretemp`, `cpu_thermal`; GPU/disk sensors are excluded; when no
  sensor exists the indicator is hidden (never `0 °C`).
- S6: Storage uses `df -P -T -B1` excluding pseudo filesystems, never shows `tmpfs`,
  `devtmpfs`, `overlay`, `squashfs`, `efivarfs`, `udev`, and deduplicates repeated sources.
- S7: Containers are grouped by `com.docker.compose.project`; containers without the label go to
  an independent group. Each group expands/collapses.
- S8: Search by name/image and filters All/Active/Stopped work on already-fetched data (no SSH
  request per keystroke).
- S9: Container actions (start/stop/restart/logs/terminal) use the Docker-provided id and require
  confirmation for state-changing actions; destructive operations are never run automatically.
- S10: The log viewer follows `docker logs -f --tail 200`, supports in-memory filtering, clear,
  copy, connection/loading indicators and cancels the follow on close.
- S11: The container terminal reuses the existing SSH session and terminal view (no second SSH
  connection, no duplicate host-key prompt); `/bin/sh` first, `/bin/bash` only as fallback.
- S12: Quick port tunnels target the published host port (`-L <local>:127.0.0.1:<published>`),
  detect local port conflicts, allow choosing another port, show origin/destination and stop.
- S13: Container details expose env vars (masked by default), mounts, networks, ports, labels and
  command; masked names contain PASSWORD/PASS/TOKEN/SECRET/KEY/CREDENTIAL.
- S14: Meta-inspired palette via a `ThemeExtension`, light and dark, no hardcoded hex in widgets;
  thresholds <70 normal, 70-85 warning, >85 critical.
- S15: Adaptive layout: two-column container grid on wide screens, one column plus bottom sheets
  on narrow ones; touch targets >= 48 dp.
- S16: `flutter analyze` clean, `flutter test` green, no credentials/host/IP in the repository.
- S17: With failover enabled, connect tries the local LAN host, then the primary host, then the
  remote/VPN host; non-final endpoints get a 1200 ms probe; a rejected or changed host key stops
  the attempt (never pivots to another host or re-prompts).
- S18: Disconnecting a session shows the reconnect/close panel, never a blank area; a failed
  attempt keeps its error banner and does not pretend the session ended.
- S19: On touch the terminal exposes Ctrl/Esc/Tab/arrows through a scrollable key bar, a keyboard
  button, an always-visible cursor that tracks output, backspace detection and a tap-to-refocus
  path back to the soft keyboard.

## Tasks

| ID | Spec | Route | Status | Evidence |
|----|------|-------|--------|----------|
| T1 | S1 | inline | done | `server_apps_controller.dart` `_notify` defers in `persistentCallbacks`; `workspace_controller.dart` same guard |
| T2 | S2 | inline | done | `casaos_service.dart` deleted; panel/detection/l10n CasaOS paths removed |
| T3 | S3-S6 | inline | done | `hardware_metrics.dart`, `hardware_metrics_parser.dart`, `hardware_telemetry_service.dart` |
| T4 | S7-S9, S13 | inline | done | `container_filter.dart`, `docker_inspect.dart`, `docker_container.dart`, `container_dialogs.dart` |
| T5 | S10-S12 | inline | done | `DockerLogFollow`/`followLogs`, `SshConnection.startCommand`, `local_tunnel.dart`, panel tunnel sheet |
| T6 | S14-S15 | inline | done | `server_apps_palette.dart` + `app_theme.dart`; adaptive grid in `server_apps_panel.dart` |
| T7 | S16 | inline | done | analyze clean; 357 tests pass; Windows release + Android debug builds |
| T8 | S1-S2, S8-S11, S15 | inline | done | mobile overflows fixed (Docker scroll, SFTP adaptive row/toolbar, adaptive header); TerminalKeyBar wired to touch |
| T9 | S17-S19 | inline | done | failover local→primary→VPN in `ssh_service.dart`; disconnect shows `_SessionEnded`; Android terminal focus/keyboard/cursor keys |

## Log

L1: User request (2026-11-27): audit, correct and redesign the Linux monitoring + Docker module;
security-first, no credential persistence, local validation before remote validation.
L2: Audit finding: `ServerAppsPanel.initState` calls `setVisible(true)`, whose `refresh()` calls
`notifyListeners()` synchronously while the panel is inside `ListenableBuilder` + `LayoutBuilder`
-> `setState() or markNeedsBuild() called during build`.
L3: Audit finding: CPU derived from `loadavg/nproc` (not real CPU usage); RAM from `free -b`;
temperature from the first thermal zone only; `df` without `-T`, so pseudo filesystems leak in.
L4: Audit finding: CasaOS drives panel actions, detection, compose editing and backup.
L5: Decision: the container terminal sends `docker exec -it <id> /bin/sh || .../bin/bash` to the
existing terminal instead of opening a second SSH connection. Host keys are keyed by
`connectionId`, so a synthetic tab would force a second TOFU prompt; reusing the session is safer
and matches "no duplicar conexiones SSH".
L6: Implemented T1: every controller notification goes through `_notify()`, which uses
`SchedulerBinding.instance.schedulerPhase` and defers with `addPostFrameCallback` while
`persistentCallbacks` is active. `ServerAppsController` also has a `_disposed` guard and a
generation counter so a late `Future.wait` result cannot overwrite a newer poll.
L7: Implemented T2: removed `casaos_service.dart`, the `CASAOS`/`PORT` detection probes, the
CasaOS bar, compose editor and all `casaOs*` l10n keys. Kept image prune and added
`docker system prune -f` behind its own confirmation; neither ever adds `-a` or `--volumes`.
L8: Implemented T3: one POSIX `sh`+`awk` script collects two `/proc/stat` samples (500 ms apart),
`/proc/meminfo`, named `thermal_zone*`/`hwmon` sensors and `df -P -T -B1`. The parser is pure and
tested; every metric is nullable so an unsupported host shows "unavailable", never a fake zero.
L9: Implemented T4: `ContainerPort` parses IPv4/IPv6/exposed mappings; `ContainerQuery` implements
search/filter/grouping as pure functions; `ContainerInspection` masks env names containing
PASSWORD/PASS/TOKEN/SECRET/KEY/CREDENTIAL until the user reveals them.
L10: Implemented T5: live logs use a dedicated exec channel (`SshConnection.startCommand`) and
cancel on dialog close; tunnels bind loopback, prefer the published port as the local port, fall
back to an ephemeral port, and expose origin/destination plus stop.
L11: Implemented T6: `ServerAppsPalette` (light/dark) is a `ThemeExtension` registered by
`AppTheme`; the panel is Meta-inspired (KPI cards, pill filters, grouped cards) and switches
between a two-column grid (>= 640 px) and one column on narrow layouts. Card actions keep the
default 48 dp tap target; secondary actions live in a popup menu.
L12: Verification: `dart format` applied to every changed file; `flutter analyze` -> no issues;
`flutter test` -> 357 passing; `flutter build windows` -> release exe built;
`flutter build apk --debug` -> debug APK built (pre-existing AGP/Kotlin deprecation warnings only).
L13: Limitation: no widget test drives `ServerAppsPanel` directly because `ServerAppsController`
needs a live `SshConnection`; the panel is covered by `flutter analyze` and its logic is covered by
the domain/service unit tests. Remote SSH validation is still pending a secure, non-persistent,
no-echo credential input mechanism.
L14: Security note: credentials were pasted in the chat by the user against their own policy. They
were not used, echoed, logged or stored anywhere; the final report flags this and asks for the
agreed no-echo mechanism before any remote validation.
L15: Scope note: `dart format --set-exit-if-changed .` reports five pre-existing, unrelated files
(`sftp_panel.dart`, `terminal_pane.dart`, `workspace_panel.dart`, `sftp_panel_test.dart`,
`fake_sftp_gateway.dart`) as unformatted. They belong to other uncommitted work and were left
untouched to avoid rewriting someone else's changes.

## Round 2 — mobile layout + terminal keys (2026-11-27, later)

L16: User report: on a phone the Docker ("Servidor / Apps") tab shows "bottom overflowed by 104
pixels", SFTP shows "right overflowed by 37 pixels", and the terminal has no Ctrl/Esc/Tab/arrow
keys. Also asked for a Meta-style, responsive UI on phones/tablets/PCs, tests, and release
artifacts.

L17: Root causes (confirmed by reading the code):
- Docker: `_content` was a fixed `Column` with tall non-flex children (`_MetricsSection` +
  `_Toolbar` + `_PruneBar`) above `Expanded(list)`. On a phone the fixed children exceed the
  viewport and `Expanded` gets negative space -> bottom overflow.
- SFTP: `_EntryRow` used fixed-width columns (size 80 + permissions 84 + date 116 = 280 px + icon
  + menu) so a ~321 px row overflowed by 37 px.
- Terminal: `TerminalPane` rendered `_buildToolbar` (copy/paste/zoom) even when `showKeyBar` was
  true; `TerminalKeyBar` existed but was never mounted, so no control/special keys appeared.

L18: Fixes:
- Docker `_content` -> `Column[Header, error, Expanded(LayoutBuilder -> RefreshIndicator ->
  CustomScrollView(slivers: metrics, toolbar, group/card slivers)), PruneBar]`. Metrics and
  toolbar now scroll with the list; only the header and prune bar are pinned. `_containerSlivers`
  keeps the 2-column (>=640 px) / 1-column grid. `_PruneBar` is a fixed-height horizontally
  scrollable row so it cannot grow vertically.
- SFTP `_EntryRow` -> `LayoutBuilder`: below 560 px the permissions and date columns collapse and
  the size column narrows; the touch row height rises to 46 px. `_Toolbar` -> horizontally
  scrollable action cluster with compact icon buttons. Editor and prompt dialogs use
  `MediaQuery`/`ConstrainedBox` so they never exceed the phone.
- `_WorkspaceHeader` -> `LayoutBuilder`: below 560 px the disconnect/reconnect text buttons become
  icon buttons and paddings shrink.
- `TerminalPane` now mounts `TerminalKeyBar(onInput: onKey, onMenu: _showMobileMenu)` whenever
  `showKeyBar` is true (touch); desktop keeps the icon toolbar. `TerminalKeyBar` gained a fixed
  overflow-menu button, Ctrl+Z/`$`/`*`, and larger 48 px target; the key row scrolls horizontally.
  The mobile sheet gained a Search entry.

L19: Verification this round: `flutter analyze` -> no issues; `flutter test` -> 363 passing
(+6: `terminal_pane_mobile_test.dart`, `sftp_panel_mobile_test.dart`); `flutter build windows` ->
release exe; `flutter build apk --release` -> 77.3 MB release APK (debug-signed per the template's
TODO, store needs a real keystore). Packaged a per-user Windows installer (Install.ps1 /
Uninstall.ps1 / README + `app/` payload) and the Inno Setup script; the packaged exe was launched
and stayed running. Artifacts under `dist/`.

L20: Security: the user pasted test credentials in chat again (`agente_test` and `jairdiaz`). They
were not used, echoed, logged or written to any file. They must be rotated. Remote SSH validation
remains blocked pending the agreed no-echo input mechanism; no real server was contacted.

L21: Correction/closure: Inno Setup 7.1.1 was already installed at `C:\Program Files\Inno Setup 7`
(not on PATH, hence the earlier miss). Compiled `installer\ssh_vault_term.iss` with ISCC 7.1.1;
produced `dist\SSH-VaultTerm-0.1.0-setup.exe` (14.4 MB, single-EXE, per-user by default, Spanish +
English, Start Menu/Desktop shortcuts, uninstaller). Final artifacts in `dist/`: setup.exe (14.4 MB),
windows-x64.zip (17.8 MB), android.apk (77.3 MB).

## Round 3 — failover, disconnect screen, Android terminal (2026-11-27, later)

L22: User report: the remote/Tailscale address never takes over; the Android terminal cursor stays
at the start and does not follow typing; after disconnecting the workspace is a black screen.

L23: Root cause (failover): `localHostname`, `remoteHostname` and `enableFailover` were stored,
edited in the form and persisted, but `SshService.connect` only ever used `connection.hostname`.
The whole failover feature was dead code.

L24: Root cause (black screen): `close()` sets status `disconnected` and releases the terminal, so
`WorkspacePanel._content` hit `return const SizedBox.shrink()` -> empty/black area. Only
`sessionEnded`/`disconnectedUnexpectedly` rendered `_SessionEnded`.

L25: Root cause (Android cursor): on touch, `TerminalView` uses the IME path but the pane never
mounted/re-focused the soft keyboard after key-bar taps and did not set `alwaysShowCursor` /
`deleteDetection`; the key bar also bypasses xterm's insert path (and its auto-scroll), so the
caret could stay at the top.

L26: Fixes:
- `SshService.connect` now tries an ordered endpoint list. Failover enabled: local LAN, then primary
  host, then remote/VPN; every non-final endpoint gets a 1200 ms probe and the last the full
  `connectTimeout`. Host keys are verified per (connection, host, port) with a fresh verifier per
  endpoint; a `hostKeyChanged`/`hostKeyRejected` stops immediately (no pivot, no second prompt).
- `WorkspacePanel._content` returns `_SessionEnded` when the terminal/SFTP view is gone and the
  session is not busy; a `failed` status keeps its error banner. Added `_ConnectingView` for the
  in-flight gap.
- `TerminalPane` now keeps a `GlobalKey<TerminalViewState>`, focuses/attaches the soft keyboard on
  mount and after every key-bar tap, sets `alwaysShowCursor` + `deleteDetection` + `keyboardType:
  text` on touch, and scrolls to bottom after key input. `TerminalKeyBar` gained a keyboard button.

L27: Verification: `flutter analyze` -> no issues; `flutter test` -> 366 passing (+3 failover
ordering/dedup, +1 keyboard-button assertion); Windows release rebuilt; Inno Setup `setup.exe`
recompiled; Android release APK rebuilt (77.3 MB). Artifacts refreshed in `dist/`.

L28: Security: no credentials were shared this round. The LAN/Tailscale IPs mentioned by the user
were used only to reason about the fix and were not written to any file, test or log. Remote SSH
validation remains pending the agreed no-echo input mechanism.

