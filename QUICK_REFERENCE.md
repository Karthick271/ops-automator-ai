# Quick Reference - New Setup System

## What Changed?

### Before (Old System)
- Hardcoded for MyServerSetup only
- Edit script variables every time
- One domain per setup
- Can't disable SSL renewal emails
- Duplicate code blocks

### After (New System)
- Works for any client
- JSON configuration files
- Multiple domains at once
- Per-domain email control
- Clean, organized code

## Installation Commands

### Most Common Use Cases

```bash
# 1. Full server setup (Java + MySQL + Tomcat + SSL)
./auto_deploy.sh --preset full_stack

# 2. Just web server (Java + Tomcat + SSL)
./auto_deploy.sh --preset web_server_only

# 3. Minimal setup (Java + Tomcat only)
./auto_deploy.sh --preset minimal

# 4. Custom client configuration
./auto_deploy.sh --config client_xyz.json

# 5. Show help
./auto_deploy.sh --help
```

## Quick Config Templates

### Template 1: Full Production Server

```json
{
  "server_info": {
    "project_name": "YOUR_PROJECT_NAME",
    "environment": "production"
  },
  "installation": {
    "java": true,
    "mysql": true,
    "mysql_password_setup": true,
    "tomcat": true,
    "tomcat_lib_jars": true,
    "ssl": true,
    "ssl_renewal": true
  },
  "monitoring": {
    "tomcat_monitor": true,
    "mysql_monitor": true
  },
  "ssl_config": {
    "enabled": true,
    "domains": [
      {
        "name": "YOURDOMAIN.COM",
        "email": "admin@YOURDOMAIN.COM",
        "enable_renewal": true,
        "renewal_email_notifications": true
      }
    ]
  }
}
```

### Template 2: Web Server Only (No Database)

```json
{
  "server_info": {
    "project_name": "YOUR_PROJECT_NAME",
    "environment": "production"
  },
  "installation": {
    "java": true,
    "tomcat": true,
    "tomcat_lib_jars": true,
    "ssl": true,
    "ssl_renewal": true
  },
  "monitoring": {
    "tomcat_monitor": true
  },
  "ssl_config": {
    "enabled": true,
    "domains": [
      {
        "name": "YOURDOMAIN.COM",
        "email": "admin@YOURDOMAIN.COM",
        "enable_renewal": true,
        "renewal_email_notifications": false
      }
    ]
  }
}
```

### Template 3: Multiple Domains

```json
{
  "installation": {
    "java": true,
    "tomcat": true,
    "ssl": true,
    "ssl_renewal": true
  },
  "ssl_config": {
    "enabled": true,
    "domains": [
      {
        "name": "example.com",
        "email": "admin@example.com",
        "renewal_email_notifications": true
      },
      {
        "name": "www.example.com",
        "email": "admin@example.com",
        "renewal_email_notifications": true
      },
      {
        "name": "api.example.com",
        "email": "admin@example.com",
        "renewal_email_notifications": false
      }
    ]
  }
}
```

## Comparison Table

| Feature | Old Script | New Script |
|---------|-----------|------------|
| Configuration | Edit script variables | JSON files |
| Multi-client | No | Yes |
| Multi-domain SSL | No | Yes |
| SSL email control | No | Yes, per-domain |
| Presets | No | 4 presets included |
| Installation order | Fixed | Customizable |
| Duplicate code | Yes (MYSQL_MONITOR) | No |
| Help command | No | Yes (--help) |
| Confirmation prompt | No | Yes |
| Summary report | Basic | Detailed |

## SSL Email Notifications

### Enable SSL renewal emails:
```json
{
  "name": "production.com",
  "renewal_email_notifications": true
}
```

### Disable SSL renewal emails (for internal/staging):
```json
{
  "name": "staging.internal.com",
  "renewal_email_notifications": false
}
```

## File Structure

```
server_setup/
├── auto_deploy.sh          # New flexible setup script
├── main_setup.sh              # Old script (still works)
├── main_setup.sh.backup       # Backup of old script
├── server_config.json         # Default configuration
├── SETUP_GUIDE.md            # Complete documentation
├── QUICK_REFERENCE.md        # This file
├── examples/
│   ├── client1_config.json
│   ├── my_server_setup_config.json
│   └── no_ssl_email_config.json
└── [other installation scripts...]
```

## Common Workflows

### Workflow 1: New Client Setup

1. Copy example config:
   ```bash
   cp examples/client1_config.json my_client_config.json
   ```

2. Edit the config:
   ```bash
   nano my_client_config.json
   # Update: project_name, domains, emails
   ```

3. Run setup:
   ```bash
   ./auto_deploy.sh --config my_client_config.json
   ```

### Workflow 2: Quick Test Server

```bash
./auto_deploy.sh --preset minimal
```

### Workflow 3: Staging Without SSL Emails

1. Create config with `renewal_email_notifications: false`
2. Run: `./auto_deploy.sh --config staging.json`

## Tips

1. **Always test configs first** - The script shows what will be installed before proceeding
2. **Keep client configs separate** - Create a `configs/` directory
3. **Use version control** - Track your JSON configs in git
4. **Start with presets** - Modify examples instead of starting from scratch
5. **Backup before changes** - The script automatically backs up the old version

## Getting Help

```bash
# Show all options
./auto_deploy.sh --help

# Check if jq is installed
which jq

# Install jq if needed
sudo apt-get install jq

# Validate JSON config
jq . your_config.json
```

## Examples Directory

Check `examples/` for:
- Full production setup
- MyServerSetup-specific setup
- No-email-notification setup
- Multi-domain configurations

## Next Steps

1. Review [SETUP_GUIDE.md](SETUP_GUIDE.md) for detailed documentation
2. Check examples in `examples/` directory
3. Create your own config based on a template
4. Test with `--preset` first
5. Deploy your custom configuration
