#!/bin/bash
# Compiles and runs the calculation unit tests.
set -e
cd "$(dirname "$0")"; mkdir -p build
swiftc Sources/CDCData.swift Sources/Logic.swift Tests/main.swift -o build/bmi_tests && ./build/bmi_tests
