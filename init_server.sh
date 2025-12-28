#!/bin/bash
# Complete New Server Setup - DNS + SSH + Deployment
# This script handles the ENTIRE server setup workflow
# Usage: ./init_server.sh [hostname] [ip_address]

set -e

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

print_step() {
    echo -e "${BLUE}[Step $1/$2]${NC} $3"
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

# Parse arguments
if [ "$1" == "--help" ] || [ "$1" == "-h" ]; then
    echo "Complete New Server Setup Script"
    echo ""
    echo "Usage: $0 [hostname] [ip_address]"
    echo ""
    echo "Examples:"
    echo "  $0 dev 37.27.197.56"
    echo "  $0 staging 192.168.1.100"
    echo "  $0 prod 10.0.0.50"
    echo ""
    echo "This script will:"
    echo "  1. Create DNS record (subdomain.example.com)"
    echo "  2. Wait for DNS propagation"
    echo "  3. Add SSH key to server"
    echo "  4. Deploy software (optional)"
    echo "  5. Verify installation"
    echo ""
    exit 0
fi

# Get hostname and IP
if [ -z "$1" ] || [ -z "$2" ]; then
    print_error "Missing arguments"
    echo ""
    echo "Usage: $0 [hostname] [ip_address]"
    echo ""
    echo "Examples:"
    echo "  $0 dev 37.27.197.56"
    echo "  $0 staging 192.168.1.100"
    echo ""
    exit 1
fi

HOSTNAME="$1"
IP_ADDRESS="$2"
DOMAIN="example.com"
FULL_DOMAIN="${HOSTNAME}.${DOMAIN}"

# Configuration
DO_API_KEY="YOUR_DIGITALOCEAN_API_TOKEN_HERE"
SSH_KEY="ssh-ed25519 AAAAC3... your_email@example.com"

print_header "New Server Setup: $FULL_DOMAIN"

echo "Configuration:"
echo "  Hostname: $HOSTNAME"
echo "  Full Domain: $FULL_DOMAIN"
echo "  IP Address: $IP_ADDRESS"
echo ""

read -p "Proceed with setup? (y/n): " CONFIRM
if [[ ! $CONFIRM =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
fi

# ============================================
# STEP 1: CREATE DNS RECORD
# ============================================
print_step 1 5 "Creating DNS record..."

# Check if record already exists
EXISTING=$(curl -s -X GET \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $DO_API_KEY" \
  "https://api.digitalocean.com/v2/domains/$DOMAIN/records?type=A&name=$HOSTNAME")

if echo "$EXISTING" | grep -q "\"name\":\"$HOSTNAME\""; then
    print_info "DNS record already exists"

    if command -v jq &>/dev/null; then
        CURRENT_IP=$(echo "$EXISTING" | jq -r ".domain_records[] | select(.name==\"$HOSTNAME\") | .data")
        if [ "$CURRENT_IP" == "$IP_ADDRESS" ]; then
            print_success "DNS already points to correct IP"
        else
            print_info "Updating DNS record from $CURRENT_IP to $IP_ADDRESS"
            RECORD_ID=$(echo "$EXISTING" | jq -r ".domain_records[] | select(.name==\"$HOSTNAME\") | .id")

            curl -s -X PUT \
              -H "Content-Type: application/json" \
              -H "Authorization: Bearer $DO_API_KEY" \
              -d "{\"data\":\"$IP_ADDRESS\"}" \
              "https://api.digitalocean.com/v2/domains/$DOMAIN/records/$RECORD_ID" > /dev/null

            print_success "DNS record updated"
        fi
    fi
else
    # Create new DNS record
    RESPONSE=$(curl -s -X POST \
      -H "Content-Type: application/json" \
      -H "Authorization: Bearer $DO_API_KEY" \
      -d "{\"type\":\"A\",\"name\":\"$HOSTNAME\",\"data\":\"$IP_ADDRESS\",\"ttl\":3600}" \
      "https://api.digitalocean.com/v2/domains/$DOMAIN/records")

    if echo "$RESPONSE" | grep -q "\"domain_record\""; then
        print_success "DNS record created successfully"
    else
        print_error "Failed to create DNS record"
        echo "$RESPONSE"
        exit 1
    fi
fi

# ============================================
# STEP 2: WAIT FOR DNS PROPAGATION
# ============================================
print_step 2 5 "Waiting for DNS propagation..."

for i in {1..10}; do
    sleep 3
    DNS_RESULT=$(dig +short "$FULL_DOMAIN" @8.8.8.8 2>/dev/null || echo "")

    if [ "$DNS_RESULT" == "$IP_ADDRESS" ]; then
        print_success "DNS is propagating! ($DNS_RESULT)"
        break
    else
        echo -n "."
    fi

    if [ $i -eq 10 ]; then
        echo ""
        print_error "DNS not propagating yet"
        echo "You may need to wait a few more minutes"
        exit 1
    fi
done
echo ""

# ============================================
# STEP 3: ADD SSH KEY
# ============================================
print_step 3 5 "Adding SSH key to server..."

print_info "You will be prompted for the server password"
echo ""

# Try ssh-copy-id first
if command -v ssh-copy-id &>/dev/null; then
    if ssh-copy-id -o ConnectTimeout=10 -i ~/.ssh/id_ed25519.pub root@$IP_ADDRESS 2>/dev/null; then
        print_success "SSH key added via ssh-copy-id"
    else
        # Fallback to manual method
        ssh -o ConnectTimeout=10 root@$IP_ADDRESS "mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo '$SSH_KEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys" 2>/dev/null

        if [ $? -eq 0 ]; then
            print_success "SSH key added manually"
        else
            print_error "Failed to add SSH key"
            echo "Please run manually: ./add_ssh_key_to_${HOSTNAME}.sh"
            exit 1
        fi
    fi
else
    # Manual method
    ssh -o ConnectTimeout=10 root@$IP_ADDRESS "mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo '$SSH_KEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys" 2>/dev/null

    if [ $? -eq 0 ]; then
        print_success "SSH key added"
    else
        print_error "Failed to add SSH key"
        exit 1
    fi
fi

# Test SSH connection
if ssh -o ConnectTimeout=5 -o BatchMode=yes root@$IP_ADDRESS "echo 'OK'" >/dev/null 2>&1; then
    print_success "SSH connection verified"
else
    print_error "SSH connection failed"
    exit 1
fi

# ============================================
# STEP 4: DEPLOY SOFTWARE (OPTIONAL)
# ============================================
print_step 4 5 "Software deployment (optional)"

echo ""
read -p "Deploy software now? (Java, MySQL, Tomcat) (y/n): " DEPLOY_NOW

if [[ $DEPLOY_NOW =~ ^[Yy]$ ]]; then
    print_info "Deploying software..."

    # Copy files
    scp -q -r *.sh *.json *.env root@$IP_ADDRESS:/tmp/server_setup/ 2>/dev/null || mkdir -p /tmp/temp && scp -q -r *.sh *.json *.env root@$IP_ADDRESS:/tmp/temp/

    # Run installation
    ssh root@$IP_ADDRESS "cd /tmp/server_setup && chmod +x *.sh && ./auto_deploy.sh --preset minimal" || \
    ssh root@$IP_ADDRESS "cd /tmp/temp && chmod +x *.sh && ./auto_deploy.sh --preset minimal"

    print_success "Software deployed"
else
    print_info "Skipping software deployment"
    echo "To deploy later, run:"
    echo "  IP=$IP_ADDRESS ./deploy_remote_wrapper.sh --install-all"
fi

# ============================================
# STEP 5: SAVE CONFIGURATION
# ============================================
print_step 5 5 "Saving server configuration..."

# Create credentials file
cat > ".${HOSTNAME}_server_credentials" << EOF
# Server Credentials for ${FULL_DOMAIN}
# DO NOT COMMIT THIS FILE TO GIT

HOST=${FULL_DOMAIN}
IP=${IP_ADDRESS}
USER=root
SSH_PORT=22

# Usage:
# ssh \$USER@\$IP
EOF

chmod 600 ".${HOSTNAME}_server_credentials"

# Create dedicated SSH key script
cat > "add_ssh_key_to_${HOSTNAME}.sh" << EOF
#!/bin/bash
SERVER_IP="${IP_ADDRESS}"
SERVER_HOST="${FULL_DOMAIN}"
SERVER_USER="root"
SSH_KEY="ssh-ed25519 AAAAC3... your_email@example.com"

ssh-copy-id -i ~/.ssh/id_ed25519.pub \$SERVER_USER@\$SERVER_IP
EOF

chmod +x "add_ssh_key_to_${HOSTNAME}.sh"

print_success "Configuration saved"

# ============================================
# COMPLETION SUMMARY
# ============================================
print_header "Setup Complete!"

echo "Server Details:"
echo "  Domain: $FULL_DOMAIN"
echo "  IP: $IP_ADDRESS"
echo "  SSH: Configured (passwordless)"
echo ""

echo "Files Created:"
echo "  .${HOSTNAME}_server_credentials    - Server credentials"
echo "  add_ssh_key_to_${HOSTNAME}.sh      - SSH key script"
echo ""

echo "Quick Commands:"
echo "  ssh root@$FULL_DOMAIN              - Connect to server"
echo "  ssh root@$IP_ADDRESS               - Connect via IP"
echo ""

if [[ ! $DEPLOY_NOW =~ ^[Yy]$ ]]; then
    echo "To deploy software later:"
    echo "  IP=$IP_ADDRESS ./deploy_remote_wrapper.sh --install-all"
    echo ""
fi

echo "To verify server:"
echo "  IP=$IP_ADDRESS ./verify_server.sh"
echo ""

print_success "All done! Server $FULL_DOMAIN is ready to use."
