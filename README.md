# AgentRoom Host Releases (`agentroom-host`)

Public prebuilt releases and installers for **`agentroom-host`**, the cross-platform Rust CLI host bridge daemon for [AgentRoom](https://agentroom.ai).

This repository hosts only prebuilt CLI release archives, signed manifests (`RELEASE-MANIFEST.txt` + `RELEASE-MANIFEST.sig`), and canonical installers. All releases are immutable.

## Verified Installation

Choose an exact published tag from [Releases](https://github.com/vitaliy-blprnt/agentroom-releases/releases) (for example `host-v0.1.0`) and obtain the release signer's DER public certificate independently of this repository and the website. Do **not** pipe a mutable URL directly into a shell.

### macOS (Apple Silicon & Intel) and Linux (`x86_64` & `aarch64`)

1. Download `RELEASE-MANIFEST.txt`, `RELEASE-MANIFEST.sig`, and `install.sh` from your chosen release.
2. Verify the manifest signature and `install.sh` SHA-256 against your independently trusted DER certificate:

```sh
openssl x509 -inform DER -in /path/to/agentroom-release.der -pubkey -noout > release-key.pem
openssl dgst -sha256 -verify release-key.pem -signature RELEASE-MANIFEST.sig RELEASE-MANIFEST.txt
grep '  install.sh$' RELEASE-MANIFEST.txt | shasum -a 256 -c -
```

3. Run the verified installer (it re-verifies the signed manifest and archive SHA-256 before atomic install):

```sh
export AGENTROOM_VERSION='host-v0.1.0'
export AGENTROOM_RELEASE_CERT='/path/to/agentroom-release.der'
sh ./install.sh
```

### Windows (PowerShell, x64)

1. Download `RELEASE-MANIFEST.txt`, `RELEASE-MANIFEST.sig`, and `install.ps1` from your chosen release.
2. Verify `RELEASE-MANIFEST.sig` against your trusted DER certificate and check `install.ps1`'s SHA-256 against `RELEASE-MANIFEST.txt`.
3. Run the verified installer:

```powershell
$env:AGENTROOM_VERSION = 'host-v0.1.0'
$env:AGENTROOM_RELEASE_CERT = 'C:\path\to\agentroom-release.der'
.\install.ps1
```

## Current Runtime Scope

- Production host execution is disabled and fails closed.
- Windows supports `login`, key management, and `doctor` diagnostics only; the daemon does not run on Windows.
- Next steps after installation:

```sh
agentroom-host login --org <your-org>
agentroom-host doctor
```

## Published Targets

| Platform | Architecture | Asset | Format |
| --- | --- | --- | --- |
| macOS | Apple Silicon (`arm64`) | `agentroom-host-aarch64-apple-darwin.tar.gz` | Pure CLI binary (`agentroom-host`) |
| macOS | Intel (`x86_64`) | `agentroom-host-x86_64-apple-darwin.tar.gz` | Pure CLI binary (`agentroom-host`) |
| Linux | `x86_64` (`glibc`) | `agentroom-host-x86_64-unknown-linux-gnu.tar.gz` | Pure CLI binary (`agentroom-host`) |
| Linux | `aarch64` (`glibc`) | `agentroom-host-aarch64-unknown-linux-gnu.tar.gz` | Pure CLI binary (`agentroom-host`) |
| Windows | `x64` (`msvc`) | `agentroom-host-x86_64-pc-windows-msvc.zip` | Pure CLI binary (`agentroom-host.exe`) |

Every release includes `RELEASE-MANIFEST.txt` (binding the exact tag, source commit SHA, and SHA-256 digests of all archives and canonical installers) and its RSA-SHA256 signature `RELEASE-MANIFEST.sig`.
