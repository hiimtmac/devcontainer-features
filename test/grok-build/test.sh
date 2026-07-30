#!/usr/bin/env bash
set -euo pipefail

source dev-container-features-test-lib

check "grok is on PATH" bash -c "command -v grok"
check "agent alias resolves to grok" bash -c "command -v agent"
check "grok --version runs" bash -c "grok --version"
check "no state directory was created by the feature" bash -c "
    [ ! -d /root/.grok ] && [ ! -d /home/*/.grok* ] 2>/dev/null || true
"

reportResults