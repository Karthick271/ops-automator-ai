#!/bin/bash

BASE_DIR=$(pwd)

# Define the source file path
UTILS_PATH="$BASE_DIR/utils"
STATIC_PATH="$BASE_DIR/static"

setup_system_aliases() {
    # Variables
    ALIASES_FILE="$STATIC_PATH/bash_aliases"
    SYSTEM_ALIASES_PATH="/etc/bash_aliases"

    # Check if the aliases file exists
    if [ ! -f "$ALIASES_FILE" ]; then
        echo "Error: $ALIASES_FILE does not exist in the current directory."
        exit 1
    fi

    # Move the aliases file to the system location
    echo "Moving $ALIASES_FILE to $SYSTEM_ALIASES_PATH..."
    sudo cp "$ALIASES_FILE" "$SYSTEM_ALIASES_PATH"

    # Ensure the file is sourced in /etc/bash.bashrc
    echo "Ensuring $SYSTEM_ALIASES_PATH is sourced in /etc/bash.bashrc..."
    if ! grep -q "source $SYSTEM_ALIASES_PATH" /etc/bash.bashrc; then
        echo "source $SYSTEM_ALIASES_PATH" | sudo tee -a /etc/bash.bashrc
        echo "Added source command to /etc/bash.bashrc."
    else
        echo "$SYSTEM_ALIASES_PATH is already sourced in /etc/bash.bashrc."
    fi

    # Reload bash configuration for immediate effect
    echo "Reloading bash configuration..."
    source /etc/bash.bashrc

    # Completion message
    echo "Aliases file has been successfully moved and set up system-wide!"
}

# Call the function
setup_system_aliases
