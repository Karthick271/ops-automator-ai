#!/bin/bash

# Deploy Server Setup to Remote Server
# Usage: ./deploy_remote.sh user@server-ip

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo ""
echo "========================================"
echo "   Deploy Server Setup to Server"
echo "========================================"
echo ""

# Check if server address provided
if [ $# -eq 0 ]; then
    echo -e "${YELLOW}Usage: $0 user@server-ip${NC}"
    echo ""
    echo "Example:"
    echo "  $0 root@192.168.1.100"
    echo "  $0 ubuntu@myserver.com"
    echo ""
    exit 1
fi

SERVER="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${BLUE}Server:${NC} $SERVER"
echo -e "${BLUE}Source:${NC} $SCRIPT_DIR"
echo ""

# Ask for confirmation
read -p "Deploy server setup files to $SERVER? (y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

echo ""
echo "========================================"
echo "   Step 1: Copying Files"
echo "========================================"
echo ""

# Create archive
ARCHIVE="/tmp/server_setup_$(date +%Y%m%d_%H%M%S).tar.gz"
echo "Creating archive: $ARCHIVE"
cd "$(dirname "$SCRIPT_DIR")"
tar -czf "$ARCHIVE" \
    --exclude='*.backup' \
    --exclude='.git' \
    --exclude='tomcat_jars' \
    --exclude='*.zip' \
    --exclude='*.tar.gz' \
    server_setup/

echo -e "${GREEN}✓ Archive created${NC}"
echo ""

# Copy to server
echo "Copying to server..."
scp "$ARCHIVE" "${SERVER}:/tmp/"

echo -e "${GREEN}✓ Files copied to server${NC}"
echo ""

# Clean up local archive
rm "$ARCHIVE"

echo ""
echo "========================================"
echo "   Step 2: Setting Up on Server"
echo "========================================"
echo ""

# Run setup on server
ssh "$SERVER" << 'ENDSSH'
set -e

echo "Extracting files..."
cd /tmp
ARCHIVE=$(ls -t server_setup_*.tar.gz 2>/dev/null | head -1)
if [ -z "$ARCHIVE" ]; then
    echo "Error: Archive not found"
    exit 1
fi

# Extract to /opt
sudo mkdir -p /opt
cd /opt
sudo tar -xzf /tmp/$ARCHIVE

# Set ownership and permissions
sudo chown -R $USER:$USER server_setup
cd server_setup
chmod +x *.sh

echo "✓ Files extracted to /opt/server_setup"
echo ""

# Check if jq is installed
echo "Checking for jq..."
if ! command -v jq &> /dev/null; then
    echo "Installing jq..."
    sudo apt-get update -qq
    sudo apt-get install -y jq
    echo "✓ jq installed"
else
    echo "✓ jq already installed"
fi

echo ""
echo "========================================"
echo "   Deployment Complete!"
echo "========================================"
echo ""
echo "Server setup is ready at: /opt/server_setup"
echo ""
echo "To run Java setup:"
echo "  cd /opt/server_setup"
echo "  ./menu.sh java"
echo ""
echo "Or for interactive menu:"
echo "  cd /opt/server_setup"
echo "  ./menu.sh"
echo ""

# Clean up archive
rm /tmp/$ARCHIVE

ENDSSH

echo ""
echo -e "${GREEN}========================================"
echo "   Success!"
echo "========================================${NC}"
echo ""
echo "Next steps:"
echo "  1. SSH into server: ssh $SERVER"
echo "  2. Go to directory: cd /opt/server_setup"
echo "  3. Run setup: ./menu.sh java"
echo ""
echo "Or run directly:"
echo "  ssh $SERVER 'cd /opt/server_setup && ./menu.sh java'"
echo ""
