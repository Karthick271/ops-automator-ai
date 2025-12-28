#!/bin/bash
# Server Verification Script
# Checks all installed services and reports status

set -e

# Load server credentials
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CRED_FILE="$SCRIPT_DIR/.server_credentials"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Default values
SERVER_IP="1.2.3.4"
SERVER_USER="root"

# Load credentials
if [ -f "$CRED_FILE" ]; then
    source "$CRED_FILE"
    SERVER_IP="${IP:-$SERVER_IP}"
    SERVER_USER="${USER:-$SERVER_USER}"
fi

print_header() {
    echo ""
    echo "=========================================="
    echo "  $1"
    echo "=========================================="
    echo ""
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check SSH connection
check_ssh() {
    if ! ssh -o ConnectTimeout=5 -o BatchMode=yes "$SERVER_USER@$SERVER_IP" "echo 'OK'" >/dev/null 2>&1; then
        print_error "Cannot connect to $SERVER_USER@$SERVER_IP"
        echo ""
        echo "Run this command to add SSH key:"
        echo "  ./add_ssh_key_to_server.sh"
        echo ""
        exit 1
    fi
}

print_header "Server Verification - $SERVER_IP"

check_ssh

# 1. System Info
print_info "System Information"
ssh "$SERVER_USER@$SERVER_IP" "hostname && uname -r" | while read line; do
    echo "  $line"
done
echo ""

# 2. Java Version
echo -n "Java:         "
if ssh "$SERVER_USER@$SERVER_IP" "java -version 2>&1 | head -1" >/dev/null 2>&1; then
    VERSION=$(ssh "$SERVER_USER@$SERVER_IP" "java -version 2>&1 | head -1 | awk -F'\"' '{print \$2}'")
    print_success "Installed (version $VERSION)"
else
    print_error "Not installed"
fi

# 3. MySQL Status
echo -n "MySQL:        "
if ssh "$SERVER_USER@$SERVER_IP" "systemctl is-active mysql" >/dev/null 2>&1; then
    print_success "Running"
else
    print_warning "Not running or not installed"
fi

# 4. Tomcat Status
echo -n "Tomcat:       "
if ssh "$SERVER_USER@$SERVER_IP" "systemctl is-active tomcat" >/dev/null 2>&1; then
    print_success "Running"
else
    print_error "Not running"
fi

# 5. Listening Ports
echo ""
print_info "Listening Ports"
ssh "$SERVER_USER@$SERVER_IP" "ss -tlnp | grep -E ':8080|:8443|:3306' || echo 'No services listening'" | while read line; do
    if [[ $line == *":8080"* ]]; then
        print_success "Port 8080 (Tomcat HTTP)"
    elif [[ $line == *":8443"* ]]; then
        print_success "Port 8443 (Tomcat HTTPS)"
    elif [[ $line == *":3306"* ]]; then
        print_success "Port 3306 (MySQL)"
    else
        echo "  $line"
    fi
done

# 6. Tomcat JARs
echo ""
echo -n "Tomcat JARs:  "
JAR_COUNT=$(ssh "$SERVER_USER@$SERVER_IP" "ls -1 /opt/tomcat/latest/lib/*.jar 2>/dev/null | wc -l" || echo "0")
if [ "$JAR_COUNT" -gt "0" ]; then
    print_success "$JAR_COUNT files"
else
    print_warning "No JAR files found"
fi

# 7. SSL Certificates
echo -n "SSL Certs:    "
if ssh "$SERVER_USER@$SERVER_IP" "[ -d /etc/letsencrypt/live ] && ls /etc/letsencrypt/live/ 2>/dev/null | grep -v README" >/dev/null 2>&1; then
    CERT_COUNT=$(ssh "$SERVER_USER@$SERVER_IP" "ls -1 /etc/letsencrypt/live/ 2>/dev/null | grep -v README | wc -l")
    print_success "$CERT_COUNT certificate(s) found"
else
    print_warning "Not configured"
fi

# 8. Disk Space
echo ""
print_info "Disk Usage"
ssh "$SERVER_USER@$SERVER_IP" "df -h / | tail -1 | awk '{print \"  Used: \" \$3 \" / \" \$2 \" (\" \$5 \")\"}'"

# 9. Memory Usage
print_info "Memory Usage"
ssh "$SERVER_USER@$SERVER_IP" "free -h | grep Mem | awk '{print \"  Used: \" \$3 \" / \" \$2}'"

# Detailed mode
if [ "$1" == "--detailed" ]; then
    echo ""
    print_header "Detailed Information"

    echo "Tomcat Log (last 10 lines):"
    ssh "$SERVER_USER@$SERVER_IP" "tail -10 /opt/tomcat/latest/logs/catalina.out 2>/dev/null || echo 'Log file not found'" | sed 's/^/  /'

    echo ""
    echo "Service Status:"
    ssh "$SERVER_USER@$SERVER_IP" "systemctl status tomcat mysql --no-pager 2>/dev/null | grep -E 'Loaded|Active'" | sed 's/^/  /'
fi

echo ""
print_header "Verification Complete"

echo "To view detailed information:"
echo "  $0 --detailed"
echo ""
echo "To connect to server:"
echo "  ssh $SERVER_USER@$SERVER_IP"
echo ""
