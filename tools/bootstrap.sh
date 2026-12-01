#!/usr/bin/env bash
# The dev toolchain on a fresh host (gitignored paths start empty: a new clone, a remote runner):
# the Node packages at their locked versions, the pinned scanners, Playwright's Chromium. Each step
# returns at once when its part is already in place. Lean: a `lean` on PATH at lean-toolchain's
# version stays (CI's elan, the pool's); any other (a system Lean the host upgrades) → a project-local
# elan in .tools/elan (elan-init pinned in tools/tools.lock), first on the gate scripts' PATH via
# tools/lean-env.sh. The system tools: ops.md Env.
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$root"

pnpm install --frozen-lockfile
bash tools/fetch-tools.sh
# shellcheck source=tools/lean-env.sh
source tools/lean-env.sh
if ! lean_pinned 2>/dev/null; then
    ELAN_HOME="$root/.tools/elan" .tools/bin/elan-init -y --no-modify-path --default-toolchain none
    # shellcheck source=tools/lean-env.sh
    source tools/lean-env.sh
    elan toolchain install "$(tr -d '[:space:]' <lean-toolchain)"
    lean_pinned
fi
pnpm exec playwright install chromium-headless-shell
