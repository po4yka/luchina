#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/verify-skills.py
python3 scripts/verify-regions.py
python3 -B -m unittest discover -s scripts/tests
cargo fmt --manifest-path Core/Cargo.toml --check
cargo clippy --manifest-path Core/Cargo.toml --locked --all-targets -- -D warnings
cargo test --manifest-path Core/Cargo.toml --locked --no-fail-fast
./scripts/build-core.sh
xcodegen generate
xcodebuild -project Luchina.xcodeproj -scheme Luchina \
    -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" \
    -derivedDataPath .build/DerivedData -parallel-testing-enabled NO \
    -only-testing:LuchinaTests -only-testing:LuchinaUITests test
