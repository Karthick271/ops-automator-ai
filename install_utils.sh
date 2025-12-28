#!/bin/bash

# Define the source and destination paths
# Get the current directory
BASE_DIR=$(pwd)

# Define the source file path
SOURCE_FILE="$BASE_DIR/utils/common.sh"
DESTINATION_DIR="/usr/local/lib/scripts"
DESTINATION_FILE="$DESTINATION_DIR/utils.sh"

# Ensure the destination directory exists
if [ ! -d "$DESTINATION_DIR" ]; then
    echo "Destination directory $DESTINATION_DIR does not exist. Creating it now..."
    sudo mkdir -p "$DESTINATION_DIR"
    if [ $? -ne 0 ]; then
        echo "Failed to create destination directory. Exiting."
        exit 1
    fi
    echo "Destination directory created."
fi

# Copy the file to the destination directory
echo "Copying $SOURCE_FILE to $DESTINATION_FILE..."
sudo cp "$SOURCE_FILE" "$DESTINATION_FILE"
if [ $? -ne 0 ]; then
    echo "Failed to copy $SOURCE_FILE to $DESTINATION_DIR. Exiting."
    exit 1
fi
echo "File copied successfully."

# Make the script executable
echo "Setting executable permissions for $DESTINATION_FILE..."
sudo chmod +x "$DESTINATION_FILE"
if [ $? -ne 0 ]; then
    echo "Failed to set executable permissions. Exiting."
    exit 1
fi
echo "Executable permissions set successfully."

# Add the directory to the PATH in ~/.bashrc or ~/.zshrc
if [[ "$SHELL" == */bash ]]; then
    SHELL_CONFIG="$HOME/.bashrc"
elif [[ "$SHELL" == */zsh ]]; then
    SHELL_CONFIG="$HOME/.zshrc"
else
    echo "Unsupported shell. Please add $DESTINATION_DIR to your PATH manually."
    exit 1
fi

# Add the directory to PATH if not already present
if ! grep -q "export PATH=\$PATH:$DESTINATION_DIR" "$SHELL_CONFIG"; then
    echo "Adding $DESTINATION_DIR to PATH in $SHELL_CONFIG..."
    echo "export PATH=\$PATH:$DESTINATION_DIR" >> "$SHELL_CONFIG"
    echo "PATH updated. Please restart your shell or run 'source $SHELL_CONFIG' to apply changes."
else
    echo "$DESTINATION_DIR is already in PATH."
fi

echo "Setup complete. You can now use utils.sh globally."


# Function to set up iptables rules and persist them
setup_iptables() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - Configuring iptables..."

    # Check and add rule for HTTP (port 80)
    if ! sudo iptables -t nat -C PREROUTING -p tcp --dport 80 -j REDIRECT --to-port 8080 2>/dev/null; then
        sudo iptables -t nat -A PREROUTING -p tcp --dport 80 -j REDIRECT --to-port 8080
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Rule added for HTTP (port 80)."
    else
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Rule for HTTP (port 80) already exists. Skipping."
    fi

    # Check and add rule for HTTPS (port 443)
    if ! sudo iptables -t nat -C PREROUTING -p tcp --dport 443 -j REDIRECT --to-port 8443 2>/dev/null; then
        sudo iptables -t nat -A PREROUTING -p tcp --dport 443 -j REDIRECT --to-port 8443
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Rule added for HTTPS (port 443)."
    else
        echo "$(date '+%Y-%m-%d %H:%M:%S') - Rule for HTTPS (port 443) already exists. Skipping."
    fi

    # Ensure the iptables rules are persisted
    sudo mkdir -p /etc/iptables
    sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null
    sudo ip6tables-save | sudo tee /etc/iptables/rules.v6 > /dev/null

    echo "$(date '+%Y-%m-%d %H:%M:%S') - iptables configuration completed."
}

# Set up iptables rules
setup_iptables
