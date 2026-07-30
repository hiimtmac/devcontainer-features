#!/usr/bin/env bash
set -euo pipefail

SWIFTLY_VERSION="${VERSION:-latest}"
VERIFY_SIGNATURE="${VERIFYSIGNATURE:-true}"
INSTALL_SWIFT="${INSTALLSWIFT:-true}"
SWIFT_VERSION="${SWIFTVERSION:-latest}"
REMOTE_USER="${_REMOTE_USER:-root}"
REMOTE_USER_HOME="/home/${REMOTE_USER}"
[ "$REMOTE_USER" = "root" ] && REMOTE_USER_HOME="/root"

ensure_prereqs() {
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -y
        apt-get install -y --no-install-recommends \
            curl gpg ca-certificates \
            libpython3-dev libxml2-dev libncurses-dev libz3-dev pkg-config
        rm -rf /var/lib/apt/lists/*
    else
        echo "ERROR: this feature currently supports Debian/Ubuntu base images only (apt-get required)." >&2
        exit 1
    fi
}

arch() {
    case "$(uname -m)" in
        x86_64)  echo "x86_64" ;;
        aarch64) echo "aarch64" ;;
        arm64)   echo "aarch64" ;;
        *)       echo "ERROR: unsupported architecture $(uname -m)" >&2; exit 1 ;;
    esac
}

resolve_swiftly_version() {
    if [ "$SWIFTLY_VERSION" != "latest" ]; then
        echo "$SWIFTLY_VERSION"
        return
    fi
    curl -fsSL https://api.github.com/repos/swiftlang/swiftly/releases/latest \
        | grep -m1 '"tag_name"' \
        | sed -E 's/.*"tag_name":\s*"v?([^"]+)".*/\1/'
}

verify_tarball() {
    local tarball="$1" tmp="$2" resolved_version="$3"
    curl -fsSL --compressed https://www.swift.org/keys/all-keys.asc \
        | gpg --homedir "$tmp/gpg" --import - >/dev/null 2>&1
    curl -fsSL "https://download.swift.org/swiftly/linux/${tarball}.sig" -o "${tmp}/${tarball}.sig"
    if ! gpg --homedir "$tmp/gpg" --verify "${tmp}/${tarball}.sig" "${tmp}/${tarball}" 2>&1 \
        | grep -q "Good signature"; then
        echo "ERROR: signature verification failed for swiftly ${resolved_version}" >&2
        exit 1
    fi
    echo "Verified swiftly ${resolved_version} against swift.org signing keys."
}

run_as_user() {
    su - "$REMOTE_USER" -c "export SWIFTLY_HOME_DIR='${REMOTE_USER_HOME}/.swiftly'; $1"
}

main() {
    local resolved_version tarball tmp

    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp:-}"' EXIT
    chmod 0755 "$tmp"

    ensure_prereqs

    resolved_version="$(resolve_swiftly_version)"
    if [ -z "$resolved_version" ]; then
        echo "ERROR: could not resolve latest swiftly version from GitHub API." >&2
        exit 1
    fi

    tarball="swiftly-${resolved_version}-$(arch).tar.gz"
    curl -fsSL "https://download.swift.org/swiftly/linux/${tarball}" -o "${tmp}/${tarball}"

    if [ "$VERIFY_SIGNATURE" = "true" ]; then
        mkdir -p "${tmp}/gpg"
        verify_tarball "$tarball" "$tmp" "$resolved_version"
    fi

    tar -xzf "${tmp}/${tarball}" -C "$tmp"
    chmod -R a+rX "$tmp"

    install -d -m 0755 "$REMOTE_USER_HOME"
    chown "$REMOTE_USER" "$REMOTE_USER_HOME" 2>/dev/null || true

    run_as_user "'${tmp}/swiftly' init --assume-yes --skip-install --quiet-shell-followup"

    if [ "$INSTALL_SWIFT" = "true" ]; then
        run_as_user ". \"${REMOTE_USER_HOME}/.swiftly/env.sh\" && swiftly install '${SWIFT_VERSION}' --use"
        echo "Installed Swift ${SWIFT_VERSION} via swiftly."
    else
        echo "Installed swiftly without a Swift toolchain (installSwift=false)."
    fi

    run_as_user ". \"${REMOTE_USER_HOME}/.swiftly/env.sh\" && swiftly --version"
}

main