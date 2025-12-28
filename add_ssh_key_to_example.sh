#!/bin/bash
# Template: Add SSH key to server
# Copy this file and replace SERVER_IP, SERVER_HOST with your values

SERVER_IP="YOUR_SERVER_IP"           # Example: 37.27.197.56
SERVER_HOST="YOUR_SERVER_HOST"       # Example: dev.example.com
SERVER_USER="root"

echo "=========================================="
echo "  Adding SSH Key to $SERVER_HOST"
echo "=========================================="
echo ""
echo "Server: $SERVER_HOST ($SERVER_IP)"
echo "User: $SERVER_USER"
echo ""
echo "You will be prompted for the server password..."
echo ""

# Copy SSH public key to server
ssh-copy-id -i ~/.ssh/id_ed25519.pub $SERVER_USER@$SERVER_IP

if [ $? -eq 0 ]; then
    echo ""
    echo "✓ SSH key added successfully!"
    echo ""
    echo "Testing connection..."
    ssh -o StrictHostKeyChecking=no $SERVER_USER@$SERVER_IP "echo '✓ SSH connection working!'; hostname; whoami"
    echo ""
    echo "You can now connect without password:"
    echo "  ssh $SERVER_USER@$SERVER_IP"
    echo "  ssh $SERVER_USER@$SERVER_HOST"
    echo ""
else
    echo ""
    echo "✗ Failed to add SSH key"
    exit 1
fi
