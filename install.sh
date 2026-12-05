#!/usr/bin/env sh
set -eu

REPO="${AGENTROOM_RELEASES_REPO:-vitaliy-blprnt/agentroom-releases}"
VERSION="${AGENTROOM_VERSION:-latest}"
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

verify_sha256() {
  archive_path="$1"
  checksum_path="$2"
  expected="$(awk '{print $1}' "$checksum_path" | tr -d '\r\n')"
  [ -n "$expected" ] || fail "checksum file was empty"

  if command -v sha256sum >/dev/null 2>&1; then
    actual="$(sha256sum "$archive_path" | awk '{print $1}')"
  elif command -v shasum >/dev/null 2>&1; then
    actual="$(shasum -a 256 "$archive_path" | awk '{print $1}')"
  else
    fail "neither sha256sum nor shasum is available to verify archive integrity"
  fi

  [ "$expected" = "$actual" ] || fail "SHA-256 mismatch (expected $expected, got $actual)"
}

main() {
  need_cmd curl
  need_cmd tar

  os="$(uname -s)"
  target="$(detect_target)"
  asset="agentroom-host-${target}.tar.gz"

  if [ "$VERSION" = "latest" ]; then
    base_url="https://github.com/${REPO}/releases/latest/download"
  else
    base_url="https://github.com/${REPO}/releases/download/${VERSION}"
  fi

  tmpdir="$(mktemp -d)"
  trap 'rm -rf "$tmpdir"' EXIT INT TERM

  log "Downloading ${asset} from ${REPO} (${VERSION})..."
  curl -fLsS --retry 3 "${base_url}/${asset}" -o "${tmpdir}/${asset}" \
    || fail "failed to download ${base_url}/${asset} (check that a release has been published)"
  curl -fLsS --retry 3 "${base_url}/${asset}.sha256" -o "${tmpdir}/${asset}.sha256" \
    || fail "failed to download ${base_url}/${asset}.sha256"

  verify_sha256 "${tmpdir}/${asset}" "${tmpdir}/${asset}.sha256"
  log "SHA-256 verified."

  tar -xzf "${tmpdir}/${asset}" -C "${tmpdir}"

  if [ "$os" = "Darwin" ]; then
    app_src="$(find "${tmpdir}" -maxdepth 3 -type d -name 'AgentRoom Host.app' | head -n 1)"
    if [ -n "$app_src" ]; then
      if [ -w "/Applications" ]; then
        app_dest="/Applications/AgentRoom Host.app"
      else
        mkdir -p "${HOME}/Applications"
        app_dest="${HOME}/Applications/AgentRoom Host.app"
      fi
      rm -rf "$app_dest"
      cp -R "$app_src" "$app_dest"
      mkdir -p "$INSTALL_DIR"
      ln -sf "${app_dest}/Contents/MacOS/agentroom-host" "${INSTALL_DIR}/agentroom-host"

      log "Installed AgentRoom Host menu-bar app to ${app_dest}"
      log ""
      log "Launch the menu-bar app:"
      log "  open -a \"${app_dest}\""
      log "Then click the AgentRoom icon in your menu bar and choose \"Link to AgentRoom...\"."
      return
    fi
  fi

  bin_src="$(find "${tmpdir}" -type f -name 'agentroom-host' | head -n 1)"
  [ -n "$bin_src" ] || fail "agentroom-host binary not found inside ${asset}"

  mkdir -p "$INSTALL_DIR"
  cp "$bin_src" "${INSTALL_DIR}/agentroom-host"
  chmod 0755 "${INSTALL_DIR}/agentroom-host"

  if [ "$os" = "Linux" ]; then
    apps_dir="${XDG_DATA_HOME:-${HOME}/.local/share}/applications"
    mkdir -p "$apps_dir"
    cat > "${apps_dir}/agentroom-host.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=AgentRoom Host
Comment=Headless system-tray host bridge for AgentRoom
Exec=${INSTALL_DIR}/agentroom-host
Terminal=false
Categories=Development;Network;Utility;
StartupNotify=false
EOF
    log "Installed desktop launcher to ${apps_dir}/agentroom-host.desktop"
  fi

  log "Installed AgentRoom Host to ${INSTALL_DIR}/agentroom-host"

  case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
      log ""
      log "Add ${INSTALL_DIR} to your PATH:"
      log "  export PATH=\"${INSTALL_DIR}:\$PATH\""
      ;;
  esac

  log ""
  log "Launch AgentRoom Host from your app launcher (or run \`agentroom-host &\`),"
  log "then click the system tray icon and choose \"Link to AgentRoom...\"."
}

main "$@"
