#!/bin/bash
# Remote Server Deployment Automation
# Automatically checks SSH, deploys, and installs software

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
REMOTE_DIR="/home/soft/server_setup"

# Load credentials if file exists
if [ -f "$CRED_FILE" ]; then
    source "$CRED_FILE"
    SERVER_IP="${IP:-$SERVER_IP}"
    SERVER_USER="${USER:-$SERVER_USER}"
fi

#==========================================
# FUNCTIONS
#==========================================

print_header() {
    echo ""
    echo "=========================================="
    echo "  $1"
    echo "=========================================="
    echo ""
}

print_step() {
    echo -e "${BLUE}[$1/$2]${NC} $3"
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

# Step 1: Check SSH Connection
check_ssh() {
    print_step 1 5 "Checking SSH connection to $SERVER_USER@$SERVER_IP"

    if ssh -o ConnectTimeout=5 -o BatchMode=yes "$SERVER_USER@$SERVER_IP" "echo 'SSH OK'" >/dev/null 2>&1; then
        print_success "SSH connection successful"
        return 0
    else
        print_error "SSH connection failed"
        print_warning "SSH key not configured or connection refused"
        echo ""
        echo "Run this command to add SSH key:"
        echo "  ./add_ssh_key_to_server.sh"
        echo ""
        return 1
    fi
}

# Step 2: Copy files to server
deploy_files() {
    print_step 2 5 "Deploying files to server"

    # Create remote directory
    ssh "$SERVER_USER@$SERVER_IP" "mkdir -p $REMOTE_DIR" || {
        print_error "Failed to create remote directory"
        return 1
    }

    # Copy scripts and configs
    scp -q *.sh *.json *.env "$SERVER_USER@$SERVER_IP:$REMOTE_DIR/" 2>/dev/null || true

    # Copy static files
    scp -q -r static "$SERVER_USER@$SERVER_IP:$REMOTE_DIR/" 2>/dev/null || true

    # Copy tomcat jars if they exist
    if [ -d "tomcat_jars" ]; then
        scp -q -r tomcat_jars "$SERVER_USER@$SERVER_IP:$REMOTE_DIR/" 2>/dev/null || true
    fi

    # Make scripts executable
    ssh "$SERVER_USER@$SERVER_IP" "cd $REMOTE_DIR && chmod +x *.sh" || {
        print_error "Failed to set executable permissions"
        return 1
    }

    print_success "Files deployed successfully"
    return 0
}

# Step 3: Install software
install_software() {
    local preset="$1"
    print_step 3 5 "Installing software (preset: $preset)"

    ssh "$SERVER_USER@$SERVER_IP" "cd $REMOTE_DIR && echo 'y' | ./auto_deploy.sh --preset $preset" || {
        print_error "Installation failed"
        return 1
    }

    print_success "Software installed successfully"
    return 0
}

# Step 4: Verify installation
verify_installation() {
    print_step 4 5 "Verifying installation"

    # Check Java
    if ssh "$SERVER_USER@$SERVER_IP" "java -version" >/dev/null 2>&1; then
        print_success "Java installed"
    else
        print_warning "Java not found"
    fi

    # Check Tomcat
    if ssh "$SERVER_USER@$SERVER_IP" "systemctl is-active tomcat" >/dev/null 2>&1; then
        print_success "Tomcat running"
    else
        print_warning "Tomcat not running"
    fi

    # Check MySQL
    if ssh "$SERVER_USER@$SERVER_IP" "systemctl is-active mysql" >/dev/null 2>&1; then
        print_success "MySQL running"
    else
        print_warning "MySQL not running (may not be installed)"
    fi

    return 0
}

# Step 5: Show status
show_status() {
    print_step 5 5 "Deployment complete!"
    echo ""
    echo "Server: $SERVER_USER@$SERVER_IP"
    echo "Remote directory: $REMOTE_DIR"
    echo ""
    echo "To connect to server:"
    echo "  ssh $SERVER_USER@$SERVER_IP"
    echo ""
    echo "To verify services:"
    echo "  ./verify_server.sh"
    echo ""
}

#==========================================
# MAIN SCRIPT
#==========================================

print_header "Remote Server Deployment"

# Parse arguments
PRESET="minimal"
case "$1" in
    --install-all|--full)
        PRESET="full_stack"
        ;;
    --install-java)
        PRESET="java_only"
        ;;
    --install-mysql)
        PRESET="mysql_only"
        ;;
    --install-tomcat)
        PRESET="tomcat_only"
        ;;
    --install-ssl)
        PRESET="ssl_full"
        ;;
    --minimal)
        PRESET="minimal"
        ;;
    --help|-h)
        echo "Usage: $0 [OPTION]"
        echo ""
        echo "Options:"
        echo "  --install-all     Install everything (Java, MySQL, Tomcat, SSL)"
        echo "  --install-java    Install Java only"
        echo "  --install-mysql   Install MySQL only"
        echo "  --install-tomcat  Install Tomcat only"
        echo "  --install-ssl     Install SSL certificates"
        echo "  --minimal         Install Java + Tomcat (default)"
        echo "  --help            Show this help"
        echo ""
        echo "Examples:"
        echo "  $0 --install-all     # Full installation"
        echo "  $0 --minimal         # Minimal installation"
        echo ""
        exit 0
        ;;
    *)
        if [ -n "$1" ]; then
            print_warning "Unknown option: $1 (using minimal preset)"
        fi
        ;;
esac

echo "Installation preset: $PRESET"
echo "Target server: $SERVER_USER@$SERVER_IP"
echo ""

# Execute deployment steps
check_ssh || exit 1
deploy_files || exit 1
install_software "$PRESET" || exit 1
verify_installation
show_status

print_success "Deployment completed successfully!"
