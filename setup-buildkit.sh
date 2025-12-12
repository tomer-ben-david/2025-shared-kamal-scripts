#!/bin/bash
# ============================================================================
# SHARED SCRIPT - DO NOT EDIT DIRECTLY IN CONSUMING REPOSITORIES
# ============================================================================
#
# ⚠️  IMPORTANT: This file is managed via git subtree from a shared repository.
#     See deploy.sh header for sync instructions.
#
# ============================================================================

# Setup buildkitd.toml with the correct VPS IP from .env.local

set -e

# Load environment variables
if [ ! -f .env.local ]; then
  echo "ERROR: .env.local not found. Please configure it first."
  exit 1
fi

# Source the .env.local file
export $(cat .env.local | grep -v '^#' | xargs)

if [ -z "$CONTABO_VM_IP" ]; then
  echo "ERROR: CONTABO_VM_IP not set in .env.local"
  exit 1
fi

# Generate buildkitd.toml
cat > buildkitd.toml <<EOF
# Auto-generated from scripts/setup-buildkit.sh
# Registry IP matches CONTABO_VM_IP from .env.local
[registry."${CONTABO_VM_IP}:5000"]
http = true
insecure = true
EOF

echo "✓ Generated buildkitd.toml with registry: ${CONTABO_VM_IP}:5000"
