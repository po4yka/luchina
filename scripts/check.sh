#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 -B scripts/verify-comments.py --base "${COMMENT_BASE:-HEAD}"
./scripts/verify-skills.py
python3 scripts/verify-regions.py
python3 -B -m unittest discover -s scripts/tests
export CARGO_TARGET_DIR="$PWD/Core/target"
cargo fmt --manifest-path Core/Cargo.toml --check
cargo clippy --manifest-path Core/Cargo.toml --locked --all-targets -- -D warnings
cargo test --manifest-path Core/Cargo.toml --locked --no-fail-fast
./scripts/check-app.sh
