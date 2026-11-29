#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCES_FILE="${REPO_ROOT}/sources.json"

fetch_sri() {
  local url="$1"
  local raw_hash
  raw_hash="$(nix-prefetch-url --type sha256 "$url" 2>/dev/null)"
  nix hash convert --hash-algo sha256 --to sri "$raw_hash"
}

echo "Checking upstream gwscli binaries and assets..."

hash_x86_64_linux="$(fetch_sri "https://dl.google.com/workspace-cli/linux/gwscli")"
hash_aarch64_linux="$(fetch_sri "https://dl.google.com/workspace-cli/linux_arm64/gwscli")"
hash_aarch64_darwin="$(fetch_sri "https://dl.google.com/workspace-cli/macos_silicon/gwscli")"
hash_readme="$(fetch_sri "https://dl.google.com/workspace-cli/README.md")"
hash_notices="$(fetch_sri "https://dl.google.com/workspace-cli/NOTICES.txt")"

# Extract version from the binary matching the current host, or fallback to existing version
tmp_bin="$(mktemp)"
trap 'rm -f "$tmp_bin"' EXIT

os="$(uname -s)"
arch="$(uname -m)"
platform_path=""
if [[ "$os" == "Linux" && "$arch" == "x86_64" ]]; then
  platform_path="linux"
elif [[ "$os" == "Linux" && ( "$arch" == "aarch64" || "$arch" == "arm64" ) ]]; then
  platform_path="linux_arm64"
elif [[ "$os" == "Darwin" && "$arch" == "arm64" ]]; then
  platform_path="macos_silicon"
fi

version=""
if [[ -n "$platform_path" ]]; then
  curl -fsSL "https://dl.google.com/workspace-cli/${platform_path}/gwscli" -o "$tmp_bin"
  chmod +x "$tmp_bin"
  version="$("$tmp_bin" version | awk '{print $NF}')"
fi

if [[ -z "$version" ]]; then
  version="$(jq -r '.version' "$SOURCES_FILE")"
fi

echo "Detected gwscli version: ${version}"

jq -n \
  --arg version "$version" \
  --arg h_x86_64_linux "$hash_x86_64_linux" \
  --arg h_aarch64_linux "$hash_aarch64_linux" \
  --arg h_aarch64_darwin "$hash_aarch64_darwin" \
  --arg h_readme "$hash_readme" \
  --arg h_notices "$hash_notices" \
  '{
    version: $version,
    platforms: {
      "x86_64-linux": {
        url: "https://dl.google.com/workspace-cli/linux/gwscli",
        hash: $h_x86_64_linux
      },
      "aarch64-linux": {
        url: "https://dl.google.com/workspace-cli/linux_arm64/gwscli",
        hash: $h_aarch64_linux
      },
      "aarch64-darwin": {
        url: "https://dl.google.com/workspace-cli/macos_silicon/gwscli",
        hash: $h_aarch64_darwin
      }
    },
    assets: {
      readme: {
        url: "https://dl.google.com/workspace-cli/README.md",
        hash: $h_readme
      },
      notices: {
        url: "https://dl.google.com/workspace-cli/NOTICES.txt",
        hash: $h_notices
      }
    }
  }' > "${SOURCES_FILE}.tmp"

mv "${SOURCES_FILE}.tmp" "$SOURCES_FILE"
echo "Updated ${SOURCES_FILE}"
