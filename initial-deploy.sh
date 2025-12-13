#!/bin/bash
# ============================================================================
# SHARED SCRIPT - DO NOT EDIT DIRECTLY IN CONSUMING REPOSITORIES
# ============================================================================
#
# ⚠️  IMPORTANT: This file is managed via git subtree from a shared repository.
#     See deploy.sh header for sync instructions.
#
# ============================================================================

# Kamal First-Time Deployment Script
# Use this for initial setup (installs Docker, kamal-proxy, SSL)
# For regular deployments, use ./scripts-shared-kamal/deploy.sh instead

set -e  # Exit on error

# Add Homebrew Ruby gems to PATH (if on macOS with Homebrew Ruby)
# This is optional - kamal should be in PATH via gem install or system Ruby
if [ -d "/opt/homebrew/lib/ruby/gems" ]; then
  # Find the latest Ruby version in Homebrew
  RUBY_GEM_PATH=$(find /opt/homebrew/lib/ruby/gems -maxdepth 1 -type d -name "3.*" 2>/dev/null | sort -V | tail -1)
  if [ -n "$RUBY_GEM_PATH" ] && [ -d "$RUBY_GEM_PATH/bin" ]; then
    export PATH="$RUBY_GEM_PATH/bin:$PATH"
  fi
fi

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}🚀 Kamal Initial Deployment${NC}"
echo ""

# Check if .env.local exists
if [ ! -f .env.local ]; then
    echo -e "${RED}❌ Error: .env.local file not found${NC}"
    echo "Please create .env.local from .env.local.example"
    exit 1
fi

# Load environment variables from .env.local
echo -e "${BLUE}📦 Loading configuration from .env.local...${NC}"
export ENV_ENCRYPTION_KEY=$(grep ENV_ENCRYPTION_KEY .env.local | cut -d'=' -f2- | tr -d '"')
export CONTABO_VM_IP=$(grep CONTABO_VM_IP .env.local | cut -d'=' -f2)

# Verify required variables are set
if [ -z "$ENV_ENCRYPTION_KEY" ]; then
    echo -e "${RED}❌ Error: ENV_ENCRYPTION_KEY not found in .env.local${NC}"
    exit 1
fi

if [ -z "$CONTABO_VM_IP" ]; then
    echo -e "${RED}❌ Error: CONTABO_VM_IP not found in .env.local${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Configuration loaded${NC}"
echo "   Server: $CONTABO_VM_IP"
echo ""

# Check if this is first deployment (check for kamal-proxy)
if ! ssh root@$CONTABO_VM_IP "docker ps -a --filter 'name=kamal-proxy' --format '{{.Names}}' | grep -q kamal-proxy"; then
    echo -e "${BLUE}📋 First-time deployment detected${NC}"
    echo "Running 'kamal setup' to install Docker, kamal-proxy and configure SSL..."
    echo ""
    kamal setup
else
    echo -e "${BLUE}🔄 Running zero-downtime deployment...${NC}"
    echo ""
    kamal deploy
fi

echo ""
echo -e "${GREEN}✅ Deployment complete!${NC}"
echo ""
echo "Next steps:"
echo "  📊 Check logs: kamal app logs --follow"
echo "  📈 App status: kamal app details"
echo ""
