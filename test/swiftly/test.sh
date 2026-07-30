# test/swiftly/test.sh
#!/usr/bin/env bash
set -euo pipefail

source dev-container-features-test-lib

check "swiftly is on PATH" bash -c ". \$HOME/.swiftly/env.sh && command -v swiftly"
check "swift is on PATH" bash -c ". \$HOME/.swiftly/env.sh && command -v swift"
check "swift --version runs" bash -c ". \$HOME/.swiftly/env.sh && swift --version"

reportResults