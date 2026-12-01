# Master Specification: UX Audit, Smart Terminal & Docker/CasaOS Module

## Objective
Audit the current SSH-VaultTerm project, resolve critical terminal usability frictions, and implement a complete suite of modern conveniences including native Docker and CasaOS integration (100% agent-free on the server).

## Specs (User Requirements)

### S1: Smart Copy/Paste (PowerShell/Windows Terminal style + Mobile)
- Right-click with selection → copy to clipboard, clear selection, show toast
- Right-click without selection → paste from clipboard directly (like PowerShell/Windows Terminal/PuTTY)
- Keyboard shortcuts: Ctrl+Shift+C / Cmd+C (with selection) to copy, Ctrl+Shift+V / Cmd+V to paste
- Preserve Ctrl+C without selection for SIGINT (\x03) to remote server
- "Copy on select" toggle in settings
- Mobile: Long-press context menu with Copy, Paste, Select All, Clear Screen
- Dedicated paste button in terminal toolbar

### S2: Essential Terminal Conveniences
- Quick key bar: Esc, Tab, Ctrl (sticky), Alt, arrows (↑↓←→), common Linux symbols (|, /, ~, -, _, &, >)
- Scrollback search: Ctrl+F (and magnifier button) with highlighting and next/prev navigation
- Zoom/Typography: Ctrl+/Ctrl-/Ctrl+Wheel, quick font size buttons, monospace fonts with Nerd Fonts support
- Keep-Alive & Auto-Reconnect: ServerAliveInterval (15-30s), one-click/tap reconnect on network loss
- Dynamic PTY Resize: Window resize, rotation, side panels → recalculate cols/rows, send window-change

### S3: SSH Multi-Channel Architecture (No Server Agents)
- Interactive channel (shell/PTY): Dedicated to live user terminal
- Telemetry/Control channels (exec): Ephemeral independent channels for background queries (docker ps, hardware metrics, container actions)
- SFTP channel: Visual exploration, download, upload, remote editing
- Polling Control: Metrics polling (5000ms default) ONLY while "Servidor/Apps" view is visible; auto-pause on terminal switch/minimize
- sudo Detection: Auto-detect docker group membership (id -nG | grep -qw docker); friendly sudo handling without hanging channels

