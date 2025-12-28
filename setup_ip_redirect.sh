#!/bin/bash
# IP Redirect / Port Forwarding Setup
# Redirects HTTP (80) → HTTPS (443) and forwards to Tomcat ports

set -e

SERVER_IP="${1:-1.2.3.4}"
SERVER_HOST="${2:-local.example.com}"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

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

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

print_header "IP Redirect Setup for $SERVER_HOST"

echo "Configuration:"
echo "  Server: $SERVER_HOST"
echo "  IP: $SERVER_IP"
echo ""

# Check SSH connection
print_info "Checking SSH connection..."
if ! ssh -o ConnectTimeout=5 -o BatchMode=yes root@$SERVER_IP "echo 'OK'" >/dev/null 2>&1; then
    print_error "Cannot connect to server"
    echo ""
    echo "Please add SSH key first:"
    echo "  ./add_ssh_key_to_local.sh"
    echo ""
    exit 1
fi

print_success "SSH connection successful"

# Configure IP redirect rules
print_info "Configuring IP redirect rules..."

ssh root@$SERVER_IP << 'EOF'
#!/bin/bash

# =========================================
# IP Redirect Configuration
# =========================================

echo "Setting up iptables rules..."

# Enable IP forwarding
echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
sysctl -p >/dev/null 2>&1

# Install iptables-persistent to save rules
apt-get update -qq
apt-get install -y iptables-persistent >/dev/null 2>&1

# Clear existing rules (optional - be careful!)
# iptables -F
# iptables -t nat -F

# =========================================
# Port Forwarding Rules
# =========================================

# Redirect HTTP (80) to HTTPS (443)
iptables -t nat -A PREROUTING -p tcp --dport 80 -j REDIRECT --to-port 443

# Forward port 443 to Tomcat HTTPS port 8443
iptables -t nat -A PREROUTING -p tcp --dport 443 -j REDIRECT --to-port 8443

# Allow established connections
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow HTTP and HTTPS
iptables -A INPUT -p tcp --dport 80 -j ACCEPT
iptables -A INPUT -p tcp --dport 443 -j ACCEPT

# Allow Tomcat ports
iptables -A INPUT -p tcp --dport 8080 -j ACCEPT
iptables -A INPUT -p tcp --dport 8443 -j ACCEPT

# Allow SSH
iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# =========================================
# Save Rules
# =========================================

# Save iptables rules permanently
netfilter-persistent save >/dev/null 2>&1

# Also save using iptables-save
iptables-save > /etc/iptables/rules.v4

echo "✓ IP redirect rules configured"

# =========================================
# Display Current Rules
# =========================================

echo ""
echo "Current NAT rules:"
iptables -t nat -L -n -v | grep -E "REDIRECT|DNAT|dpt:"

echo ""
echo "Current INPUT rules:"
iptables -L INPUT -n -v | grep -E "dpt:"

EOF

if [ $? -eq 0 ]; then
    print_success "IP redirect configured successfully"
else
    print_error "Failed to configure IP redirect"
    exit 1
fi

# Verify rules
print_info "Verifying redirect rules..."

ssh root@$SERVER_IP << 'EOF'
echo ""
echo "=== Port Redirect Rules ==="
iptables -t nat -L PREROUTING -n -v | grep "REDIRECT"
EOF

print_header "IP Redirect Summary"

echo "Port Forwarding Rules:"
echo "  HTTP (80)    → HTTPS (443)    → Tomcat (8443)"
echo "  Direct HTTPS (443)            → Tomcat (8443)"
echo ""

echo "Accessible Ports:"
echo "  22   - SSH"
echo "  80   - HTTP (redirects to 443)"
echo "  443  - HTTPS (forwards to 8443)"
echo "  8080 - Tomcat HTTP (direct access)"
echo "  8443 - Tomcat HTTPS (direct access)"
echo ""

echo "Testing:"
echo "  HTTP:  http://$SERVER_HOST    → https://$SERVER_HOST:8443"
echo "  HTTPS: https://$SERVER_HOST   → https://$SERVER_HOST:8443"
echo ""

echo "Rules are persistent and will survive reboot"
echo ""

print_success "IP redirect setup completed!"

echo ""
echo "Next steps:"
echo "  1. Ensure SSL certificate is installed"
echo "  2. Configure Tomcat for SSL on port 8443"
echo "  3. Test: curl -I http://$SERVER_HOST"
echo ""
