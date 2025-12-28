# Python Setup - Core Concepts & Learning Topics

## Overview
This document explains the **WHY** behind each component in the Python setup. Understanding these concepts will help you troubleshoot issues and make informed decisions.

---

## Table of Contents
1. [Linux User Management](#1-linux-user-management)
2. [File Permissions & Ownership](#2-file-permissions--ownership)
3. [Python Virtual Environments](#3-python-virtual-environments)
4. [Systemd Service Management](#4-systemd-service-management)
5. [WSGI & Gunicorn](#5-wsgi--gunicorn)
6. [Process Management](#6-process-management)
7. [Network & Ports](#7-network--ports)
8. [Linux Directory Structure](#8-linux-directory-structure)

---

## 1. Linux User Management

### Why do we create a dedicated user?

**Security Principle: Least Privilege**
- Never run applications as `root` - if compromised, attacker gets full system access
- Each application should have its own user with minimal permissions
- If the app is hacked, damage is limited to that user's permissions

### Key Concepts to Learn:

#### System Users vs Regular Users
```bash
# Regular user (can login)
sudo useradd -m -s /bin/bash john

# System user (cannot login - for services)
sudo useradd -m -s /usr/sbin/nologin python
```

**Differences:**
- System users: No shell access, used only for running services
- Regular users: Can login, have interactive shell

#### User Components
- **UID (User ID)**: Unique number identifying the user
- **GID (Group ID)**: Group the user belongs to
- **Home Directory**: User's personal directory (e.g., `/opt/python`)
- **Shell**: Command interpreter (e.g., `/bin/bash` or `/usr/sbin/nologin`)

#### Important Commands
```bash
# Check user info
id username

# See all users
cat /etc/passwd

# See all groups
cat /etc/group

# Switch to user
sudo su - username
```

### Learning Resources:
- **Topic**: Linux User and Group Management
- **Commands to master**: `useradd`, `usermod`, `userdel`, `id`, `whoami`
- **Files to understand**: `/etc/passwd`, `/etc/group`, `/etc/shadow`

---

## 2. File Permissions & Ownership

### Why does file permission matter?

**Security & Access Control**
- Controls who can read, write, or execute files
- Prevents unauthorized access or modification
- Ensures services can only access what they need

### Key Concepts to Learn:

#### Permission System
```
-rwxr-xr-x  1 python python 4096 Nov 20 10:00 app.py
 │││││││││  │   │      │
 │││││││││  │   │      └─ Group owner
 │││││││││  │   └─ File owner
 │││││││││  └─ Number of hard links
 │││││││││
 ││││││││└─ Others: execute (x)
 │││││││└── Others: read (r)
 ││││││└─── Others: write (-)
 │││││└──── Group: execute (x)
 ││││└───── Group: read (r)
 │││└────── Group: write (-)
 ││└─────── Owner: execute (x)
 │└──────── Owner: read (r)
 └───────── Owner: write (w)
```

#### Numeric Permissions
```
chmod 755 file
  │││
  ││└─ Others: r-x (4+1 = 5)
  │└── Group:  r-x (4+1 = 5)
  └─── Owner:  rwx (4+2+1 = 7)

Numbers:
4 = read (r)
2 = write (w)
1 = execute (x)
```

**Common Combinations:**
- `755`: Owner full, others read/execute (directories, scripts)
- `644`: Owner read/write, others read-only (config files)
- `600`: Owner read/write only (sensitive files)
- `700`: Owner full access only (private directories)

#### Ownership
```bash
# Change owner
sudo chown username:groupname file

# Change owner recursively
sudo chown -R username:groupname directory/

# Change only group
sudo chgrp groupname file
```

### Learning Resources:
- **Topic**: Linux File Permissions and Ownership
- **Commands to master**: `chmod`, `chown`, `chgrp`, `ls -la`, `stat`
- **Concepts**: Read/Write/Execute, Numeric vs Symbolic permissions

---

## 3. Python Virtual Environments

### Why use virtual environments?

**Problem Without Virtual Env:**
```
Project A needs: Flask 1.0
Project B needs: Flask 2.0
System Python: Only one Flask version can be installed!
```

**Solution With Virtual Env:**
```
System Python 3.x
├── venv_project_a/ (Flask 1.0)
├── venv_project_b/ (Flask 2.0)
└── venv_project_c/ (Flask 3.0)
```

### Key Concepts to Learn:

#### How Virtual Environments Work

1. **Creates isolated Python environment**
   - Separate `site-packages` directory
   - Own copy of Python binaries
   - Independent package installations

2. **Activation Changes PATH**
   ```bash
   # Before activation
   which python
   # Output: /usr/bin/python3

   # After activation
   source venv/bin/activate
   which python
   # Output: /opt/python/drive_venv/bin/python
   ```

3. **Directory Structure**
   ```
   drive_venv/
   ├── bin/           # Python binaries, pip, activate script
   ├── lib/           # Installed packages (site-packages)
   ├── include/       # C headers
   └── pyvenv.cfg     # Configuration
   ```

#### Virtual Environment Commands
```bash
# Create venv
python3 -m venv /path/to/venv

# Activate venv
source /path/to/venv/bin/activate

# Deactivate venv
deactivate

# Install packages
pip install package_name

# Save dependencies
pip freeze > requirements.txt

# Install from requirements
pip install -r requirements.txt
```

#### Requirements.txt
```
# This file lists all Python dependencies
Flask==2.3.0
gunicorn==20.1.0
requests>=2.28.0
```

### Learning Resources:
- **Topic**: Python Virtual Environments
- **Tools**: `venv`, `pip`, `virtualenv`
- **Concepts**: Dependency isolation, package management

---

## 4. Systemd Service Management

### Why do we need systemd?

**Problem Without Systemd:**
- Manual start: `python app.py` (stops when you logout)
- No auto-restart on crash
- No automatic startup on server reboot
- Difficult to manage multiple applications

**Solution With Systemd:**
- Automatic startup on boot
- Auto-restart on failure
- Centralized logging
- Resource management
- Dependency handling

### Key Concepts to Learn:

#### What is Systemd?

**Systemd** is the init system and service manager for Linux
- First process (PID 1) that starts on boot
- Manages all other processes
- Controls services, mounting, networking, etc.

#### Service Unit File Structure

```ini
[Unit]
# Metadata about the service
Description=flask-gunicorn - PDF Convertor Service
After=network.target                    # Start after network is ready
Requires=network.target                 # Needs network to function

[Service]
# How to run the service
Type=simple                             # Service type
User=python                             # Run as this user
Group=python                            # Run as this group
WorkingDirectory=/opt/python/app        # Where to run from
ExecStart=/path/to/command              # Command to start
ExecReload=/path/to/reload              # Command to reload
ExecStop=/path/to/stop                  # Command to stop
Restart=always                          # Restart policy
RestartSec=5                            # Wait 5s before restart

# Environment variables
Environment="FLASK_ENV=production"
EnvironmentFile=/path/to/env/file

# Resource limits
LimitNOFILE=65536                       # Max open files

[Install]
# When to start
WantedBy=multi-user.target              # Start in multi-user mode
```

#### Service Types
- `simple`: Main process (default)
- `forking`: Process forks and parent exits
- `oneshot`: Process exits after starting
- `notify`: Service notifies systemd when ready

#### Restart Policies
- `always`: Always restart (even on clean exit)
- `on-failure`: Restart only on failure
- `on-abnormal`: Restart on abnormal termination
- `no`: Never restart

#### Targets (Run Levels)
- `multi-user.target`: Multi-user system (no GUI) - like runlevel 3
- `graphical.target`: Multi-user with GUI - like runlevel 5
- `rescue.target`: Single-user rescue mode

#### Essential Systemd Commands
```bash
# Service management
sudo systemctl start service_name       # Start service
sudo systemctl stop service_name        # Stop service
sudo systemctl restart service_name     # Restart service
sudo systemctl reload service_name      # Reload config without restart
sudo systemctl status service_name      # Check status

# Enable/Disable
sudo systemctl enable service_name      # Start on boot
sudo systemctl disable service_name     # Don't start on boot

# System control
sudo systemctl daemon-reload            # Reload systemd configuration
sudo systemctl list-units               # List all units
sudo systemctl list-unit-files          # List all unit files

# Logs
sudo journalctl -u service_name         # View service logs
sudo journalctl -u service_name -f      # Follow logs (live)
sudo journalctl -u service_name -n 100  # Last 100 lines
sudo journalctl -u service_name --since "1 hour ago"
```

#### Service File Locations
```
/etc/systemd/system/          # Custom services (highest priority)
/usr/lib/systemd/system/      # Package-installed services
/run/systemd/system/          # Runtime services
```

### Learning Resources:
- **Topic**: Systemd and Service Management
- **Commands to master**: `systemctl`, `journalctl`
- **Files**: Service unit files (`.service`)
- **Concepts**: Init systems, process supervision, dependencies

---

## 5. WSGI & Gunicorn

### Why do we need WSGI and Gunicorn?

**Problem:**
- Flask's built-in server is for development only
- Not secure for production
- Can't handle multiple requests efficiently
- No worker process management

**Solution:**
- **WSGI**: Standard interface between web servers and Python apps
- **Gunicorn**: Production-ready WSGI server

### Key Concepts to Learn:

#### What is WSGI?

**WSGI (Web Server Gateway Interface)**
- Standard protocol for communication between web servers and Python web apps
- Like a translator between web server and your Flask/Django app

```
Client Request → Web Server (Nginx) → WSGI Server (Gunicorn) → Python App (Flask)
                 ↓                     ↓                         ↓
                 Proxy                 Process Manager           Application Logic
```

#### What is Gunicorn?

**Gunicorn (Green Unicorn)**
- Pure Python WSGI HTTP server
- Pre-fork worker model
- Manages multiple worker processes
- Handles request distribution

#### Gunicorn Architecture

```
Master Process (Gunicorn)
├── Worker Process 1 (handles requests)
├── Worker Process 2 (handles requests)
└── Worker Process 3 (handles requests)
```

#### Gunicorn Configuration

```bash
gunicorn [OPTIONS] APP_MODULE

# Common options
--workers 3                    # Number of worker processes
--bind 0.0.0.0:5000           # Address and port to bind
--timeout 120                  # Worker timeout
--worker-class sync            # Worker type (sync, async, gevent)
--access-logfile -             # Log to stdout
--error-logfile -              # Error log to stderr
--log-level info               # Logging level

# Example
gunicorn --workers 3 --bind 0.0.0.0:5000 app:app
         │           │                    │   │
         │           │                    │   └─ Application object
         │           │                    └─ Module name (app.py)
         │           └─ Listen on all interfaces, port 5000
         └─ 3 worker processes
```

#### How Many Workers?

**Formula**: `(2 × CPU_cores) + 1`

```bash
# Check CPU cores
nproc

# Example:
# 2 CPU cores → (2 × 2) + 1 = 5 workers
# 4 CPU cores → (2 × 4) + 1 = 9 workers
```

#### Worker Types

1. **Sync Workers** (default)
   - Handles one request at a time
   - Good for CPU-bound tasks
   - Simple and stable

2. **Async Workers** (gevent, eventlet)
   - Handles multiple requests per worker
   - Good for I/O-bound tasks
   - Requires compatible libraries

3. **Threading Workers** (gthread)
   - Uses threads instead of processes
   - Good for mixed workloads

#### Application Module Format

```python
# app.py
from flask import Flask

app = Flask(__name__)  # ← This is the application object

@app.route('/')
def hello():
    return 'Hello World!'

if __name__ == '__main__':
    app.run()
```

```bash
# Gunicorn looks for:
# app:app means app.py file → app object
# myapp:application means myapp.py file → application object
gunicorn app:app
```

### Learning Resources:
- **Topic**: WSGI, Gunicorn, Application Servers
- **Tools**: Gunicorn, uWSGI, mod_wsgi
- **Concepts**: Worker processes, pre-fork model, application servers vs web servers

---

## 6. Process Management

### Why understand processes?

**Essential for:**
- Troubleshooting service issues
- Understanding resource usage
- Debugging performance problems
- Managing running applications

### Key Concepts to Learn:

#### What is a Process?

**Process**: A running instance of a program
- Has unique Process ID (PID)
- Has parent process (PPID)
- Owns resources (memory, CPU, files)

#### Process Hierarchy

```
systemd (PID 1)
└── gunicorn master (PID 1234)
    ├── gunicorn worker (PID 1235)
    ├── gunicorn worker (PID 1236)
    └── gunicorn worker (PID 1237)
```

#### Process States
- **R (Running)**: Currently executing
- **S (Sleeping)**: Waiting for event
- **D (Uninterruptible sleep)**: Waiting for I/O
- **Z (Zombie)**: Terminated but not cleaned up
- **T (Stopped)**: Stopped by signal

#### Essential Process Commands

```bash
# View processes
ps aux                    # All processes
ps aux | grep python      # Filter for python processes
pstree                    # Process tree

# Top processes
top                       # Interactive process viewer
htop                      # Better version (needs install)

# Process details
ps -p 1234 -f            # Full details for PID 1234

# Find process
pgrep -f gunicorn        # Find PIDs by name
pidof gunicorn           # Get PID of process

# Kill process
kill PID                 # Graceful shutdown (SIGTERM)
kill -9 PID              # Force kill (SIGKILL)
killall gunicorn         # Kill all gunicorn processes
pkill -f gunicorn        # Kill by pattern

# Process priority
nice -n 10 command       # Start with lower priority
renice -n 5 -p PID       # Change priority of running process
```

#### Signals
```bash
# Common signals
SIGTERM (15)  # Graceful shutdown (default)
SIGKILL (9)   # Force kill (cannot be caught)
SIGHUP (1)    # Reload configuration
SIGINT (2)    # Interrupt (Ctrl+C)

# Send signal
kill -SIGHUP PID
kill -15 PID
```

#### Background Processes

```bash
# Run in background
command &

# View background jobs
jobs

# Bring to foreground
fg %1

# Send to background
bg %1

# Detach from terminal (keeps running after logout)
nohup command &
```

### Learning Resources:
- **Topic**: Linux Process Management
- **Commands to master**: `ps`, `top`, `htop`, `kill`, `pgrep`, `systemctl`
- **Concepts**: PIDs, signals, process states, daemons

---

## 7. Network & Ports

### Why understand networking?

**Essential for:**
- Configuring application to listen on correct port
- Troubleshooting connectivity issues
- Setting up firewall rules
- Understanding security implications

### Key Concepts to Learn:

#### IP Addresses

**Types:**
- `127.0.0.1` (localhost): Only accessible from the same machine
- `0.0.0.0`: Listen on ALL network interfaces
- `192.168.x.x`: Private network (LAN)
- Public IP: Accessible from internet

```bash
# Listen options
--bind 127.0.0.1:5000    # Only localhost can access
--bind 0.0.0.0:5000      # Any IP can access (if firewall allows)
--bind 192.168.1.10:5000 # Only specific IP
```

#### Ports

**Port**: A number (0-65535) identifying a specific service

**Well-known Ports:**
- 20/21: FTP
- 22: SSH
- 25: SMTP (Email)
- 53: DNS
- 80: HTTP
- 443: HTTPS
- 3306: MySQL
- 5432: PostgreSQL
- 5000: Common for Flask development
- 8080: Alternative HTTP

**Port Categories:**
- 0-1023: System/Well-known ports (need root)
- 1024-49151: Registered ports
- 49152-65535: Dynamic/Private ports

#### Check Network Connections

```bash
# Show listening ports
sudo netstat -tlnp
sudo ss -tlnp
sudo lsof -i -P -n

# Check specific port
sudo netstat -tlnp | grep :5000
sudo ss -tlnp | grep :5000
sudo lsof -i :5000

# Options explained:
# -t: TCP connections
# -l: Listening sockets
# -n: Numeric addresses (don't resolve names)
# -p: Show process/PID
```

#### Test Connectivity

```bash
# Test if port is open locally
curl http://localhost:5000

# Test if port is open remotely
telnet server_ip 5000
nc -zv server_ip 5000

# Check if service is responding
wget http://server_ip:5000
curl -I http://server_ip:5000
```

#### Firewall (UFW)

```bash
# Check firewall status
sudo ufw status

# Allow port
sudo ufw allow 5000

# Allow specific IP to port
sudo ufw allow from 192.168.1.100 to any port 5000

# Deny port
sudo ufw deny 5000

# Delete rule
sudo ufw delete allow 5000
```

### Learning Resources:
- **Topic**: Networking Basics, TCP/IP, Ports
- **Commands to master**: `netstat`, `ss`, `lsof`, `curl`, `nc`, `ufw`
- **Concepts**: IP addresses, ports, sockets, firewalls

---

## 8. Linux Directory Structure

### Why use /opt/python?

**Linux Filesystem Hierarchy Standard (FHS)**

```
/
├── /bin         # Essential user binaries
├── /boot        # Boot loader files
├── /dev         # Device files
├── /etc         # Configuration files
├── /home        # User home directories
├── /lib         # System libraries
├── /opt         # Optional/Add-on software (OUR CHOICE)
├── /root        # Root user home
├── /sbin        # System binaries
├── /tmp         # Temporary files
├── /usr         # User programs
│   ├── /usr/bin
│   ├── /usr/lib
│   └── /usr/local
└── /var         # Variable data (logs, databases)
    ├── /var/log
    └── /var/www
```

### Key Concepts to Learn:

#### Where to Install Applications?

**Option 1: /opt/** (Recommended for our setup)
- For self-contained applications
- Each app in its own directory
- Example: `/opt/python/`, `/opt/tomcat/`
- **Pros**: Organized, easy to manage, easy to remove
- **Cons**: Not in default PATH

**Option 2: /usr/local/**
- For locally compiled software
- Binaries in `/usr/local/bin`
- **Pros**: In default PATH
- **Cons**: Files scattered across directories

**Option 3: /home/username/**
- For user-specific applications
- **Pros**: No root needed
- **Cons**: Tied to user account

**Option 4: /var/www/** (for web applications)
- Traditional web server directory
- **Pros**: Convention for web apps
- **Cons**: Mixed with web server files

#### Our Structure Explained

```
/opt/python/                    # Application home
├── drive_venv/                 # Virtual environment (isolated)
│   ├── bin/                    # Python binaries, pip, gunicorn
│   ├── lib/                    # Installed packages
│   └── pyvenv.cfg
└── drive-python/               # Application code
    ├── app.py                  # Main application
    ├── requirements.txt        # Dependencies
    └── [other files]
```

**Why this structure?**
1. All Python app files in one place
2. Easy to backup (tar /opt/python)
3. Easy to remove (rm -rf /opt/python)
4. Clear ownership (python:python)
5. Separate from system Python

#### Important Directories

**Configuration:**
- `/etc/` - System-wide config files
- `/etc/systemd/system/` - Systemd service files

**Logs:**
- `/var/log/` - System logs
- `/var/log/syslog` - System log
- `journalctl -u service_name` - Service logs (systemd)

**Binaries:**
- `/bin/` - Essential commands (ls, cat, cp)
- `/usr/bin/` - User commands
- `/usr/local/bin/` - Locally installed binaries

### Learning Resources:
- **Topic**: Linux Filesystem Hierarchy Standard (FHS)
- **Commands to master**: `ls`, `cd`, `pwd`, `tree`, `du`, `df`
- **Concepts**: Directory structure, PATH environment variable

---

## Learning Path for Your Team

### Beginner Level (Week 1-2)

1. **Linux Basics**
   - Navigation: `cd`, `ls`, `pwd`
   - File operations: `cp`, `mv`, `rm`, `mkdir`
   - Viewing files: `cat`, `less`, `head`, `tail`
   - Text editing: `nano` or `vim`

2. **Permissions**
   - Understanding `ls -la` output
   - Changing permissions with `chmod`
   - Changing ownership with `chown`

3. **User Management**
   - Creating users: `useradd`
   - Checking users: `id`, `whoami`
   - Understanding `/etc/passwd`

### Intermediate Level (Week 3-4)

4. **Process Management**
   - Viewing processes: `ps`, `top`
   - Killing processes: `kill`, `pkill`
   - Understanding PIDs and signals

5. **Systemd Basics**
   - Starting/stopping services: `systemctl start/stop`
   - Viewing status: `systemctl status`
   - Viewing logs: `journalctl`

6. **Networking Basics**
   - Checking ports: `netstat`, `ss`
   - Testing connectivity: `curl`, `ping`
   - Understanding IP addresses and ports

### Advanced Level (Week 5-6)

7. **Python Environment**
   - Virtual environments: `venv`
   - Package management: `pip`
   - Requirements files

8. **Systemd Advanced**
   - Writing service files
   - Understanding service types
   - Configuring restart policies
   - Resource management

9. **Application Deployment**
   - WSGI servers (Gunicorn)
   - Reverse proxies (Nginx)
   - SSL/TLS certificates
   - Monitoring and logging

---

## Hands-On Practice Exercises

### Exercise 1: User Management
```bash
# Create a test user
sudo useradd -m -s /bin/bash testuser

# Check user details
id testuser

# Change to the user
sudo su - testuser

# Return to original user
exit
```

### Exercise 2: File Permissions
```bash
# Create a test file
touch testfile.txt

# Check permissions
ls -la testfile.txt

# Change permissions
chmod 644 testfile.txt
chmod 755 testfile.txt

# Change ownership
sudo chown testuser:testuser testfile.txt
```

### Exercise 3: Process Management
```bash
# Find all Python processes
ps aux | grep python

# Find PID of gunicorn
pgrep -f gunicorn

# View process tree
pstree -p | grep gunicorn
```

### Exercise 4: Systemd Service
```bash
# Check service status
sudo systemctl status drive_python.service

# View service file
cat /etc/systemd/system/drive_python.service

# View logs
sudo journalctl -u drive_python.service -n 50

# Follow logs in real-time
sudo journalctl -u drive_python.service -f
```

### Exercise 5: Network Testing
```bash
# Check if port 5000 is listening
sudo ss -tlnp | grep 5000

# Test locally
curl http://localhost:5000

# Check what process is using port
sudo lsof -i :5000
```

---

## Common Troubleshooting Scenarios

### Scenario 1: Service won't start

**Steps:**
1. Check service status: `sudo systemctl status drive_python.service`
2. View logs: `sudo journalctl -u drive_python.service -n 100`
3. Check if port is already in use: `sudo ss -tlnp | grep 5000`
4. Verify file permissions: `ls -la /opt/python/drive-python/`
5. Test manually: `source /opt/python/drive_venv/bin/activate && python app.py`

### Scenario 2: Permission denied errors

**Steps:**
1. Check file ownership: `ls -la /opt/python/`
2. Fix ownership: `sudo chown -R python:python /opt/python/`
3. Check permissions: Should be 755 for directories, 644 for files
4. Verify user exists: `id python`

### Scenario 3: Application crashes

**Steps:**
1. View crash logs: `sudo journalctl -u drive_python.service --since "1 hour ago"`
2. Check resource usage: `top` or `htop`
3. Verify dependencies: `source venv/bin/activate && pip list`
4. Test application manually to see full error traceback

### Scenario 4: Can't connect to application

**Steps:**
1. Verify service is running: `sudo systemctl status drive_python.service`
2. Check if listening: `sudo ss -tlnp | grep 5000`
3. Test locally: `curl http://localhost:5000`
4. Check firewall: `sudo ufw status`
5. Verify bind address in service file

---

## Summary: Why Each Component?

| Component | Why We Need It | What It Does |
|-----------|---------------|--------------|
| **Dedicated User** | Security | Limits damage if app is compromised |
| **File Permissions** | Access Control | Controls who can read/write/execute |
| **Virtual Environment** | Isolation | Prevents dependency conflicts |
| **Systemd** | Process Management | Auto-start, auto-restart, logging |
| **Gunicorn** | Production Server | Handles multiple requests efficiently |
| **Worker Processes** | Performance | Serves multiple requests in parallel |
| **/opt/ Directory** | Organization | Keeps application self-contained |
| **Port Binding** | Network Access | Makes app accessible over network |

---

## Quick Reference: Essential Commands

```bash
# User management
sudo useradd -m -s /usr/sbin/nologin username
id username

# Permissions
sudo chmod 755 directory
sudo chown -R user:group /path

# Virtual environment
python3 -m venv /path/to/venv
source /path/to/venv/bin/activate
deactivate

# Systemd
sudo systemctl start/stop/restart service_name
sudo systemctl status service_name
sudo journalctl -u service_name -f

# Process management
ps aux | grep process_name
sudo kill -15 PID
pgrep -f process_name

# Networking
sudo ss -tlnp | grep :port
curl http://localhost:port
sudo ufw allow port
```

---

## Recommended Learning Resources

### Online Courses
- **Linux Basics**: Linux Journey (linuxjourney.com)
- **Systemd**: DigitalOcean Systemd Tutorials
- **Python Deployment**: RealPython Deployment Articles

### Books
- "The Linux Command Line" by William Shotts
- "UNIX and Linux System Administration Handbook"
- "Python Web Development with Flask"

### Practice Platforms
- Linux Academy / A Cloud Guru
- DigitalOcean Tutorials
- Ubuntu Server Documentation

---

**Document Purpose**: Educational foundation for Python application deployment
**Target Audience**: DevOps beginners, developers new to Linux
**Last Updated**: 2025-11-20
