#!/usr/bin/env bash
# Shared setup for GitHub Codespaces, Cursor cloud agents, WSL2 dev containers, and CI.
# Idempotent. Installs pinned uv, Python from .python-version, and uv.lock deps.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

UV_VERSION="0.14.0"
PYTHON_VERSION="$(tr -d '[:space:]' < "$ROOT/.python-version")"

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

have_sudo() {
  command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1
}

apt_install() {
  if [[ "$(id -u)" -eq 0 ]]; then
    apt-get update -y
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
  elif have_sudo; then
    sudo apt-get update -y
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
  else
    echo "Need root or passwordless sudo to install: $*" >&2
    return 1
  fi
}

install_bin() {
  local src="$1"
  local dest_dir="$2"
  local name="$3"
  if [[ -w "$dest_dir" ]]; then
    install -m 0755 "$src" "$dest_dir/$name"
  elif have_sudo; then
    sudo install -d "$dest_dir"
    sudo install -m 0755 "$src" "$dest_dir/$name"
  else
    mkdir -p "$HOME/.local/bin"
    install -m 0755 "$src" "$HOME/.local/bin/$name"
  fi
}

uv_version() {
  if command -v uv >/dev/null 2>&1; then
    uv --version | awk '{print $2}'
  fi
}

install_uv() {
  local current
  current="$(uv_version || true)"
  if [[ "$current" == "$UV_VERSION" ]]; then
    return 0
  fi

  local arch target checksum
  arch="$(uname -m)"
  case "$arch" in
    x86_64 | amd64)
      target="x86_64-unknown-linux-gnu"
      checksum="5ef099434875a9c9178db4c6d058b829f9b0619aaf9258ee38dec848acc216b9"
      ;;
    aarch64 | arm64)
      target="aarch64-unknown-linux-gnu"
      checksum="8c02faed8eca1fba99194a9ee56c4795ff78d894bb28559cc2898257d7a88fef"
      ;;
    *)
      echo "Unsupported architecture for uv ${UV_VERSION}: $arch" >&2
      exit 1
      ;;
  esac

  local tmp
  tmp="$(mktemp -d)"
  local url="https://github.com/astral-sh/uv/releases/download/${UV_VERSION}/uv-${target}.tar.gz"
  curl -fsSL "$url" -o "$tmp/uv.tar.gz"
  echo "${checksum}  $tmp/uv.tar.gz" | sha256sum -c -
  tar -xzf "$tmp/uv.tar.gz" -C "$tmp"

  local bindir="/usr/local/bin"
  if [[ ! -w "$bindir" ]] && ! have_sudo; then
    bindir="$HOME/.local/bin"
  fi
  install_bin "$tmp/uv-${target}/uv" "$bindir" uv
  install_bin "$tmp/uv-${target}/uvx" "$bindir" uvx
  rm -rf "$tmp"
  export PATH="$bindir:$HOME/.local/bin:/usr/local/bin:$PATH"
  hash -r

  if [[ "$bindir" == "$HOME/.local/bin" ]]; then
    echo "Installed uv into $HOME/.local/bin. Add that directory to PATH, or use .venv/bin/python."
  fi
}

logo_font_present() {
  local candidates=(
    "/usr/share/fonts/truetype/inter/Inter-Medium.ttf"
    "/usr/share/fonts/truetype/macos/Inter-Medium.ttf"
    "/usr/share/fonts/opentype/inter/Inter-Medium.otf"
  )
  local path
  for path in "${candidates[@]}"; do
    if [[ -f "$path" ]]; then
      return 0
    fi
  done
  return 1
}

install_system_packages() {
  if ! command -v python3 >/dev/null 2>&1; then
    if ! command -v apt-get >/dev/null 2>&1; then
      echo "python3 is required and apt-get is unavailable." >&2
      exit 1
    fi
    apt_install python3
  fi

  if logo_font_present; then
    return 0
  fi
  if ! command -v apt-get >/dev/null 2>&1; then
    echo "Inter Medium is not installed. Logo rebuild needs that font." >&2
    return 0
  fi
  if ! apt_install fonts-inter; then
    echo "Could not install fonts-inter. Site setup will continue; logo rebuild needs Inter Medium." >&2
  fi
}

need_cmd bash
need_cmd curl
need_cmd tar
need_cmd sha256sum

export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
install_system_packages
need_cmd python3

install_uv
need_cmd uv

if [[ "$(uv_version)" != "$UV_VERSION" ]]; then
  echo "uv ${UV_VERSION} is required, found $(uv --version)" >&2
  exit 1
fi

uv python install "$PYTHON_VERSION"
uv sync --frozen --python "$PYTHON_VERSION"

echo "Setup complete with uv ${UV_VERSION} and Python ${PYTHON_VERSION}."
echo "Rebuild the logo with: .venv/bin/python scripts/build_logo.py"
