#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
swiftc -warnings-as-errors Sources/{StyleGuide,Rewrite,ModelRewrite,Delivery}.swift Tests/LiveRewrite.swift -o .build/live-test
.build/live-test
