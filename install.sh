#!/usr/bin/env sh
set -eu

REPO="vitaliy-blprnt/agentroom-releases"
VERSION="${AGENTROOM_VERSION:-}"
CERT="${AGENTROOM_RELEASE_CERT:-}"
INSTALL_DIR="${AGENTROOM_INSTALL_DIR:-${HOME}/.local/bin}"

log() {
  printf '%s\n' "$*"
}

fail() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || fail "required command not found: $1"
}

detect_target() {
  os="$(uname -s)"
  arch="$(uname -m)"

  case "$os" in
    Darwin) os_triple="apple-darwin" ;;
    Linux)  os_triple="unknown-linux-gnu" ;;
    *)      fail "unsupported operating system: $os (for Windows, use install.ps1)" ;;
  esac

  case "$arch" in
    x86_64|amd64)   arch_triple="x86_64" ;;
    arm64|aarch64)  arch_triple="aarch64" ;;
    *)              fail "unsupported CPU architecture: $arch" ;;
  esac

  printf '%s-%s' "$arch_triple" "$os_triple"
}

main() {
  need_cmd curl
  need_cmd tar
  need_cmd openssl
  need_cmd shasum

  LC_ALL=C awk 'NR != 1 || $0 !~ /^(host-)?v[0-9]+\.[0-9]+\.[0-9]+$/ { exit 1 }' <<EOF \
    || fail "set AGENTROOM_VERSION to an exact release tag (e.g. v0.1.0)"
$VERSION
EOF
  [ -n "$CERT" ] && [ -f "$CERT" ] || fail "set AGENTROOM_RELEASE_CERT to the release signer DER certificate from a trusted source"

  target="$(detect_target)"
  asset="agentroom-host-${target}.tar.gz"
  base_url="https://github.com/${REPO}/releases/download/${VERSION}"
  tmpdir="$(mktemp -d)"
  install_stage=
  trap 'rm -rf -- "$tmpdir"; if [ -n "$install_stage" ]; then rm -rf -- "$install_stage"; fi' EXIT
  trap 'exit 1' HUP INT TERM

  for file in RELEASE-MANIFEST.txt RELEASE-MANIFEST.sig "$asset"; do
    curl --proto '=https' --proto-redir '=https' -fLsS --retry 3 "${base_url}/${file}" -o "${tmpdir}/${file}" \
      || fail "failed to download ${base_url}/${file} (check that a release has been published)"
  done

  openssl x509 -inform DER -in "$CERT" -pubkey -noout > "$tmpdir/release-key.pem"
  openssl dgst -sha256 -verify "$tmpdir/release-key.pem" -signature "$tmpdir/RELEASE-MANIFEST.sig" "$tmpdir/RELEASE-MANIFEST.txt" \
    || fail "release manifest signature did not verify"
  LC_ALL=C awk -v tag="$VERSION" -v asset="$asset" '
    NR == 1 { if (NF != 3 || $1 != "agentroom-host-release-v1" || $2 != tag || length($3) != 40 || $3 ~ /[^a-f0-9]/) exit 1; next }
    $2 == asset { if (NF != 2 || length($1) != 64 || $1 ~ /[^a-f0-9]/) exit 1; print; found++ }
    END { if (found != 1) exit 1 }
  ' "$tmpdir/RELEASE-MANIFEST.txt" > "$tmpdir/asset.sha256" || fail "invalid manifest tag or archive entry"
  (cd "$tmpdir" && shasum -a 256 -c asset.sha256) || fail "SHA-256 mismatch for $asset"

  tar -xzf "${tmpdir}/${asset}" -C "${tmpdir}"

  bin_src="$(find "${tmpdir}" -type f -name 'agentroom-host' | head -n 1)"
  [ -n "$bin_src" ] || fail "agentroom-host binary not found inside ${asset}"

  mkdir -p -- "$INSTALL_DIR"
  [ ! -d "$INSTALL_DIR/agentroom-host" ] || fail "install destination is a directory: $INSTALL_DIR/agentroom-host"
  install_stage="$(mktemp -d -- "$INSTALL_DIR/.agentroom-host.XXXXXXXX")"
  cp "$bin_src" "$install_stage/agentroom-host"
  chmod 0755 "$install_stage/agentroom-host"
  mv -f -- "$install_stage/agentroom-host" "$INSTALL_DIR/"

  log "Installed agentroom-host CLI to ${INSTALL_DIR}/agentroom-host"

  case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
      log ""
      log "Add ${INSTALL_DIR} to your PATH:"
      log "  export PATH=\"${INSTALL_DIR}:\$PATH\""
      ;;
  esac

  log ""
  log "Production host execution is disabled and fails closed."
  log "Next steps:"
  log "  agentroom-host login --org <your-org>"
  log "  agentroom-host doctor"
}

main "$@"
