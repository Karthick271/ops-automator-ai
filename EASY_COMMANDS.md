# Easy Commands - Super Simple Usage

## The Easiest Way - One-Line Commands

### Just Need SSL Renewal?
```bash
./setup_ssl_renew.sh
```

### Just Need Tomcat?
```bash
./init_tomcat.sh
```

### Need SSL (Certificates + Renewal)?
```bash
./setup_ssl_full.sh
```

### Interactive Menu (Choose What You Want)
```bash
./menu.sh
```

## Quick Setup Commands

### Single Component Commands

```bash
# Tomcat only
./menu.sh tomcat

# SSL certificates only
./menu.sh ssl

# SSL renewal only
./menu.sh ssl-renewal

# SSL (certificates + renewal)
./menu.sh ssl-full

# MySQL only
./menu.sh mysql

# Java only
./menu.sh java

# Monitoring only
./menu.sh monitoring
```

### Full Setup Commands

```bash
# Everything (Java + MySQL + Tomcat + SSL + Monitoring)
./menu.sh full

# Web server (Java + Tomcat + SSL)
./menu.sh web

# Minimal (Java + Tomcat)
./menu.sh minimal
```

## Using Presets Directly

```bash
# SSL renewal only
./auto_deploy.sh --preset ssl_renewal_only

# Tomcat only
./auto_deploy.sh --preset tomcat_only

# SSL certificates only
./auto_deploy.sh --preset ssl_only

# SSL full (certificates + renewal)
./auto_deploy.sh --preset ssl_full

# MySQL only
./auto_deploy.sh --preset mysql_only

# Java only
./auto_deploy.sh --preset java_only

# Monitoring only
./auto_deploy.sh --preset monitoring_only

# Full stack
./auto_deploy.sh --preset full_stack

# Web server
./auto_deploy.sh --preset web_server_only

# Minimal
./auto_deploy.sh --preset minimal
```

## Available Presets

| Preset | What It Does |
|--------|--------------|
| `ssl_renewal_only` | Setup SSL auto-renewal only ⭐ |
| `tomcat_only` | Install/reinstall Tomcat only ⭐ |
| `ssl_only` | Setup SSL certificates only |
| `ssl_full` | Setup SSL certificates + renewal |
| `mysql_only` | Install MySQL only |
| `java_only` | Install Java only |
| `monitoring_only` | Setup monitoring for Tomcat and MySQL |
| `full_stack` | Complete server with all components |
| `web_server_only` | Java web server without database |
| `minimal` | Just Java and Tomcat |

⭐ = Most commonly used

## Examples

### Scenario 1: "I just need to setup SSL renewal"
```bash
./setup_ssl_renew.sh
```
or
```bash
./menu.sh ssl-renewal
```

### Scenario 2: "I just need to reinstall Tomcat"
```bash
./init_tomcat.sh
```
or
```bash
./menu.sh tomcat
```

### Scenario 3: "I want to choose from a menu"
```bash
./menu.sh
```
Then select the option you want.

### Scenario 4: "I need SSL certificates and renewal"
```bash
./setup_ssl_full.sh
```
or
```bash
./menu.sh ssl-full
```

## Configuration

Before running, make sure your domains are configured in `server_config.json`:

```json
"ssl_config": {
  "enabled": true,
  "domains": [
    {
      "name": "yourdomain.com",
      "email": "admin@yourdomain.com",
      "renewal_email_notifications": false
    }
  ]
}
```

Or use a custom config file:
```bash
./auto_deploy.sh --config my_config.json --preset ssl_renewal_only
```

## Three Ways to Run

### 1. Simplest - Direct Scripts
```bash
./setup_ssl_renew.sh      # For SSL renewal
./init_tomcat.sh            # For Tomcat
./setup_ssl_full.sh               # For SSL (full)
```

### 2. Easy - Quick Setup Tool
```bash
./menu.sh             # Interactive menu
./menu.sh tomcat      # Direct command
./menu.sh ssl-renewal # Direct command
```

### 3. Flexible - Main Setup
```bash
./auto_deploy.sh --preset ssl_renewal_only
./auto_deploy.sh --preset tomcat_only
./auto_deploy.sh --config my_config.json --preset ssl_full
```

## Need Help?

```bash
# Show all available presets
./check_config.sh server_config.json

# Show main setup help
./auto_deploy.sh --help

# Show quick setup commands
./menu.sh tomcat --help
```

## Summary

**Most Common Tasks:**
- SSL renewal only: `./setup_ssl_renew.sh`
- Tomcat only: `./init_tomcat.sh`
- SSL full: `./setup_ssl_full.sh`
- Interactive menu: `./menu.sh`

That's it! Super simple! 🚀
