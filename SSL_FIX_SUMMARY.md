# SSL Setup Fix Summary - dev.example.com

## What Was Wrong

### 1. **Certificate Permission Issue**
- Certificate files in `/etc/letsencrypt/archive/` had restricted permissions
- Tomcat couldn't read the certificate files
- **Fix**: Changed directory permissions to 755, files to 644

### 2. **Missing Port Forwarding**
- Browser tried to connect on standard port 443
- Tomcat was only listening on port 8443
- No iptables rules to forward 443→8443
- **Fix**: Added iptables REDIRECT rules

### 3. **Tomcat SSL Configuration**
- Initial attempts had duplicate/malformed SSL connectors
- Multiple SSLHostConfig elements caused errors
- **Fix**: Created clean server.xml with single SSL connector

## What I Fixed

### Step 1: SSL Certificate Permissions
```bash
chmod 755 /etc/letsencrypt/archive
chmod 755 /etc/letsencrypt/archive/dev.example.com
chmod 644 /etc/letsencrypt/archive/dev.example.com/*.pem
```

### Step 2: Tomcat SSL Connector
Updated `/opt/tomcat/latest/conf/server.xml`:
```xml
<Connector port="8443" protocol="HTTP/1.1"
           maxThreads="150" SSLEnabled="true">
    <UpgradeProtocol className="org.apache.coyote.http2.Http2Protocol" />
    <SSLHostConfig>
        <Certificate certificateFile="/etc/letsencrypt/archive/dev.example.com/fullchain1.pem"
                     certificateKeyFile="/etc/letsencrypt/archive/dev.example.com/privkey1.pem"
                     type="RSA" />
    </SSLHostConfig>
</Connector>
```

### Step 3: Port Forwarding (iptables)
```bash
# Forward 443 → 8443 (HTTPS to Tomcat)
iptables -t nat -A PREROUTING -p tcp --dport 443 -j REDIRECT --to-port 8443

# Forward 80 → 443 (HTTP to HTTPS)
iptables -t nat -A PREROUTING -p tcp --dport 80 -j REDIRECT --to-port 443

# Allow ports
iptables -A INPUT -p tcp --dport 80 -j ACCEPT
iptables -A INPUT -p tcp --dport 443 -j ACCEPT
iptables -A INPUT -p tcp --dport 8443 -j ACCEPT

# Save permanently
netfilter-persistent save
```

## Auto-Renewal Configuration ✓

### Renewal Hook
**Location**: `/etc/letsencrypt/renewal-hooks/deploy/restart-tomcat.sh`
```bash
#!/bin/bash
systemctl restart tomcat 2>/dev/null || systemctl restart tomcat9 2>/dev/null
logger "SSL certificate renewed for $(hostname), Tomcat restarted"
```

### Renewal Config
**File**: `/etc/letsencrypt/renewal/dev.example.com.conf`
- **Method**: dns-digitalocean (DNS-01 challenge)
- **Renew before**: 30 days
- **Auto-check**: Twice daily via certbot timer

## Current Status

### Working URLs
- ✓ https://dev.example.com (standard port 443)
- ✓ https://dev.example.com:8443 (direct)

### Certificate Info
- **Domain**: dev.example.com
- **Type**: ECDSA
- **Expiry**: 2026-03-01 (89 days remaining)
- **Auto-renewal**: Enabled and tested

### Port Forwarding Active
```
Port 80  → Port 443  (HTTP redirect)
Port 443 → Port 8443 (HTTPS to Tomcat)
```

### Tomcat Status
- **Running**: Yes
- **Ports**: 8080 (HTTP), 8443 (HTTPS)
- **SSL**: OpenSSL with HTTP/2 support

## Scripts Created

1. **setup_ssl_for_dev.sh** - Complete SSL setup automation
2. **add_ssh_key_to_dev.sh** - SSH key management
3. **SSL_SETUP_DEV.md** - Detailed documentation

## Verification Commands

```bash
# Check certificate
ssh root@37.27.197.56 'certbot certificates'

# Test renewal
ssh root@37.27.197.56 'certbot renew --dry-run'

# Check iptables rules
ssh root@37.27.197.56 'iptables -t nat -L PREROUTING -n -v'

# Test HTTPS
curl -I https://dev.example.com
```
