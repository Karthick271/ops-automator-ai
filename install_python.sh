#!/bin/bash

# Global Variables
VENV_DIR="/opt/python/drive_venv"
PROJECT_PATH="/opt/python/drive-python/requirements.txt"
SERVICE_FILE="/etc/systemd/system/drive_python.service"

# Check if python3 is available
if ! python3 --version > /dev/null 2>&1; then
    echo "Python3 is not found. Please install it or adjust the script to use the available Python version."
    exit 1
fi

# Check if python3-venv is installed and install it if not
if ! dpkg -l | grep -q python3-venv; then
    sudo apt-get update
    sudo apt-get install -y python3-venv
fi

# Check if the user named 'python' exists, if not, create it
if ! id "python" &>/dev/null; then
    sudo useradd -m -U -d /opt/python -s /usr/sbin/nologin python
fi

# Ensure the directory /opt/python exists
if [ ! -d "/opt/python" ]; then
    sudo mkdir -p /opt/python
fi

# Change the ownership of the python installation directory
sudo chown -R python:python /opt/python/
sudo chmod -R 755 /opt/python

# Check if the virtual environment exists, if not, create it
if [ ! -d "$VENV_DIR" ]; then
    echo "Creating virtual environment in $VENV_DIR..."
    python3 -m venv $VENV_DIR
fi

# Activate virtual environment and install required pip modules
if [ -f "$PROJECT_PATH" ]; then
    echo "requirements.txt found. Installing dependencies..."
    source $VENV_DIR/bin/activate
    pip install --upgrade pip
    pip install -r $PROJECT_PATH
    deactivate
else
    echo "requirements.txt not found. Skipping dependency installation."
fi

# Check if the service file already exists
if [ ! -f "$SERVICE_FILE" ]; then

    # Create systemd service file for the app
    cat <<EOL | sudo tee $SERVICE_FILE
[Unit]
Description=flask-gunicorn - PDF Convertor Service
After=network.target

[Service]
User=python
Group=python
WorkingDirectory=/opt/python/drive-python
ExecStart=$VENV_DIR/bin/gunicorn --workers 3 --bind 0.0.0.0:5000 app:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOL

    echo "Service file created: $SERVICE_FILE"
else
    echo "Service file $SERVICE_FILE already exists. Skipping creation."
fi

# Reload systemd daemon and enable the service
sudo systemctl daemon-reload
sudo systemctl enable drive_python.service
echo "Systemd service drive_python is enabled and ready to start."

echo "Setup completed successfully. Use 'sudo systemctl start drive_python' to start the service."
