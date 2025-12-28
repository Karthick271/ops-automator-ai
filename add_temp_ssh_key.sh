#!/bin/bash
# Script to add temporary SSH key that auto-removes after 1 hour
# Run this on the SERVER (drivelocal.example.com) as root

SSH_KEY="ssh-ed25519 AAAAC3... your_email@example.com"
EXPIRY_TIME="1 hour"

echo "Adding temporary SSH key for automation..."

# Ensure .ssh directory exists with correct permissions
mkdir -p ~/.ssh
chmod 700 ~/.ssh
touch ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys

# Add the key if not already present
if ! grep -q "your_email@example.com" ~/.ssh/authorized_keys 2>/dev/null; then
    echo "$SSH_KEY" >> ~/.ssh/authorized_keys
    echo "✓ SSH key added successfully"
else
    echo "✓ SSH key already exists"
fi

# Create a one-time job to remove the key after 1 hour
echo "Setting up auto-removal in $EXPIRY_TIME..."

# Create removal script
cat > /tmp/remove_temp_ssh_key.sh << 'EOF'
#!/bin/bash
sed -i '/your_email@example.com/d' ~/.ssh/authorized_keys
echo "$(date): Temporary SSH key removed" >> /var/ops_log/temp_ssh_key.ops_log
EOF

chmod +x /tmp/remove_temp_ssh_key.sh

# Schedule removal using at command
if command -v at &> /dev/null; then
    echo "/tmp/remove_temp_ssh_key.sh" | at now + 1 hour
    echo "✓ Key will be auto-removed in 1 hour using 'at' command"
else
    # Fallback: use sleep in background
    (sleep 3600 && /tmp/remove_temp_ssh_key.sh) &
    echo "✓ Key will be auto-removed in 1 hour using background process"
fi

echo ""
echo "=========================================="
echo "  SSH Key Setup Complete"
echo "=========================================="
echo "Key will expire in: $EXPIRY_TIME"
echo "To manually remove the key before expiry:"
echo "  sed -i '/your_email@example.com/d' ~/.ssh/authorized_keys"
echo ""
