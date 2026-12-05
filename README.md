# AgentRoom Host Releases (`agentroom-host`)

Public release binaries and installers for **`agentroom-host`**, the cross-platform Rust local host bridge daemon for [AgentRoom](https://agentroom.ai).

This repository hosts only prebuilt release artifacts, SHA-256 checksums, and install scripts.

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

## Getting Started

After installing `agentroom-host`:

```sh
# 1. Generate a 0600 Ed25519 host keypair and link to your AgentRoom org
agentroom-host login --hub-url https://agentroom.ai

# 2. Verify keys, policy.toml, workspaces, sandbox engine, and local agent CLIs
agentroom-host doctor

# 3. Connect outbound over WSS and serve the local-only approval UI (http://127.0.0.1:47821)
agentroom-host run
```

## Published Targets

| Platform | Architecture | Asset |
| --- | --- | --- |
| macOS | Apple Silicon (`arm64`) | `agentroom-host-aarch64-apple-darwin.tar.gz` |
| macOS | Intel (`x86_64`) | `agentroom-host-x86_64-apple-darwin.tar.gz` |
| Linux | `x86_64` (`glibc`) | `agentroom-host-x86_64-unknown-linux-gnu.tar.gz` |
| Linux | `aarch64` (`glibc`) | `agentroom-host-aarch64-unknown-linux-gnu.tar.gz` |
| Windows | `x64` (`msvc`) | `agentroom-host-x86_64-pc-windows-msvc.zip` |

Every release asset includes a matching `.sha256` checksum file and a combined `SHA256SUMS.txt`.

## Publishing Releases from the Source Repository

Releases are built and published automatically by `.github/workflows/agentroom-release.yml` in the private source repository whenever a `host-v*` tag is pushed (or via manual `workflow_dispatch`). Configure the repository secret `RELEASES_REPO_TOKEN` with a fine-grained GitHub PAT granted `Contents: Read and write` on `vitaliy-blprnt/agentroom-releases`.
