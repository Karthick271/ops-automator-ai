#!/bin/bash


BASE_DIR=$(pwd)

# Define the source file path
UTILS_PATH="$BASE_DIR/utils"
STATIC_PATH="$BASE_DIR/static"

# Static Variables
NOTIFY_SCRIPT="/usr/local/bin/notify-service-failure.sh"
SOURCE_NOTIFY_SCRIPT="$STATIC_PATH/notify-service-failure.sh"  # Current directory location

DEFAULT_AWS_USERNAME="AKIAUP6LJZJDJHBOEZVF"  # Replace with your default AWS SMTP username
DEFAULT_AWS_PASSWORD="BD6LVIUZTaWwxtNddMXAgccUzRDtrFS7qUq3jdoVNOv5"  # Replace with your default AWS SMTP password
DEFAULT_SMTP_HOST="email-smtp.us-east-1.amazonaws.com"
# DEFAULT_SMTP_HOST="smtp.gmail.com" #for gmail server
# DEFAULT_RECIPIENT_EMAIL="beingpranesh@gmail.com"
# DEFAULT_FROM_EMAIL="nrk.karthicknrk@gmail.com"
TOMCAT_SERVICE="/etc/systemd/system/tomcat.service"
POSTFIX_CONFIG="/etc/postfix/main.cf"
AWS_CREDENTIALS="/etc/postfix/sasl_passwd"


LOG_FILE="/var/ops_log/tomcat-monitor.ops_log"
# Import utility functions from utils.sh
source "$UTILS_PATH/utils.sh"

 
 

# Function to check if a package is installed
is_installed() {
    dpkg -l | grep -q "$1"
}
# Function to find the service file path dynamically
find_service_file() {
    SERVICE_NAME=$1
    SERVICE_FILE=$(systemctl show "$SERVICE_NAME" --property=FragmentPath | cut -d'=' -f2)

    if [ -z "$SERVICE_FILE" ] || [ ! -f "$SERVICE_FILE" ]; then
        ops_log "Service file for $SERVICE_NAME not found or does not exist. Exiting."
        exit 1
    fi

    echo "$SERVICE_FILE"
}

# Function to configure the tomcat.service file correctly
systemd_monitor() {

    SERVICE_NAME=$1
    SERVICE_FILE=$(systemctl show "$SERVICE_NAME" --property=FragmentPath | cut -d'=' -f2)

    if [ -z "$SERVICE_FILE" ] || [ ! -f "$SERVICE_FILE" ]; then
        ops_log "Service file for $SERVICE_NAME not found or does not exist. Exiting."
        exit 1
    fi


    if [ ! -f "$SERVICE_FILE" ]; then
        ops_log "Tomcat service file not found at $SERVICE_FILE. Exiting."
        exit 1
    fi

    ops_log "Checking and updating Tomcat service file..."
    if ! grep -q "Restart=on-failure" "$SERVICE_FILE"; then
        ops_log "Adding Restart=on-failure to [Service] section."
        sudo sed -i '/\[Service\]/a Restart=on-failure' "$SERVICE_FILE"
    fi

    if ! grep -q "RestartSec=5" "$SERVICE_FILE"; then
        ops_log "Adding RestartSec=5 to [Service] section."
        sudo sed -i '/\[Service\]/a RestartSec=5' "$SERVICE_FILE"
    fi

    if ! grep -q "ExecStopPost=$NOTIFY_SCRIPT $SERVICE_NAME" "$SERVICE_FILE"; then
        ops_log "Adding ExecStopPost=$NOTIFY_SCRIPT to [Service] section."
        sudo sed -i "/\[Service\]/a ExecStopPost=$NOTIFY_SCRIPT $SERVICE_NAME" "$SERVICE_FILE"
    fi

    sudo systemctl daemon-reload
    sudo systemctl restart tomcat
    ops_log "Tomcat service file updated and reloaded."
}   


