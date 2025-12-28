# Tomcat Troubleshooting Guide

## Order of Investigation (Most Common → Least Common)

Follow this order EVERY TIME. Don't skip steps.

---

## Step 1: Check Tomcat Status (ALWAYS START HERE)

```bash
ssh root@<server> 'systemctl status tomcat'
```

**Look for:**
- `Active: active (running)` = Tomcat is running
- `Active: inactive (dead)` = Tomcat is stopped
- `Active: failed` = Tomcat crashed/failed to start

**If running but having issues** → Go to Step 2
**If stopped/failed** → Go to Step 2

---

## Step 2: Check Tomcat Logs (90% OF ISSUES FOUND HERE)

```bash
# Check last 100 lines
ssh root@<server> 'tail -100 /opt/tomcat/latest/logs/catalina.out'

# Follow logs in real-time
ssh root@<server> 'tail -f /opt/tomcat/latest/logs/catalina.out'

# Search for errors
ssh root@<server> 'grep -i "error\|exception\|severe" /opt/tomcat/latest/logs/catalina.out | tail -50'
```

### Common Errors in Logs

#### SSL Certificate Errors
```
java.io.FileNotFoundException: Configured file [/etc/letsencrypt/live/...] does not exist
cannot create new ssl
SSL_ERROR_SYSCALL
```
**Fix**: Check certificate permissions (see Step 3)

#### Port Already in Use
```
Address already in use (Bind failed)
java.net.BindException: Address already in use
```
**Fix**:
```bash
# Find process using port
ssh root@<server> 'netstat -tulpn | grep 8080'
# Kill it if needed
ssh root@<server> 'kill -9 <PID>'
```

#### OutOfMemoryError
```
java.lang.OutOfMemoryError: Java heap space
```
**Fix**: Increase memory in `setenv.sh` (see Step 6)

#### ClassNotFoundException / NoClassDefFoundError
```
java.lang.ClassNotFoundException
java.lang.NoClassDefFoundError
```
**Fix**: Missing JAR files in lib directory

#### Webapp Deployment Failed
```
SEVERE [main] org.apache.catalina.startup.HostConfig.deployWAR Error deploying
```
**Fix**: Deploy new WAR file (see Step 5)

---

## Step 3: Check Tomcat User Permissions (VERY COMMON ISSUE)

```bash
# Check ownership of Tomcat directory
ssh root@<server> 'ls -la /opt/tomcat/latest/ | head -20'

# Check conf directory
ssh root@<server> 'ls -la /opt/tomcat/latest/conf/'

# Check webapps directory
ssh root@<server> 'ls -la /opt/tomcat/latest/webapps/'

# Check logs directory
ssh root@<server> 'ls -la /opt/tomcat/latest/logs/'
```

**Should see:**
```
drwxr-xr-x tomcat tomcat
-rw-r--r-- tomcat tomcat
```

**If owned by root or wrong user:**
```bash
# Fix ownership
ssh root@<server> 'chown -R tomcat:tomcat /opt/tomcat/latest/'

# Restart Tomcat
ssh root@<server> 'systemctl restart tomcat'
```

**Common permission issues:**
- `server.xml` owned by root → Tomcat can't read config
- `webapps/` owned by root → Can't deploy applications
- `logs/` owned by root → Can't write logs
- SSL certificate files not readable → SSL fails

---

## Step 4: Check Journal Logs (RARE - Only if catalina.out Empty)

```bash
# Check systemd journal
ssh root@<server> 'journalctl -u tomcat -n 100 --no-pager'

# Follow journal in real-time
ssh root@<server> 'journalctl -u tomcat -f'

# Check today's logs only
ssh root@<server> 'journalctl -u tomcat --since today --no-pager'
```

**Use this when:**
- `catalina.out` is empty
- Tomcat service won't start at all
- systemd service configuration issues

---

## Step 5: Webapp Crash Issues

### Symptoms
- Application returns 500 errors
- Application won't load
- Specific features broken
- Logs show application exceptions

### Solution: Deploy New Build

```bash
# 1. BACKUP old WAR first!
ssh root@<server> 'cd /opt/tomcat/latest/webapps && cp app.war app.war.backup-$(date +%Y%m%d-%H%M%S)'

# 2. Stop Tomcat
ssh root@<server> 'systemctl stop tomcat'

# 3. Remove old deployment
ssh root@<server> 'rm -rf /opt/tomcat/latest/webapps/app /opt/tomcat/latest/webapps/app.war'

# 4. Upload new WAR
scp app.war root@<server>:/opt/tomcat/latest/webapps/

# 5. Fix permissions
ssh root@<server> 'chown tomcat:tomcat /opt/tomcat/latest/webapps/app.war'

# 6. Start Tomcat
ssh root@<server> 'systemctl start tomcat'

# 7. Watch deployment
ssh root@<server> 'tail -f /opt/tomcat/latest/logs/catalina.out'
```

---

## Step 6: Memory and JVM Issues (Check setenv.sh)

