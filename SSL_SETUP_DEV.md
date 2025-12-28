# SSL Setup for dev.example.com

## Overview
SSL certificate successfully configured for **dev.example.com** using Let's Encrypt DNS challenge with DigitalOcean API.

## Server Details
- **Domain**: dev.example.com
- **IP**: 37.27.197.56
- **HTTPS Port**: 8443
- **Certificate Type**: ECDSA
- **Expiry**: March 1, 2026 (89 days)
- **Auto-renewal**: Enabled

## What Was Configured

### 1. SSL Certificate
- **Provider**: Let's Encrypt
- **Method**: DNS-01 challenge via DigitalOcean API
- **Location**: `/etc/letsencrypt/live/dev.example.com/`
- **Files**:
  - `fullchain.pem` - Full certificate chain
  - `privkey.pem` - Private key

### 2. Tomcat SSL Connector
- **Port**: 8443
- **Protocol**: HTTP/1.1 with OpenSSL
- **HTTP/2**: Enabled (ALPN)
- **Configuration**: `/opt/tomcat/latest/conf/server.xml`

### 3. Auto-renewal
- **Enabled**: Yes
- **Check**: Twice daily
- **Hook**: Tomcat restart after renewal
- **Script**: `/etc/letsencrypt/renewal-hooks/deploy/restart-tomcat.sh`

## Testing

### Local (on server)
```bash
curl -k -I https://localhost:8443
```

### External
```bash
curl -I https://dev.example.com:8443
```

### Browser
Visit: https://dev.example.com:8443

## Tomcat SSL Configuration

The SSL connector in `server.xml`:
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

## Certificate Renewal

### Manual Renewal (for testing)
```bash
ssh root@37.27.197.56
certbot renew --force-renewal
```

### Check Certificate Status
```bash
ssh root@37.27.197.56 'certbot certificates'
```

## Troubleshooting

### Certificate Permissions Issue
If SSL fails, check permissions:
```bash
chmod 755 /etc/letsencrypt/archive
chmod 755 /etc/letsencrypt/archive/dev.example.com
chmod 644 /etc/letsencrypt/archive/dev.example.com/*.pem
```

### Tomcat Not Starting
Check logs:
```bash
ssh root@37.27.197.56 'tail -100 /opt/tomcat/latest/logs/catalina.out'
```

### Port Not Listening
Verify Tomcat is running:
```bash
ssh root@37.27.197.56 'systemctl status tomcat && netstat -tulpn | grep 8443'
```

## Files Created

1. **add_ssh_key_to_dev.sh** - SSH key setup
2. **setup_ssl_for_dev.sh** - Complete SSL automation script

## Scripts Usage

### Setup SSL (run from local machine)
```bash
./setup_ssl_for_dev.sh
```

### Manual Certificate Renewal
```bash
ssh root@37.27.197.56 'certbot renew'
```

## Status: ✓ Complete

SSL is fully functional on https://dev.example.com:8443
