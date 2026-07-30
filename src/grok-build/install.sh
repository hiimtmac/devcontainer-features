#!/usr/bin/env bash
set -euo pipefail

GROK_INSTALLER_URL="https://x.ai/cli/install.sh"
INSTALL_DIR="/usr/local/bin"

VERSION="${VERSION:-latest}"
CHANNEL="${CHANNEL:-stable}"

detect_package_manager() {
    for pm in apt-get apk dnf yum; do
        command -v "$pm" >/dev/null 2>&1 && { echo "$pm"; return 0; }
    done
    echo "unknown"
}

ensure_prereqs() {
    command -v curl >/dev/null 2>&1 && { [ -d /etc/ssl/certs ] || [ -f /etc/ssl/cert.pem ]; } && return 0

    local pm
    pm="$(detect_package_manager)"
    case "$pm" in
        apt-get) apt-get update -y && apt-get install -y --no-install-recommends curl ca-certificates && rm -rf /var/lib/apt/lists/* ;;
        apk)     apk add --no-cache curl ca-certificates ;;
        dnf|yum) "$pm" install -y curl ca-certificates ;;
        *)       echo "ERROR: no supported package manager found; install curl and ca-certificates manually." >&2; exit 1 ;;
    esac
}

normalize_version() {
    case "$1" in
        "" | latest) echo "" ;;
        v*)          echo "${1#v}" ;;
        *)           echo "$1" ;;
    esac
}

main() {
    local version installer_path bootstrap_home source_grok

    version="$(normalize_version "$VERSION")"

    ensure_prereqs

    # Install into a throwaway HOME so the upstream installer's config
    # writes don't land in any real user's home directory at build time.
    # Only the binary is kept; auth/config is the consumer's concern at
    # runtime, using whatever HOME the container's remoteUser actually has.
    bootstrap_home="$(mktemp -d)"
    installer_path="$(mktemp)"
    trap 'rm -rf "${bootstrap_home:-}" "${installer_path:-}"' EXIT

    curl -fsSL "$GROK_INSTALLER_URL" -o "$installer_path"
    chmod 0755 "$installer_path"

    if [ -n "$version" ]; then
        HOME="$bootstrap_home" GROK_CHANNEL="$CHANNEL" bash "$installer_path" "$version"
    else
        HOME="$bootstrap_home" GROK_CHANNEL="$CHANNEL" bash "$installer_path"
    fi

    source_grok="${bootstrap_home}/.grok/bin/grok"
    if [ ! -e "$source_grok" ]; then
        echo "ERROR: installer did not produce ${source_grok}" >&2
        exit 1
    fi

    # The upstream installer may have already symlinked grok/agent into
    # this same directory (e.g. when /usr/local/bin is writable). Clear
    # those out first so `install` isn't asked to copy a file onto itself.
    rm -f "${INSTALL_DIR}/grok" "${INSTALL_DIR}/agent"
    install -m 0755 "$(readlink -f "$source_grok")" "${INSTALL_DIR}/grok"
    ln -sf grok "${INSTALL_DIR}/agent"

    echo "Installed Grok Build CLI (${version:-latest}, channel: ${CHANNEL})"
    "${INSTALL_DIR}/grok" --version
}

main