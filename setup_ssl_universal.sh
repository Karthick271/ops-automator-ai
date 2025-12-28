#!/bin/bash
# Universal SSL Setup Script - Fixes all issues automatically
# Usage: ./setup_ssl_universal.sh <domain> <server_ip> [email]

set -e

DOMAIN="${1}"
SERVER_IP="${2}"
EMAIL="${3:-team@example.com}"
DO_API_TOKEN="YOUR_DIGITALOCEAN_API_TOKEN_HERE"

GREEN='\033[0;32m'; BLUE='\033[0;34m'; RED='\033[0;31m'; NC='\033[0m'
print_header() { echo -e "\n==========================================\n  $1\n==========================================\n"; }
print_success() { echo -e "${GREEN}✓${NC} $1"; }
print_error() { echo -e "${RED}✗${NC} $1"; exit 1; }
print_info() { echo -e "${BLUE}ℹ${NC} $1"; }

if [ -z "$DOMAIN" ] || [ -z "$SERVER_IP" ]; then
    echo "Usage: $0 <domain> <server_ip> [email]"
    echo "Example: $0 dev.example.com 37.27.197.56"
    exit 1
fi

print_header "SSL Setup for $DOMAIN"
echo "Domain: $DOMAIN | IP: $SERVER_IP | Email: $EMAIL"

print_info "Checking SSH..."
ssh -o ConnectTimeout=5 -o BatchMode=yes root@$SERVER_IP "echo 'OK'" >/dev/null 2>&1 || \
    print_error "SSH failed. Run: ./add_ssh_key_to_server.sh"
print_success "SSH OK"

print_info "Installing dependencies and obtaining certificate..."
ssh root@$SERVER_IP bash << ENDSSH
set -e
mkdir -p /root/.secrets && chmod 700 /root/.secrets
echo 'dns_digitalocean_token = $DO_API_TOKEN' > /root/.secrets/digitalocean_token
chmod 600 /root/.secrets/digitalocean_token
apt-get update -qq
apt-get install -y certbot python3-certbot-dns-digitalocean libapr1 libapr1-dev libtcnative-1 iptables-persistent >/dev/null 2>&1
certbot certonly --dns-digitalocean --dns-digitalocean-credentials /root/.secrets/digitalocean_token \\
  --dns-digitalocean-propagation-seconds 30 --email $EMAIL --agree-tos --no-eff-email \\
  -d $DOMAIN --non-interactive
chmod 755 /etc/letsencrypt/archive /etc/letsencrypt/archive/$DOMAIN
chmod 644 /etc/letsencrypt/archive/$DOMAIN/*.pem
ENDSSH
print_success "Certificate obtained and permissions fixed"

print_info "Configuring auto-renewal..."
ssh root@$SERVER_IP bash << 'ENDSSH'
cat > /etc/letsencrypt/renewal-hooks/deploy/restart-tomcat.sh << 'HOOK'
#!/bin/bash
systemctl restart tomcat 2>/dev/null || systemctl restart tomcat9 2>/dev/null
logger "SSL renewed for $(hostname), Tomcat restarted"
HOOK
chmod +x /etc/letsencrypt/renewal-hooks/deploy/restart-tomcat.sh
ENDSSH
print_success "Auto-renewal configured"

print_info "Configuring Tomcat SSL..."
ssh root@$SERVER_IP bash << ENDSSH
cd /opt/tomcat/latest/conf
cp server.xml server.xml.backup-\$(date +%Y%m%d-%H%M%S)
cat > server.xml << 'XML'
<?xml version="1.0" encoding="UTF-8"?>
<Server port="8005" shutdown="SHUTDOWN">
  <Listener className="org.apache.catalina.startup.VersionLoggerListener" />
  <Listener className="org.apache.catalina.core.AprLifecycleListener" SSLEngine="on" />
  <Listener className="org.apache.catalina.core.JreMemoryLeakPreventionListener" />
  <Listener className="org.apache.catalina.mbeans.GlobalResourcesLifecycleListener" />
  <Listener className="org.apache.catalina.core.ThreadLocalLeakPreventionListener" />
  <GlobalNamingResources>
    <Resource name="UserDatabase" auth="Container" type="org.apache.catalina.UserDatabase"
              description="User database" factory="org.apache.catalina.users.MemoryUserDatabaseFactory"
              pathname="conf/tomcat-users.xml" />
  </GlobalNamingResources>
  <Service name="Catalina">
    <Connector port="8080" protocol="HTTP/1.1" connectionTimeout="20000" redirectPort="8443" />
    <Connector port="8443" protocol="HTTP/1.1" maxThreads="150" SSLEnabled="true">
        <UpgradeProtocol className="org.apache.coyote.http2.Http2Protocol" />
        <SSLHostConfig>
            <Certificate certificateFile="/etc/letsencrypt/archive/$DOMAIN/fullchain1.pem"
                         certificateKeyFile="/etc/letsencrypt/archive/$DOMAIN/privkey1.pem" type="RSA" />
        </SSLHostConfig>
    </Connector>
    <Engine name="Catalina" defaultHost="localhost">
      <Realm className="org.apache.catalina.realm.LockOutRealm">
        <Realm className="org.apache.catalina.realm.UserDatabaseRealm" resourceName="UserDatabase"/>
      </Realm>
      <Host name="localhost" appBase="webapps" unpackWARs="true" autoDeploy="true">
        <Valve className="org.apache.catalina.valves.AccessLogValve" directory="logs"
               prefix="localhost_access_log" suffix=".txt" pattern="%h %l %u %t &quot;%r&quot; %s %b" />
      </Host>
    </Engine>
  </Service>
</Server>
XML
systemctl restart tomcat && sleep 5
ENDSSH
print_success "Tomcat SSL configured"

print_info "Configuring port forwarding..."
ssh root@$SERVER_IP bash << 'ENDSSH'
iptables -t nat -F PREROUTING 2>/dev/null || true
iptables -t nat -A PREROUTING -p tcp --dport 443 -j REDIRECT --to-port 8443
iptables -t nat -A PREROUTING -p tcp --dport 80 -j REDIRECT --to-port 443
iptables -A INPUT -p tcp --dport 80 -j ACCEPT 2>/dev/null || true
iptables -A INPUT -p tcp --dport 443 -j ACCEPT 2>/dev/null || true
iptables -A INPUT -p tcp --dport 8443 -j ACCEPT 2>/dev/null || true
netfilter-persistent save 2>/dev/null || iptables-save > /etc/iptables/rules.v4
ENDSSH
print_success "Port forwarding configured"

print_header "Setup Complete!"
echo "✓ SSL: https://$DOMAIN (port 443 forwarded to 8443)"
echo "✓ Auto-renewal: Enabled"
echo "✓ HTTP/2: Enabled"
echo ""
echo "Test: curl -I https://$DOMAIN"
print_success "All done!"
