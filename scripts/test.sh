#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
xcrun swiftc Sources/GameClock.swift Tests/GameClockTests.swift -o build/ClockTests
build/ClockTests
