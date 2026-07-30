#!/usr/bin/env bash
set -euo pipefail

source dev-container-features-test-lib

check "claude is on PATH" bash -c "command -v claude"
check "claude --version runs" bash -c "claude --version"
check "installed as remote user, not root-owned in a non-root home" bash -c "
    if [ \"\$(whoami)\" != 'root' ]; then
        test -O \"\$HOME/.local/share/claude\"
    fi
"

reportResults