# Function to install required packages
install_packages() {
    ops_log "Installing required packages..."
    if is_installed "mailutils"; then
        ops_log "mailutils is already installed. Skipping installation."
    else
        ops_log "Installing mailutils..."
        sudo apt update && sudo apt install mailutils -y
    fi

    if is_installed "postfix"; then
        ops_log "postfix is already installed. Skipping installation."
    else
        ops_log "Installing postfix..."
        sudo apt install postfix -y
    fi
}

# Function to configure Postfix for AWS SES
configure_postfix() {
    ops_log "Configuring Postfix for AWS SES SMTP..."
    if grep -q "relayhost = \[$DEFAULT_SMTP_HOST\]" "$POSTFIX_CONFIG" && \
       grep -q "smtp_sasl_auth_enable = yes" "$POSTFIX_CONFIG" && \
       grep -q "smtp_sasl_password_maps = hash:$AWS_CREDENTIALS" "$POSTFIX_CONFIG"; then
        ops_log "Postfix is already configured for AWS SES. Skipping configuration."
    else
        ops_log "Adding AWS SES SMTP configuration to Postfix."
        sudo bash -c "cat >> $POSTFIX_CONFIG <<EOL
relayhost = [$DEFAULT_SMTP_HOST]:587
smtp_sasl_auth_enable = yes
smtp_sasl_password_maps = hash:$AWS_CREDENTIALS
smtp_sasl_security_options = noanonymous
smtp_sasl_mechanism_filter = plain, login
smtp_tls_security_level = encrypt
smtp_tls_CAfile = /etc/ssl/certs/ca-certificates.crt
smtp_use_tls = yes
inet_protocols = ipv4
EOL"
        sudo systemctl restart postfix
    fi

    ops_log "Setting up AWS SES credentials..."
    sudo bash -c "cat > $AWS_CREDENTIALS <<EOL
[$DEFAULT_SMTP_HOST]:587 $DEFAULT_AWS_USERNAME:$DEFAULT_AWS_PASSWORD
EOL"
    sudo chmod 600 "$AWS_CREDENTIALS"
    if [ "$(stat -c "%a" "$AWS_CREDENTIALS")" != "600" ]; then
        ops_log "Failed to set correct permissions for $AWS_CREDENTIALS."
        exit 1
    fi
    sudo postmap "$AWS_CREDENTIALS"
    sudo systemctl restart postfix
    ops_log "AWS SES credentials configured successfully."
}

# Function to copy the notification script to the target location
deploy_notification_script() {
    if [ ! -f "$SOURCE_NOTIFY_SCRIPT" ]; then
        ops_log "Source notification script not found at $SOURCE_NOTIFY_SCRIPT. Exiting."
        exit 1
    fi

    ops_log "Deploying notification script..."
    sudo cp "$SOURCE_NOTIFY_SCRIPT" "$NOTIFY_SCRIPT"
    sudo chmod +x "$NOTIFY_SCRIPT"
    ops_log "Notification script deployed to $NOTIFY_SCRIPT"
}


# Function to clean up all configurations
cleanup() {
    ops_log "Removing configurations and scripts..."
    if [ -f "$NOTIFY_SCRIPT" ]; then
        sudo rm "$NOTIFY_SCRIPT"
        ops_log "Removed notification script."
    fi
    sudo sed -i '/relayhost = \[email-smtp.us-east-1.amazonaws.com\]:587/d' "$POSTFIX_CONFIG"
    sudo systemctl daemon-reload
    ops_log "Cleanup complete."
}

OPTION=${OPTION:-1} 
case "$OPTION" in
    1)
        install_packages
        configure_postfix
        deploy_notification_script
        systemd_monitor tomcat
        ;;
    2)
        install_packages
        configure_postfix
        deploy_notification_script
        systemd_monitor mysql
        ;;
    3)
        cleanup
        ;;
    *)
        ops_log "Invalid option. Exiting."
        exit 1
        ;;
esac
