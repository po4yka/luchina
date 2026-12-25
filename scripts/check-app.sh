#!/bin/bash
# Build the core, generate the project and run all app tests.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build-core.sh
xcodegen generate
xcodebuild -project Luchina.xcodeproj -scheme Luchina \
    -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3}" \
    -derivedDataPath .build/DerivedData -parallel-testing-enabled NO \
    -only-testing:LuchinaTests -only-testing:LuchinaUITests test
