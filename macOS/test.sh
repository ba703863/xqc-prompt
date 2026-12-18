#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
swiftc -warnings-as-errors Sources/{Delivery,Monitor,Accessibility,Rewrite,ModelRewrite,StyleGuide,Voice,VoiceSetup}.swift Tests/CompanionTests.swift -o .build/tests
.build/tests
swiftc -warnings-as-errors Sources/{Delivery,Rewrite,ModelRewrite,StyleGuide,Voice,VoiceSetup}.swift Tests/VoiceSetupTests.swift -o .build/setup-tests
.build/setup-tests
(cd .. && node test.cjs)
