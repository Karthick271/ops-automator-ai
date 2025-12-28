#!/bin/bash
# Uninstall Tomcat Only
# Usage: ./uninstall_tomcat_only.sh

set -e

echo "=========================================="
echo "  Tomcat Removal"
echo "=========================================="
echo ""

# Stop Tomcat
echo "[1/4] Stopping Tomcat service..."
sudo systemctl stop tomcat 2>/dev/null || echo "  Tomcat not running"

# Disable service
echo ""
echo "[2/4] Disabling Tomcat service..."
sudo systemctl disable tomcat 2>/dev/null || echo "  Service not enabled"

# Remove Tomcat directory
echo ""
echo "[3/4] Removing Tomcat directory..."
if [ -d "/opt/tomcat" ]; then
    sudo rm -rf /opt/tomcat
    echo "  ✓ Tomcat directory removed"
else
    echo "  Tomcat directory not found"
fi

# Remove service file
echo ""
echo "[4/4] Removing service file..."
if [ -f "/etc/systemd/system/tomcat.service" ]; then
    sudo rm /etc/systemd/system/tomcat.service
    sudo systemctl daemon-reload
    echo "  ✓ Service file removed"
fi

# Remove tomcat user
if id "tomcat" &>/dev/null; then
    sudo userdel tomcat 2>/dev/null || true
    echo "  ✓ Tomcat user removed"
fi

echo ""
echo "✓ Tomcat removed successfully!"
echo ""
echo "To reinstall Tomcat:"
echo "  ./menu.sh tomcat"
echo ""
