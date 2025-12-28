#!/bin/bash
# Function to update MySQL root password
passwordSetupOrUpdate() {
    echo "Updating MySQL root password..."

    echo "Enter the new root password for MySQL:"
    read -s root_password

    echo "Confirm the new root password for MySQL:"
    read -s confirm_password

    # Check if the passwords match
    if [ "$root_password" != "$confirm_password" ]; then
        echo "Passwords do not match. Please try again."
        passwordSetupOrUpdate
        return
    fi

    # Define the SQL command to update the root password
    mysql_command="ALTER USER 'root'@'localhost' IDENTIFIED WITH 'mysql_native_password' BY '$root_password'; FLUSH PRIVILEGES;"

    # Try updating with sudo if no current password is provided
    echo "Attempting to update root password without a current password..."
    sudo mysql -e "$mysql_command"
    
    if [ $? -eq 0 ]; then
        echo "Root password has been successfully updated."
        return
    fi

    # If sudo attempt fails, prompt for the current root password
    echo "Failed to update root password without a current password."
    echo "Enter the current root password for MySQL (leave blank if unknown):"
    read -s current_root_password

    if [ -z "$current_root_password" ]; then
        echo "No current password provided. Please ensure MySQL is accessible or try resetting the password manually."
        exit 1
    fi

    echo "Attempting to update root password with the current password..."
    mysql -u root -p"$current_root_password" -e "$mysql_command"

    if [ $? -eq 0 ]; then
        echo "Root password has been successfully updated."
    else
        echo "Error updating root password. Please ensure MySQL is running and the current password is correct."
        exit 1
    fi
}

DEFAULT_PASSWORD="root"

# Function to install MySQL
installMySQL() {

       # Check if MySQL is already installed
    if mysql --version >/dev/null 2>&1; then
        echo "MySQL is already installed. Installation aborted."
        return 1
    fi
    
    # Update package information
    sudo apt-get update

    # Install required dependencies
    sudo apt-get install -y wget lsb-release gnupg debconf-utils

    # Detect Ubuntu version codename
    UBUNTU_CODENAME=$(lsb_release -cs)

    # Default to 'jammy' for unsupported versions
    case $UBUNTU_CODENAME in
        focal|jammy)
            MYSQL_VERSION=$UBUNTU_CODENAME
            ;;
        *)
            MYSQL_VERSION="jammy"
            echo "Detected version '$UBUNTU_CODENAME' is unsupported. Using 'jammy' as a fallback."
            ;;
    esac

    # Download MySQL APT Config package
    wget -q https://dev.mysql.com/get/mysql-apt-config_0.8.23-1_all.deb -O mysql-apt-config.deb

    # Preconfigure MySQL APT repository
    echo "mysql-apt-config mysql-apt-config/select-server select mysql-8.0" | sudo debconf-set-selections
    sudo dpkg -i mysql-apt-config.deb

    # Update the MySQL repository for the correct version
    sudo sed -i "s/distro=ubuntu.*/distro=ubuntu $MYSQL_VERSION/" /etc/apt/sources.list.d/mysql.list

    # Update package lists
    sudo apt-get update

    # Install MySQL server
    sudo apt-get install -y mysql-server

    # Set root password and switch to caching_sha2_password plugin

    # Prompt user for a MySQL root password
read -s -p "Enter the MySQL root password (or press Enter to use the default): " MYSQL_ROOT_PASSWORD
echo

# Use default password if none is provided
MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD:-"$DEFAULT_PASSWORD"}

    sudo mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED WITH 'caching_sha2_password' BY '$MYSQL_ROOT_PASSWORD';"
    sudo mysql -e "FLUSH PRIVILEGES;"

    # Restart MySQL
    sudo systemctl restart mysql

    # Clean up
    rm -f mysql-apt-config.deb

    echo "MySQL installation completed successfully!"
    echo "Root password: $MYSQL_ROOT_PASSWORD"
}



# Check conditions and execute corresponding methods
if [ "${MYSQL:-false}" = true ]; then
    installMySQL
else
    echo "MYSQL installation skipped."
fi

if [ "${MYSQL_PASSWD_SETUP:-false}" = true ]; then
    passwordSetupOrUpdate
else
    echo "MySQL password setup skipped."
fi
