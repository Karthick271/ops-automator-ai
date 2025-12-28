# Backup Guide - CRITICAL

## ⚠️ GOLDEN RULE: NEVER Modify or Delete Without Backup!

## Timestamped Backup Format

**Always use this format:**
```bash
cp file.ext file.ext.backup-$(date +%Y%m%d-%H%M%S)
```

**Example outputs:**
- `server.xml.backup-20251201-143022`
- `system.properties.backup-20251201-120000`
- `config.json.backup-20251130-235959`

## Quick Backup Commands

### Tomcat Configuration
```bash
# server.xml (MOST IMPORTANT - SSL, connectors, ports)
cp /opt/tomcat/latest/conf/server.xml /opt/tomcat/latest/conf/server.xml.backup-$(date +%Y%m%d-%H%M%S)

# setenv.sh (CRITICAL - JVM memory, JAVA_OPTS, performance tuning)
cp /opt/tomcat/latest/bin/setenv.sh /opt/tomcat/latest/bin/setenv.sh.backup-$(date +%Y%m%d-%H%M%S)

# web.xml
cp /opt/tomcat/latest/conf/web.xml /opt/tomcat/latest/conf/web.xml.backup-$(date +%Y%m%d-%H%M%S)

# context.xml
cp /opt/tomcat/latest/conf/context.xml /opt/tomcat/latest/conf/context.xml.backup-$(date +%Y%m%d-%H%M%S)

# tomcat-users.xml
cp /opt/tomcat/latest/conf/tomcat-users.xml /opt/tomcat/latest/conf/tomcat-users.xml.backup-$(date +%Y%m%d-%H%M%S)
```

### Application Properties
```bash
# system.properties
cp system.properties system.properties.backup-$(date +%Y%m%d-%H%M%S)

# application config
cp config.json config.json.backup-$(date +%Y%m%d-%H%M%S)
```

### Entire Tomcat Directory
```bash
# Full Tomcat backup (do this before major changes)
tar -czf tomcat-backup-$(date +%Y%m%d-%H%M%S).tar.gz /opt/tomcat/latest/
```

### Application WAR Files
```bash
# Backup deployed WAR before replacement
cp /opt/tomcat/latest/webapps/app.war /opt/tomcat/latest/webapps/app.war.backup-$(date +%Y%m%d-%H%M%S)
```

## Workflow Example

### Modifying server.xml
```bash
# 1. SSH to server
ssh root@dev.example.com

# 2. Navigate to config
cd /opt/tomcat/latest/conf

# 3. CREATE BACKUP FIRST!
cp server.xml server.xml.backup-$(date +%Y%m%d-%H%M%S)

# 4. Verify backup exists
ls -la server.xml.backup-*

# 5. Now safe to modify
nano server.xml

# 6. Restart Tomcat
systemctl restart tomcat

# 7. If something breaks, restore
cp server.xml.backup-20251201-143022 server.xml
systemctl restart tomcat
```

## Why Timestamped Backups?

### Good: Timestamped
```bash
server.xml.backup-20251201-120000
server.xml.backup-20251201-130000  # New backup, old one preserved
server.xml.backup-20251201-140000  # Another backup, both old ones preserved
```
**Result**: 3 backups, can rollback to any point

### Bad: No Timestamp
```bash
server.xml.backup
server.xml.backup  # Overwrites previous backup!
server.xml.backup  # Overwrites again!
```
**Result**: Only 1 backup, lost all previous versions

## Backup Retention

### Keep These Backups
- ✓ Last 7 days of daily backups
- ✓ Last 4 weeks of weekly backups
- ✓ Before major changes (forever)
- ✓ Before SSL setup (forever)
- ✓ Before Tomcat upgrades (forever)

### Can Delete After 30 Days
- Old property file backups (if no issues)
- Temporary test backups

### NEVER Delete
- Backups before major incidents
- Backups before server migrations
- Backups before SSL changes

## Automated Backup in Scripts

All scripts should include:
```bash
#!/bin/bash
# Always backup before modifying
BACKUP_TIMESTAMP=$(date +%Y%m%d-%H%M%S)

# Backup server.xml
cp /opt/tomcat/latest/conf/server.xml \
   /opt/tomcat/latest/conf/server.xml.backup-$BACKUP_TIMESTAMP

# Verify backup created
if [ ! -f "/opt/tomcat/latest/conf/server.xml.backup-$BACKUP_TIMESTAMP" ]; then
    echo "ERROR: Backup failed!"
    exit 1
fi

# Now safe to modify
# ... modifications ...
```

## Restore from Backup

### List Available Backups
```bash
ls -lah /opt/tomcat/latest/conf/server.xml.backup-* | tail -10
```

### Restore Specific Backup
```bash
# Stop Tomcat
systemctl stop tomcat

# Restore backup
cp /opt/tomcat/latest/conf/server.xml.backup-20251201-143022 \
   /opt/tomcat/latest/conf/server.xml

# Start Tomcat
systemctl start tomcat

# Verify
systemctl status tomcat
```

### Emergency Restore (if Tomcat won't start)
```bash
# Find latest backup
LATEST_BACKUP=$(ls -t /opt/tomcat/latest/conf/server.xml.backup-* | head -1)

# Restore it
cp $LATEST_BACKUP /opt/tomcat/latest/conf/server.xml

# Restart
systemctl restart tomcat
```

## Backup Checklist

Before modifying ANY file:
- [ ] Create timestamped backup: `cp file file.backup-$(date +%Y%m%d-%H%M%S)`
- [ ] Verify backup exists: `ls -la file.backup-*`
- [ ] Document what you're changing
- [ ] Make modification
- [ ] Test changes
- [ ] If broken, restore from backup

## Common Mistakes

### ❌ DON'T DO THIS
```bash
# Bad: No backup
nano server.xml

# Bad: Overwrites old backup
cp server.xml server.xml.backup

# Bad: Deleting without backup
rm old_config.xml
```

### ✅ DO THIS
```bash
# Good: Timestamped backup
cp server.xml server.xml.backup-$(date +%Y%m%d-%H%M%S)
nano server.xml

# Good: Multiple backups preserved
cp server.xml server.xml.backup-$(date +%Y%m%d-%H%M%S)

# Good: Backup before delete
cp old_config.xml old_config.xml.backup-$(date +%Y%m%d-%H%M%S)
rm old_config.xml
```

## Remember

> **"Disk space is cheap. Downtime is expensive. Always backup."**

- Backups take 1 second
- Recovery without backup takes hours
- Lost production data is priceless
- Customer trust is irreplaceable

**ALWAYS BACKUP FIRST!**
