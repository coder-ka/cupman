#!/usr/bin/env bash
set -euo pipefail

# Add project-specific checks here.
git diff --check HEAD
