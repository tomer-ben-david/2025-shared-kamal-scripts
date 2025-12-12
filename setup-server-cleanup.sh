#!/bin/bash
# ============================================================================
# SHARED SCRIPT - DO NOT EDIT DIRECTLY IN CONSUMING REPOSITORIES
# ============================================================================
#
# ⚠️  IMPORTANT: This file is managed via git subtree from a shared repository.
#     See deploy.sh header for sync instructions.
#
# ============================================================================

# Setup automated Docker cleanup cron job on remote server
# This prevents BuildKit cache and Docker artifacts from consuming all disk space

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get server IP and service name from config
if [ ! -f .env.local ]; then
    echo -e "${YELLOW}⚠️  .env.local not found${NC}"
    exit 1
fi

if [ ! -f config/deploy.yml ]; then
    echo -e "${YELLOW}⚠️  config/deploy.yml not found${NC}"
    exit 1
fi

CONTABO_VM_IP=$(grep CONTABO_VM_IP .env.local | cut -d'=' -f2)
if [ -z "$CONTABO_VM_IP" ]; then
    echo -e "${YELLOW}⚠️  CONTABO_VM_IP not found${NC}"
    exit 1
fi

# Extract service name from deploy.yml (line: service: servicename)
SERVICE_NAME=$(grep "^service:" config/deploy.yml | sed 's/service:[[:space:]]*//' | tr -d '\r\n')
if [ -z "$SERVICE_NAME" ]; then
    echo -e "${YELLOW}⚠️  Service name not found in config/deploy.yml${NC}"
    exit 1
fi

echo -e "${BLUE}🔧 Setting up automated cleanup on ${CONTABO_VM_IP} for service: ${SERVICE_NAME}...${NC}"

# Create cleanup script on server
# Build script content with SERVICE_NAME injected
CLEANUP_SCRIPT=$(cat <<'SCRIPT_END'
#!/bin/bash
# Automated Docker cleanup for Kamal deployments
# Removes BuildKit cache and old Docker artifacts to prevent disk space issues

SERVICE_NAME='SERVICE_NAME_PLACEHOLDER'
LOG_FILE=/var/log/kamal-cleanup.log
echo "[$(date)] Starting Docker cleanup for service: ${SERVICE_NAME}..." >> $LOG_FILE

# Stop BuildKit containers
docker stop $(docker ps -q --filter 'name=buildkit') 2>/dev/null || true
docker rm $(docker ps -aq --filter 'name=buildkit') 2>/dev/null || true

# Remove BuildKit cache volumes
docker volume ls --filter 'name=buildx_buildkit' -q | xargs -r docker volume rm 2>/dev/null || true

# Prune old containers (keeps last 5)
docker ps -q -a --filter label=service=${SERVICE_NAME} --filter status=created --filter status=exited --filter status=dead | tail -n +6 | xargs -r docker rm 2>/dev/null || true

# Prune unused images
docker image prune -f --filter "label=service=${SERVICE_NAME}" 2>/dev/null || true

# Show disk usage
DISK_USAGE=$(df -h / | tail -1 | awk '{print $3 " used, " $4 " free"}')
echo "[$(date)] Cleanup complete. Disk space: $DISK_USAGE" >> $LOG_FILE
SCRIPT_END
)

# Replace placeholder with actual service name
CLEANUP_SCRIPT="${CLEANUP_SCRIPT//SERVICE_NAME_PLACEHOLDER/$SERVICE_NAME}"

# Send script to server
echo "$CLEANUP_SCRIPT" | ssh root@$CONTABO_VM_IP "cat > /usr/local/bin/kamal-cleanup.sh && chmod +x /usr/local/bin/kamal-cleanup.sh"

# Add cron job (runs daily at 3 AM)
CRON_JOB="0 3 * * * /usr/local/bin/kamal-cleanup.sh >> /var/log/kamal-cleanup.log 2>&1"

# Check if cron job already exists
if ssh root@$CONTABO_VM_IP "crontab -l 2>/dev/null | grep -q kamal-cleanup.sh"; then
    echo -e "${YELLOW}⚠️  Cleanup cron job already exists${NC}"
else
    # Add cron job
    ssh root@$CONTABO_VM_IP "(crontab -l 2>/dev/null; echo \"$CRON_JOB\") | crontab -"
    echo -e "${GREEN}✓ Added daily cleanup cron job (runs at 3 AM)${NC}"
fi

echo -e "${GREEN}✓ Server cleanup configured!${NC}"
echo ""
echo "The cleanup will:"
echo "  • Run daily at 3 AM (server time)"
echo "  • Remove BuildKit cache volumes"
echo "  • Prune old containers (keeps last 5)"
echo "  • Prune unused images"
echo "  • Log to /var/log/kamal-cleanup.log"
echo ""
echo "View logs: ssh root@$CONTABO_VM_IP 'tail -f /var/log/kamal-cleanup.log'"