### Check Current Memory Settings

```bash
ssh root@<server> 'cat /opt/tomcat/latest/bin/setenv.sh'
```

### Common setenv.sh Configuration

```bash
# BACKUP FIRST!
ssh root@<server> 'cp /opt/tomcat/latest/bin/setenv.sh /opt/tomcat/latest/bin/setenv.sh.backup-$(date +%Y%m%d-%H%M%S)'

# Edit setenv.sh
ssh root@<server> 'nano /opt/tomcat/latest/bin/setenv.sh'
```

**Typical settings:**
```bash
#!/bin/bash
# JVM Memory Settings
CATALINA_OPTS="-Xms512m -Xmx2048m"

# GC Logging
CATALINA_OPTS="$CATALINA_OPTS -XX:+UseG1GC"
CATALINA_OPTS="$CATALINA_OPTS -XX:+PrintGCDetails"
CATALINA_OPTS="$CATALINA_OPTS -Xloggc:/opt/tomcat/latest/logs/gc.log"

# Heap Dump on OutOfMemoryError
CATALINA_OPTS="$CATALINA_OPTS -XX:+HeapDumpOnOutOfMemoryError"
CATALINA_OPTS="$CATALINA_OPTS -XX:HeapDumpPath=/opt/tomcat/latest/logs/"

export CATALINA_OPTS
```

**Memory Guidelines:**
- Small app: `-Xms512m -Xmx1024m`
- Medium app: `-Xms1024m -Xmx2048m`
- Large app: `-Xms2048m -Xmx4096m`

**After changing setenv.sh:**
```bash
ssh root@<server> 'systemctl restart tomcat'
```

---

## Step 7: Kill Java Process (LAST RESORT - VERY RARE)

**⚠️ WARNING: Only use in emergency! Can cause data corruption.**

### When to Use
- Tomcat won't stop with `systemctl stop tomcat`
- Process is hung/frozen
- Multiple restart attempts failed

### How to Kill

```bash
# Check if Java is running
ssh root@<server> 'ps aux | grep java'

# Try graceful stop first
ssh root@<server> 'systemctl stop tomcat'
sleep 10

# If still running, force kill
ssh root@<server> 'killall -9 java'

# Start Tomcat
ssh root@<server> 'systemctl start tomcat'

# Watch startup
ssh root@<server> 'tail -f /opt/tomcat/latest/logs/catalina.out'
```

**After killing:**
- Check logs for corruption
- Verify all applications deployed correctly
- Test all functionality

---

## Quick Reference Commands

### Status Checks
```bash
# Tomcat status
systemctl status tomcat

# Check ports
netstat -tulpn | grep -E "8080|8443"

# Check Java process
ps aux | grep java

# Check disk space
df -h

# Check memory
free -m
```

### Log Locations
```bash
# Main log
/opt/tomcat/latest/logs/catalina.out

# Access logs
/opt/tomcat/latest/logs/localhost_access_log.*.txt

# Application logs
/opt/tomcat/latest/logs/<app-name>.log

# GC logs (if enabled)
/opt/tomcat/latest/logs/gc.log
```

### Common Fixes
```bash
# Fix permissions
chown -R tomcat:tomcat /opt/tomcat/latest/

# Restart Tomcat
systemctl restart tomcat

# Clear temp files
rm -rf /opt/tomcat/latest/temp/*
rm -rf /opt/tomcat/latest/work/*

# Check configuration syntax
/opt/tomcat/latest/bin/catalina.sh configtest
```

---

## Troubleshooting Flowchart

```
START
  ↓
Is Tomcat running?
  ├─ YES → Check catalina.out logs (Step 2)
  └─ NO  → Check systemctl status (Step 1)
           ↓
       Check catalina.out logs (Step 2)
           ↓
       Found errors?
       ├─ SSL errors → Fix permissions (Step 3)
       ├─ Port errors → Kill conflicting process
       ├─ Memory errors → Increase in setenv.sh (Step 6)
       ├─ Permission errors → chown to tomcat (Step 3)
       ├─ Webapp errors → Deploy new build (Step 5)
       └─ No errors → Check journal logs (Step 4)
           ↓
       Still not working?
           ↓
       Kill Java process (Step 7) - LAST RESORT
```

---

## Prevention Best Practices

1. **Always backup before changes**
   - `server.xml.backup-$(date +%Y%m%d-%H%M%S)`
   - `setenv.sh.backup-$(date +%Y%m%d-%H%M%S)`

2. **Test on dev server first**
   - Use dev.example.com for testing

3. **Monitor logs regularly**
   - Check `catalina.out` daily
   - Look for warnings before they become errors

4. **Keep backups of working configurations**
   - Don't delete old backups
   - Label known-good configs clearly

5. **Document changes**
   - Note what was changed and why
   - Keep version history

---

## Emergency Contact

If all else fails:
- Check CLAUDE.md for additional guidance
- Check BACKUP_GUIDE.md for restore procedures
- Contact: team@example.com
