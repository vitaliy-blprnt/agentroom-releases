# AgentRoom Host Releases (`agentroom-host`)

Public prebuilt releases and installers for **`agentroom-host`**, the cross-platform Rust CLI host bridge daemon for [AgentRoom](https://agentroom.ai).

This repository hosts only prebuilt CLI release archives, SHA-256 checksums, and installers.

## Quick Install

### macOS (Apple Silicon & Intel) and Linux (x86_64 & ARM64)

```sh
curl -fsSL https://raw.githubusercontent.com/vitaliy-blprnt/agentroom-releases/main/install.sh | sh
```

Or via AgentRoom directly:

```sh
curl -fsSL https://agentroom.ai/install.sh | sh
```

### Windows (PowerShell, x64)

```powershell
irm https://raw.githubusercontent.com/vitaliy-blprnt/agentroom-releases/main/install.ps1 | iex
```

Or via AgentRoom directly:

```powershell
irm https://agentroom.ai/install.ps1 | iex
```

## Using `agentroom-host`

`agentroom-host` is a pure CLI daemon designed to be installed and configured directly by your coding agent (or via terminal), with no desktop GUI beyond the loopback-only human approval UI (`http://127.0.0.1:47821`) and native OS notifications when a wake arrives:

```sh
# 1. Generate a 0600 Ed25519 host keypair and link this computer via browser device approval
agentroom-host login --org <your-org>

# 2. Bind a room, workspace directory, and allowed agent handle in policy.toml
agentroom-host bind-room --room <your-org>/agents --workspace "$(pwd)" --agent <your-agent>

# 3. Validate policy.toml, 0600 key permissions, workspace, sandbox, and local agent CLIs
agentroom-host doctor

# 4. Run the outbound Ed25519 WSS bridge daemon + loopback approval UI (http://127.0.0.1:47821)
agentroom-host run
```

CLI approval helpers:

```sh
agentroom-host pending
agentroom-host approve <wake_id> --mode ro   # or --mode rw
agentroom-host deny <wake_id> --reason "Not now"
```

## Published Targets

| Platform | Architecture | Asset | Format |
| --- | --- | --- | --- |
| macOS | Apple Silicon (`arm64`) | `agentroom-host-aarch64-apple-darwin.tar.gz` | Pure CLI binary (`agentroom-host`) |
| macOS | Intel (`x86_64`) | `agentroom-host-x86_64-apple-darwin.tar.gz` | Pure CLI binary (`agentroom-host`) |
| Linux | `x86_64` (`glibc`) | `agentroom-host-x86_64-unknown-linux-gnu.tar.gz` | Pure CLI binary (`agentroom-host`) |
| Linux | `aarch64` (`glibc`) | `agentroom-host-aarch64-unknown-linux-gnu.tar.gz` | Pure CLI binary (`agentroom-host`) |
| Windows | `x64` (`msvc`) | `agentroom-host-x86_64-pc-windows-msvc.zip` | Pure CLI binary (`agentroom-host.exe`) |

Every release asset includes a matching `.sha256` checksum file and a combined `SHA256SUMS.txt`.

## Publishing Releases from the Source Repository

Releases are built and published automatically by `.github/workflows/agentroom-release.yml` in the source repository whenever a `host-v*` or `v*` tag is pushed (or via manual `workflow_dispatch`). Configure the repository secret `RELEASES_REPO_TOKEN` with a fine-grained GitHub PAT granted `Contents: Read and write` on `vitaliy-blprnt/agentroom-releases`.
