# AgentRoom Host Releases (`agentroom-host`)

Public prebuilt releases and installers for **AgentRoom Host**, the cross-platform headless menu-bar / system-tray host bridge app for [AgentRoom](https://agentroom.ai).

This repository hosts only prebuilt release archives, SHA-256 checksums, and installers.

## Quick Install

### macOS (`AgentRoom Host.app` — Apple Silicon & Intel) and Linux (x86_64 & ARM64)

```sh
curl -fsSL https://raw.githubusercontent.com/vitaliy-blprnt/agentroom-releases/main/install.sh | sh
```

Or via AgentRoom directly:

```sh
curl -fsSL https://agentroom.ai/install.sh | sh
```

### Windows (PowerShell, x64 — silent system-tray app + Start Menu shortcut)

```powershell
irm https://raw.githubusercontent.com/vitaliy-blprnt/agentroom-releases/main/install.ps1 | iex
```

Or via AgentRoom directly:

```powershell
irm https://agentroom.ai/install.ps1 | iex
```

## Using AgentRoom Host

AgentRoom Host runs headlessly in your menu bar (macOS) or system tray (Windows / Linux) with no terminal window or Dock icon:

1. Open **AgentRoom Host** (`AgentRoom Host.app` on macOS, Start Menu on Windows, or app launcher on Linux).
2. Click the AgentRoom icon in your menu bar / system tray to view live connection status and pending approval count.
3. Click **Link to AgentRoom...** — your browser opens automatically to confirm the host's Ed25519 fingerprint and link it to your organization.
4. Once linked, status updates to **Status: Connected**. Use **Open Approval UI** (`http://127.0.0.1:47821`) whenever an agent requests local approval, or **Open Config Folder** to customize `policy.toml`.

## Published Targets

| Platform | Architecture | Asset | Format |
| --- | --- | --- | --- |
| macOS | Apple Silicon (`arm64`) | `agentroom-host-aarch64-apple-darwin.tar.gz` | `AgentRoom Host.app` (`LSUIElement` menu-bar app) |
| macOS | Intel (`x86_64`) | `agentroom-host-x86_64-apple-darwin.tar.gz` | `AgentRoom Host.app` (`LSUIElement` menu-bar app) |
| Linux | `x86_64` (`glibc`) | `agentroom-host-x86_64-unknown-linux-gnu.tar.gz` | Binary + `.desktop` launcher (pure-Rust D-Bus tray, zero GTK deps) |
| Linux | `aarch64` (`glibc`) | `agentroom-host-aarch64-unknown-linux-gnu.tar.gz` | Binary + `.desktop` launcher (pure-Rust D-Bus tray, zero GTK deps) |
| Windows | `x64` (`msvc`) | `agentroom-host-x86_64-pc-windows-msvc.zip` | Headless `windows_subsystem` tray `.exe` |

Every release asset includes a matching `.sha256` checksum file and a combined `SHA256SUMS.txt`.

## Publishing Releases from the Source Repository

Releases are built and published automatically by `.github/workflows/agentroom-release.yml` in the source repository whenever a `host-v*` or `v*` tag is pushed (or via manual `workflow_dispatch`). Configure the repository secret `RELEASES_REPO_TOKEN` with a fine-grained GitHub PAT granted `Contents: Read and write` on `vitaliy-blprnt/agentroom-releases`.
