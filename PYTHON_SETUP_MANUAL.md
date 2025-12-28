# Python Application Setup Manual

## Overview
This guide explains how to manually set up a Python Flask application with Gunicorn on Ubuntu/Debian servers. The application runs as a systemd service for automatic startup and management.

## Prerequisites
- Ubuntu/Debian-based Linux server
- Root or sudo access
- Internet connection for package installation

---

## Step 1: Verify Python Installation

Check if Python3 is installed:
```bash
python3 --version
```

If not installed, install it:
```bash
sudo apt-get update
sudo apt-get install -y python3
```

---

## Step 2: Install Python Virtual Environment Package

Check if python3-venv is installed:
```bash
dpkg -l | grep python3-venv
```

If not installed, install it:
```bash
sudo apt-get update
sudo apt-get install -y python3-venv
```

---

## Step 3: Create a Dedicated User for Python Application

Create a system user named 'python' without login access:
```bash
sudo useradd -m -U -d /opt/python -s /usr/sbin/nologin python
```

**Explanation:**
- `-m`: Create home directory
- `-U`: Create a group with the same name as the user
- `-d /opt/python`: Set home directory to /opt/python
- `-s /usr/sbin/nologin`: Prevent direct login (security best practice)

Verify user creation:
```bash
id python
```

---

## Step 4: Create Application Directory Structure

Create the main directory:
```bash
sudo mkdir -p /opt/python
```

Set proper ownership:
```bash
sudo chown -R python:python /opt/python/
sudo chmod -R 755 /opt/python
```

**Permission Explanation:**
- `755`: Owner can read/write/execute, others can read/execute
- This allows the python user full control while others can read

---

## Step 5: Create Python Virtual Environment

Create the virtual environment:
```bash
sudo -u python python3 -m venv /opt/python/drive_venv
```

**Why use virtual environment?**
- Isolates project dependencies
- Prevents conflicts with system Python packages
- Makes deployment reproducible

Verify creation:
```bash
ls -la /opt/python/drive_venv/
```

You should see directories like `bin/`, `lib/`, `include/`

---

## Step 6: Deploy Your Python Application

Place your application code in:
```
/opt/python/drive-python/
```

Your project structure should look like:
```
/opt/python/
├── drive_venv/           # Virtual environment
└── drive-python/         # Your application
    ├── app.py           # Main Flask application
    ├── requirements.txt # Python dependencies
    └── [other files]
```

Ensure proper ownership:
```bash
sudo chown -R python:python /opt/python/drive-python/
```

---

## Step 7: Install Python Dependencies

Activate the virtual environment and install packages:
```bash
cd /opt/python/drive-python
source /opt/python/drive_venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
deactivate
```

**Common packages (example requirements.txt):**
```
Flask
gunicorn
[other dependencies your app needs]
```

---

## Step 8: Create Systemd Service File

Create the service file:
```bash
sudo nano /etc/systemd/system/drive_python.service
```

Add the following content:
```ini
[Unit]
Description=flask-gunicorn - PDF Convertor Service
After=network.target

[Service]
User=python
Group=python
WorkingDirectory=/opt/python/drive-python
ExecStart=/opt/python/drive_venv/bin/gunicorn --workers 3 --bind 0.0.0.0:5000 app:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

**Service Configuration Breakdown:**

### [Unit] Section
- `Description`: Human-readable description of the service
- `After=network.target`: Start service only after network is available

### [Service] Section
- `User=python`: Run service as 'python' user
- `Group=python`: Run service as 'python' group
- `WorkingDirectory`: Directory where the app runs
- `ExecStart`: Command to start the application
  - `--workers 3`: Run 3 Gunicorn worker processes
  - `--bind 0.0.0.0:5000`: Listen on all interfaces, port 5000
  - `app:app`: Module:application (app.py file, app variable)
- `Restart=always`: Auto-restart if service crashes
- `RestartSec=5`: Wait 5 seconds before restarting

### [Install] Section
- `WantedBy=multi-user.target`: Enable service at system boot

Save and exit (Ctrl+X, then Y, then Enter in nano)

---

## Step 9: Enable and Start the Service

Reload systemd to recognize new service:
```bash
sudo systemctl daemon-reload
```

Enable service to start on boot:
```bash
sudo systemctl enable drive_python.service
```

Start the service:
```bash
sudo systemctl start drive_python.service
```

---

## Step 10: Verify Service is Running

Check service status:
```bash
sudo systemctl status drive_python.service
```

**Expected output:**
```
● drive_python.service - flask-gunicorn - PDF Convertor Service
   Loaded: loaded (/etc/systemd/system/drive_python.service; enabled)
   Active: active (running) since [date/time]
   ...