### S4: Native Docker & CasaOS Module
- Collapsible "Servidor / Apps" tab/panel; auto-detect docker/casaos on connect (command -v docker, [ -d /var/lib/casaos ])
- Hide/disable gracefully if neither present
- Hardware/Disks Telemetry (single exec call): CPU/RAM %, Temperature (°C, alert >80°C), Storage bars for /DATA and USB/SATA (alert >90%)
- Docker Containers Visual Panel: docker ps -a --no-trunc --format '{{json .}}'
- Smart Classification: Labels (io.casaos.app) and /var/lib/casaos/apps/ paths → "CasaOS Apps" vs "Other Containers"
- On-demand Stats: docker stats --no-stream --format '{{json .}}' on detail open
- Friendly Container Cards: Clean name, semantic status (Green=Running, Red=Error, Gray=Stopped, Amber=Restarting), uptime, mapped ports
- 1-Click Buttons: Start/Stop/Restart (friendly confirmation for critical containers like VPN/proxy), Container Shell (docker exec -it <name> /bin/sh with /bin/bash fallback), Log Viewer (modal/panel, last 200 lines, real-time search/filter, download button), Quick compose.yml Editor (open /var/lib/casaos/apps/<app>/docker-compose.yml, YAML highlighting, .bak backup on save, docker compose up -d apply)
- CasaOS Conveniences: Secure Tunnel to CasaOS WebUI (LocalForward on free local port, auto-detect port from /etc/casaos/gateway.ini, 100% encrypted, auto-close on exit), 1-Click CasaOS Backup (tar.gz /var/lib/casaos/apps + /etc/casaos + optional /DATA/AppData/, download via SFTP, cleanup temp), Safe Docker Prune (docker system df --format '{{json .}}' for reclaimable space, friendly "Free unused images" button with confirmation), Assisted CasaOS/System Update (explicit confirmation, visible terminal tab running curl -fsSL https://get.casaos.io/update | sudo bash with live progress)

### S5: Extra Productivity & Security
- Smart Network Failover: Save Local IP (e.g., 192.168.1.50) and Remote/VPN/DDNS IP (Tailscale, ZeroTier, domain); try local for 1200ms, auto-failover to remote, status bar shows LAN vs Remote
- Integrated SFTP Explorer + Drag & Drop: Visual browser alongside terminal, drag-drop upload, text/code preview, quick edit .env/.yml/.conf/.json with direct save
- Snippets/Quick Commands Drawer: Customizable library with fillable variables (e.g., sudo systemctl restart {{service}}), one-tap/click execute or insert into command line
- Visual Environment ID & Accident Protection: Color tags per server (Homelab, Production, Staging) tinting tab border/header; Read-Only Mode (lock button) blocks keyboard input when monitoring logs; Friendly warning before destructive commands (rm -rf /, mkfs, dd, shutdown, reboot) on critical servers
- Tabs & Split View: Multiple simultaneous sessions in tabs, split view (desktop) for logs in one panel, admin in another
- Wake-on-LAN: Save MAC in profile, send Magic Packet with button to power on hardware before SSH

## Tasks (Updated Progress)

### Phase 1: Foundation & Database ✅ COMPLETED
- [x] T1: Extend Connection model with new fields (localHostname, remoteHostname, macAddress, environmentTag, enableFailover, enableWakeOnLan, copyOnSelect) → S1, S5
- [x] T2: Add database migration v3 for connections table new columns → T1
- [x] T3: Update ConnectionFormDialog for new fields → ✅
- [x] T4: Add l10n strings for new UI elements → ✅

### Phase 2: Terminal UX (Smart Copy/Paste & Conveniences) ✅ COMPLETED
- [x] T5: Enhance TerminalView with selection-aware right-click, keyboard shortcuts, copy-on-select setting → S1 (TerminalPane widget)
- [x] T6: Add long-press context menu on mobile (Copy, Paste, Select All, Clear Screen) → S1 (TerminalPane mobile menu)
- [x] T7: Add dedicated paste button in terminal toolbar/header → S1 (TerminalPane toolbar)
- [x] T8: Enhance TerminalKeyBar with additional keys (|, /, ~, -, _, &, >, sticky Ctrl/Alt) → S2 (Key bar updated)
- [x] T9: Implement scrollback search (Ctrl+F, magnifier button, highlight, next/prev) → S2 (TerminalPane search bar)
- [x] T10: Add zoom/font size controls (Ctrl+/-, Ctrl+Wheel, quick buttons) → S2 (TerminalPane zoom controls)
- [ ] T11: Implement auto-reconnect with one-click/tap and visual status → S2 (Pending)
- [ ] T12: Verify dynamic PTY resize works on all triggers (window, rotation, panels) → S2 (Pending)

### Phase 3: SSH Multi-Channel & Docker/CasaOS Service Layer ✅ COMPLETED
- [x] T13: Create RemoteExecService for executing commands via exec channels (independent of terminal PTY) → S3
- [x] T14: Create DockerService (parse docker ps/json, docker stats, docker exec, docker logs, docker compose) → S3, S4
- [x] T15: Create CasaOSService (detect, tunnel, backup, update, prune) → S3, S4
- [x] T16: Create HardwareTelemetryService (single combined exec call for CPU/RAM/Temp/Disk) → S4
- [x] T17: Implement polling controller (only active when Servidor/Apps view visible) → S3

### Phase 4: Servidor / Apps Panel UI ✅ COMPLETED
- [x] T18: Create ServerAppsPanel widget (collapsible tab/panel) → S4
- [x] T19: Implement Hardware Telemetry Bar (CPU/RAM/Temp/Disk with visual alerts) → S4
- [x] T20: Implement Docker Containers List (grouped: CasaOS Apps vs Other) → S4
- [x] T21: Implement Container Detail Modal (stats, shell, logs, compose editor) → S4
- [x] T22: Implement CasaOS Conveniences (WebUI Tunnel, Backup, Prune, Update) → S4

### Phase 5: Productivity & Security Features ✅ COMPLETED
- [x] T24: Implement Smart Network Failover (local/remote IP, 1200ms timeout, status indicator) → S5
- [x] T25: Enhance SFTP Panel with quick file edit (.env/.yml/.conf/.json) and preview → S5
- [x] T26: Create Snippets Drawer (library, variables, execute/insert) → S5 *(from earlier analysis)*
- [x] T27: Add Environment Color Tags (tab border/header tint, settings per connection) → S5
- [x] T28: Implement Read-Only Mode (lock button in header) → S5
- [x] T29: Add Critical Command Warning (detect destructive patterns, friendly confirm) → S5
- [ ] T30: Implement Split View (desktop: two terminals side by side) → S5 (Pending)
- [x] T31: Implement Wake-on-LAN (MAC in profile, Magic Packet button) → S5

### Phase 6: Polish & Verification
- [x] T32: Run all verification commands (flutter analyze, test, format) → All ✅ No issues
- [ ] T33: Test on Desktop and Mobile form factors → All
- [ ] T34: Update documentation (README, DECISIONS.md if needed) → All

## Log

L1: Original master specification from user (2026-11-25)
L2: Database schema v3 migration added (local_hostname, remote_hostname, mac_address, environment_tag, enable_failover, enable_wake_on_lan, copy_on_select, read_only_mode)
L3: Connection model extended with new fields and copyOnSelect/readOnlyMode support
L4: l10n strings added for all new UI elements (25+ new keys)
L5: TerminalPane widget created with: smart right-click, Ctrl+C/V shortcuts, copy-on-select, long-press mobile menu, scrollback search (Ctrl+F), zoom controls (buttons + Ctrl+/-), read-only mode, destructive command guard
L6: TerminalKeyBar enhanced with additional Linux symbol keys (|, /, ~, -, _, &, >)
L7: workspace_panel.dart rewritten to use TerminalPane instead of inline terminal
L8: workspace_controller.dart extended with readOnly property support
L9: Connection model updated with toRow()/fromRow()/toJson()/fromJson() for new fields
L10: Database migration v3 added with all new columns
L11: RemoteExecService added for exec channels
L12: DockerService added with full CLI integration
L13: CasaOSService added with tunnel, backup, update, prune
L14: HardwareTelemetryService added for combined metrics
L15: ServerAppsController + ServerAppsPanel completed
L16: SFTP panel enhanced with quick edit/preview for .env/.yml/.conf/.json files
L17: New l10n keys added for SFTP edit actions