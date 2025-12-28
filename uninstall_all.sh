#!/bin/bash
# Complete Uninstall Script - Remove All Installed Software
# Usage: ./uninstall_all.sh [--confirm]

set -e

RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

echo "=========================================="
echo "  Complete Server Software Removal"
echo "=========================================="
echo ""

# Check for confirmation flag
if [ "$1" != "--confirm" ]; then
    echo -e "${RED}WARNING: This will remove ALL installed software:${NC}"
    echo "  - Tomcat 9"
    echo "  - MySQL 8.0 (including all databases!)"
    echo "  - Java 17"
    echo "  - Certbot & SSL certificates"
    echo "  - All configuration files"
    echo ""
    echo -e "${YELLOW}This action CANNOT be undone!${NC}"
    echo ""
    read -p "Are you sure you want to continue? (type 'yes' to confirm): " CONFIRM

    if [ "$CONFIRM" != "yes" ]; then
        echo "Aborted."
        exit 1
    fi
fi

echo ""
echo "Starting removal process..."
echo ""

# 1. Stop all services
echo "[1/7] Stopping services..."
sudo systemctl stop tomcat 2>/dev/null || echo "  Tomcat not running"
sudo systemctl stop mysql 2>/dev/null || echo "  MySQL not running"
echo "  ✓ Services stopped"

# 2. Disable services
echo ""
echo "[2/7] Disabling services..."
sudo systemctl disable tomcat 2>/dev/null || echo "  Tomcat service not found"
sudo systemctl disable mysql 2>/dev/null || echo "  MySQL service not found"
echo "  ✓ Services disabled"

# 3. Remove Tomcat
echo ""
echo "[3/7] Removing Tomcat..."
if [ -d "/opt/tomcat" ]; then
    sudo rm -rf /opt/tomcat
    echo "  ✓ Tomcat directory removed"
fi
if [ -f "/etc/systemd/system/tomcat.service" ]; then
    sudo rm /etc/systemd/system/tomcat.service
    echo "  ✓ Tomcat service file removed"
fi
if id "tomcat" &>/dev/null; then
    sudo userdel tomcat 2>/dev/null || true
    echo "  ✓ Tomcat user removed"
fi
echo "  ✓ Tomcat completely removed"

# 4. Remove MySQL
echo ""
echo "[4/7] Removing MySQL..."
echo "  ${YELLOW}WARNING: This will delete all databases!${NC}"
sudo apt-get purge -y mysql-server mysql-client mysql-common mysql-server-core-* mysql-client-core-* 2>/dev/null || true
sudo apt-get autoremove -y 2>/dev/null || true
sudo rm -rf /etc/mysql /var/lib/mysql /var/ops_log/mysql
sudo rm -rf /etc/apt/sources.list.d/mysql.list
echo "  ✓ MySQL completely removed"

# 5. Remove Java
echo ""
echo "[5/7] Removing Java..."
sudo apt-get purge -y openjdk-17-jdk-headless openjdk-17-jdk openjdk-17-jre-headless openjdk-17-jre 2>/dev/null || true
sudo apt-get autoremove -y 2>/dev/null || true
echo "  ✓ Java removed"

# 6. Remove Certbot and SSL
echo ""
echo "[6/7] Removing Certbot and SSL certificates..."
sudo apt-get purge -y certbot python3-certbot-dns-digitalocean 2>/dev/null || true
sudo rm -rf /etc/letsencrypt
sudo rm -rf /var/lib/letsencrypt
sudo rm -rf /var/ops_log/letsencrypt
echo "  ✓ Certbot and SSL removed"

# 7. Remove APR and Tomcat Native
echo ""
echo "[7/7] Removing APR libraries and Tomcat Native..."
sudo apt-get purge -y libapr1 libapr1-dev libtcnative-1 2>/dev/null || true
sudo apt-get autoremove -y
echo "  ✓ APR libraries removed"

# Cleanup
echo ""
echo "Cleaning up..."
sudo apt-get clean
sudo systemctl daemon-reload
echo "  ✓ Cleanup complete"

echo ""
echo "=========================================="
echo -e "  ${GREEN}✓ All Software Removed Successfully!${NC}"
echo "=========================================="
echo ""
echo "Summary of removed components:"
echo "  ✓ Tomcat 9"
echo "  ✓ MySQL 8.0 (all data deleted)"
echo "  ✓ Java 17"
echo "  ✓ Certbot & SSL certificates"
echo "  ✓ APR libraries & Tomcat Native"
echo ""
echo "To reinstall, run:"
echo "  ./menu.sh full"
echo ""
