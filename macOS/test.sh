#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
swiftc -warnings-as-errors Sources/{Delivery,Monitor,Accessibility,Rewrite,ModelRewrite,StyleGuide,Voice}.swift Tests/CompanionTests.swift -o .build/tests
.build/tests
(cd .. && node test.cjs)
