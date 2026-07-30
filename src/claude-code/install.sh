#!/usr/bin/env bash
set -euo pipefail

CLAUDE_KEY_URL="https://downloads.claude.ai/keys/claude-code.asc"
CLAUDE_KEY_FINGERPRINT="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"
INSTALLER_URL="https://claude.ai/install.sh"

VERSION="${VERSION:-latest}"
VERIFY_MANIFEST="${VERIFYMANIFEST:-true}"
REMOTE_USER="${_REMOTE_USER:-root}"

is_channel() {
    [ "$1" = "stable" ] || [ "$1" = "latest" ]
}

ensure_prereqs() {
    command -v curl >/dev/null 2>&1 && command -v gpg >/dev/null 2>&1 && return 0
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -y
        apt-get install -y --no-install-recommends curl gnupg ca-certificates
        rm -rf /var/lib/apt/lists/*
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache curl gnupg ca-certificates
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y curl gnupg2 ca-certificates
    elif command -v yum >/dev/null 2>&1; then
        yum install -y curl gnupg2 ca-certificates
    else
        echo "ERROR: install curl and gnupg manually for this base image." >&2
        exit 1
    fi
}

verify_release() {
    local version="$1"
    local tmp
    tmp="$(mktemp -d)"

    curl -fsSL "$CLAUDE_KEY_URL" | gpg --homedir "$tmp" --import - >/dev/null 2>&1

    local fp
    fp="$(gpg --homedir "$tmp" --fingerprint --with-colons security@anthropic.com \
        | awk -F: '/^fpr:/ { print $10; exit }')"

    if [ "$fp" != "$CLAUDE_KEY_FINGERPRINT" ]; then
        echo "ERROR: signing key fingerprint mismatch (got $fp)" >&2
        rm -rf "$tmp"
        exit 1
    fi

    curl -fsSLO "https://downloads.claude.ai/claude-code-releases/${version}/manifest.json" \
        --output-dir "$tmp"
    curl -fsSLO "https://downloads.claude.ai/claude-code-releases/${version}/manifest.json.sig" \
        --output-dir "$tmp"

    if ! gpg --homedir "$tmp" --verify "${tmp}/manifest.json.sig" "${tmp}/manifest.json" 2>&1 \
        | grep -q "Good signature"; then
        echo "ERROR: manifest signature verification failed for version ${version}" >&2
        rm -rf "$tmp"
        exit 1
    fi

    echo "Verified manifest signature for Claude Code ${version}"
    rm -rf "$tmp"
}

main() {
    ensure_prereqs

    if [ "$VERIFY_MANIFEST" = "true" ] && ! is_channel "$VERSION"; then
        verify_release "$VERSION"
    elif [ "$VERIFY_MANIFEST" = "true" ]; then
        echo "NOTE: manifest verification requires an exact version; skipping for '${VERSION}'." >&2
    fi

    local installer_path
    installer_path="$(mktemp)"
    curl -fsSL "$INSTALLER_URL" -o "$installer_path"
    chmod 0755 "$installer_path"

    su - "$REMOTE_USER" -c "bash '$installer_path' '$VERSION'"
    rm -f "$installer_path"

    if ! is_channel "$VERSION"; then
        local settings_dir="/home/${REMOTE_USER}/.claude"
        [ "$REMOTE_USER" = "root" ] && settings_dir="/root/.claude"
        install -d -m 0755 "$settings_dir"
        cat > "${settings_dir}/settings.json" <<'EOF'
{
    "env": { "DISABLE_AUTOUPDATER": "1" }
}
EOF
        chown -R "$REMOTE_USER" "$settings_dir" 2>/dev/null || true
        echo "Pinned to ${VERSION}; disabled auto-update."
    else
        echo "Tracking '${VERSION}' channel; auto-update left enabled."
    fi

    echo "Installed Claude Code CLI (${VERSION})"
}

main