```

Check if application is listening on port 5000:
```bash
sudo netstat -tlnp | grep 5000
```

Or:
```bash
sudo ss -tlnp | grep 5000
```

Test the application:
```bash
curl http://localhost:5000
```

---

## Service Management Commands

### Start the service:
```bash
sudo systemctl start drive_python.service
```

### Stop the service:
```bash
sudo systemctl stop drive_python.service
```

### Restart the service:
```bash
sudo systemctl restart drive_python.service
```

### Check service status:
```bash
sudo systemctl status drive_python.service
```

### View service logs:
```bash
sudo journalctl -u drive_python.service -f
```

### View last 100 lines of logs:
```bash
sudo journalctl -u drive_python.service -n 100
```

### Disable service (won't start on boot):
```bash
sudo systemctl disable drive_python.service
```

### Enable service (will start on boot):
```bash
sudo systemctl enable drive_python.service
```

---

## Troubleshooting

### Service won't start

1. Check logs:
```bash
sudo journalctl -u drive_python.service -n 50
```

2. Verify Python application runs manually:
```bash
cd /opt/python/drive-python
source /opt/python/drive_venv/bin/activate
python app.py
```

3. Check file permissions:
```bash
ls -la /opt/python/drive-python/
```

### Port already in use

Check what's using port 5000:
```bash
sudo lsof -i :5000
```

Kill the process or change the port in the service file.

### Permission denied errors

Ensure proper ownership:
```bash
sudo chown -R python:python /opt/python/
```

### Missing dependencies

Reinstall requirements:
```bash
source /opt/python/drive_venv/bin/activate
pip install -r /opt/python/drive-python/requirements.txt
deactivate
```

---

## Security Best Practices

1. **Dedicated User**: Always run services as dedicated users, not root
2. **No Shell Access**: Use `/usr/sbin/nologin` to prevent login
3. **Proper Permissions**: Use minimum required permissions (755 for directories)
4. **Firewall**: Configure firewall to restrict access to port 5000
5. **Reverse Proxy**: Use Nginx/Apache as reverse proxy instead of exposing Gunicorn directly

---

## Integration with Web Server (Optional)

For production, use Nginx as a reverse proxy:

```nginx
server {
    listen 80;
    server_name yourdomain.com;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

This allows:
- SSL/TLS termination
- Better performance
- Load balancing
- Security features

---

## Quick Reference Card

```bash
# Check service status
sudo systemctl status drive_python.service

# Restart after code changes
sudo systemctl restart drive_python.service

# View live logs
sudo journalctl -u drive_python.service -f

# Update dependencies
cd /opt/python/drive-python
source /opt/python/drive_venv/bin/activate
pip install -r requirements.txt
deactivate
sudo systemctl restart drive_python.service
```

---

## Additional Notes

- **Virtual Environment Path**: `/opt/python/drive_venv`
- **Application Path**: `/opt/python/drive-python`
- **Service User**: `python`
- **Service File**: `/etc/systemd/system/drive_python.service`
- **Default Port**: `5000`
- **Worker Processes**: `3`

---

## Questions or Issues?

If you encounter any problems:
1. Check the service logs first
2. Verify all file permissions
3. Ensure all dependencies are installed
4. Test the application manually before using systemd
5. Review this guide step-by-step

---

**Document Version**: 1.0
**Last Updated**: 2025-11-20
**Application**: Flask PDF Convertor Service
