# SSL Automation Workflow

## 🔄 Complete SSL Setup & Renewal Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                    SSL AUTOMATION SYSTEM                        │
└─────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────┐
│  STEP 1: CONFIGURATION                                           │
└──────────────────────────────────────────────────────────────────┘

    You Edit:
    ┌──────────────────┐
    │ ssl_config.env   │  ← Change DOMAIN only
    │                  │
    │ DOMAIN="local.   │
    │  example.com"   │
    └──────────────────┘
            │
            ▼

┌──────────────────────────────────────────────────────────────────┐
│  STEP 2: DRY RUN (OPTIONAL BUT RECOMMENDED)                      │
└──────────────────────────────────────────────────────────────────┘

    $ bash ssl_certbot_config.sh --dry-run
            │
            ▼
    ┌────────────────────────┐
    │  Verification Report   │
    │  ✓ Dependencies        │
    │  ✓ Domain config       │
    │  ✓ Directory checks    │
    │  ✓ Existing certs      │
    └────────────────────────┘
            │
            ▼
        [Looks good?]
            │
            ▼

┌──────────────────────────────────────────────────────────────────┐
│  STEP 3: INITIAL INSTALLATION                                    │
└──────────────────────────────────────────────────────────────────┘

    $ bash ssl_certbot_config.sh
            │
            ▼
    ┌─────────────────────────────────────────────────────────┐
    │  ssl_certbot_config.sh                                  │
    │  ┌───────────────────────────────────────────────────┐ │
    │  │ 1. Install Certbot                                │ │
    │  │ 2. Install APR Libraries                          │ │
    │  │ 3. Install Tomcat Native                          │ │
    │  │ 4. Generate SSL Certificate                       │ │
    │  └───────────────────────────────────────────────────┘ │
    └─────────────────────────────────────────────────────────┘
            │
            ▼
    ┌─────────────────────────────────────────────────────────┐
    │  Let's Encrypt Server                                   │
    │  Issues certificate for: local.example.com             │
    └─────────────────────────────────────────────────────────┘
            │
            ▼
    ┌─────────────────────────────────────────────────────────┐
    │  Certificate Stored                                     │
    │  /etc/letsencrypt/live/local.example.com/              │
    │    ├── cert.pem                                         │
    │    ├── chain.pem                                        │
    │    ├── fullchain.pem                                    │
    │    └── privkey.pem                                      │
    └─────────────────────────────────────────────────────────┘
            │
            ▼
    ┌─────────────────────────────────────────────────────────┐
    │  Auto-runs: run_ssl_renew.sh                              │
    └─────────────────────────────────────────────────────────┘
            │
            ▼

┌──────────────────────────────────────────────────────────────────┐
│  STEP 4: AUTO-RENEWAL SETUP                                      │
└──────────────────────────────────────────────────────────────────┘

    ┌─────────────────────────────────────────────────────────┐
    │  run_ssl_renew.sh                                         │
    │  ┌───────────────────────────────────────────────────┐ │
    │  │ 1. Copy deploy hook to /usr/local/bin/           │ │
    │  │ 2. Configure certbot renewal                      │ │
    │  │ 3. Setup cron job                                 │ │
    │  └───────────────────────────────────────────────────┘ │
    └─────────────────────────────────────────────────────────┘
            │
            ▼
    ┌─────────────────────────────────────────────────────────┐
    │  Cron Job Created                                       │
    │  0 2,14 * * * certbot renew --quiet                     │
    │                                                         │
    │  Runs at: 2:00 AM and 2:00 PM daily                    │
    └─────────────────────────────────────────────────────────┘
            │
            ▼
    ┌─────────────────────────────────────────────────────────┐
    │  ✅ SETUP COMPLETE                                       │
    │                                                         │
    │  Your server now has:                                   │
    │  • Valid SSL certificate                                │
    │  • Automatic renewal configured                         │
    │  • Email notifications enabled                          │
    └─────────────────────────────────────────────────────────┘

═══════════════════════════════════════════════════════════════════
                    AUTOMATIC RENEWAL CYCLE
═══════════════════════════════════════════════════════════════════

    ┌──────────────────────────────────────────┐
    │  Certificate Valid                       │
    │  Next check: Tomorrow at 2:00 AM         │
    └──────────────────────────────────────────┘
            │
            │ (Auto-checks twice daily)
            ▼
    ┌──────────────────────────────────────────┐
    │  Cron Triggers                           │
    │  certbot renew --quiet                   │
    └──────────────────────────────────────────┘
            │
            ▼
    ┌──────────────────────────────────────────┐
    │  Certbot Checks Expiry                   │
    │  Days until expiry: ?                    │
    └──────────────────────────────────────────┘
            │
            ├─────────────────────┬──────────────────────┐
            ▼                     ▼                      ▼
    [> 30 days]           [< 30 days]            [Expired/Force]
    Skip renewal          Renew now              Renew immediately
            │                     │                      │
            └─────────────────────┴──────────────────────┘
                                  │
                                  ▼
    ┌─────────────────────────────────────────────────────────┐
    │  Certificate Renewal                                    │
    │  ┌───────────────────────────────────────────────────┐ │
    │  │ 1. Stop Tomcat (if needed)                        │ │
    │  │ 2. Request new certificate from Let's Encrypt     │ │
    │  │ 3. Validate domain ownership                      │ │
    │  │ 4. Issue new certificate                          │ │
    │  └───────────────────────────────────────────────────┘ │
    └─────────────────────────────────────────────────────────┘
                                  │
                                  ▼
    ┌─────────────────────────────────────────────────────────┐
    │  Deploy Hook Triggered                                  │
    │  /usr/local/bin/restart_tomcat_after_ssl.sh             │
    └─────────────────────────────────────────────────────────┘
                                  │
                                  ▼

┌──────────────────────────────────────────────────────────────────┐
│  DEPLOYMENT PROCESS                                              │
└──────────────────────────────────────────────────────────────────┘

    ┌─────────────────────────────────────────────────────────┐
    │  restart_tomcat_after_ssl.sh                            │
    │                                                         │
    │  1. Load Configuration                                  │
    │     ├─ From ssl_config.env (if found)                  │
    │     └─ Or use defaults                                  │
    │                                                         │
    │  2. Deploy to Tomcat                                    │
    │     ├─ Copy certs to /opt/tomcat/latest/conf           │
    │     ├─ Set ownership: tomcat:tomcat                     │
    │     └─ Set permissions: 640                             │
    │                                                         │
    │  3. Deploy to Python (if enabled)                       │
    │     ├─ Copy certs to /opt/python                       │
    │     ├─ Set ownership: python:python                     │
    │     └─ Set permissions: 640                             │
    │                                                         │
    │  4. Restart Services                                    │
    │     ├─ systemctl restart tomcat                        │
    │     └─ systemctl restart drive_python.service          │
    │                                                         │
    │  5. Send Email Notification                             │
    │     └─ To: configured recipients                        │
    │                                                         │
    │  6. Log Everything                                      │
    │     └─ To: /var/log/ssl_deployment.log                 │
    └─────────────────────────────────────────────────────────┘
                                  │
                                  ▼
    ┌─────────────────────────────────────────────────────────┐
    │  ✅ RENEWAL COMPLETE                                     │
    │                                                         │
    │  • New certificate deployed                             │
    │  • Services restarted                                   │
    │  • Email sent                                           │
    │  • Logs updated                                         │
    │                                                         │
    │  Valid for: 90 days                                     │
    │  Next check: Tomorrow at 2:00 AM                        │
    └─────────────────────────────────────────────────────────┘
                                  │
                                  ▼
                    [Cycle repeats automatically]

═══════════════════════════════════════════════════════════════════
                         MULTI-SERVER SETUP
═══════════════════════════════════════════════════════════════════

    Server 1 (Local)              Server 2 (Production)
    ┌──────────────────┐         ┌──────────────────┐
    │ ssl_config.env   │         │ ssl_config.env   │
    │ DOMAIN="local.   │         │ DOMAIN="prod.    │
    │  example.com"   │         │  example.com"   │
    └──────────────────┘         └──────────────────┘
            │                             │
            ▼                             ▼
    bash ssl_certbot_config.sh   bash ssl_certbot_config.sh
            │                             │
            ▼                             ▼
    [Auto-renewal enabled]       [Auto-renewal enabled]
            │                             │
            ▼                             ▼
    Works independently!         Works independently!


    Same scripts, same paths, different domains!
    Each server manages its own SSL automatically.

═══════════════════════════════════════════════════════════════════
                         TROUBLESHOOTING FLOW
═══════════════════════════════════════════════════════════════════

    Issue Detected
         │
         ▼
    ┌─────────────────────────────────────────┐
    │ 1. Check Logs                           │
    │    $ tail -f /var/log/ssl_deployment.log│
    └─────────────────────────────────────────┘
         │
         ▼
    ┌─────────────────────────────────────────┐
    │ 2. Verify Certificate                   │
    │    $ sudo certbot certificates          │
    └─────────────────────────────────────────┘
         │
         ▼
    ┌─────────────────────────────────────────┐
    │ 3. Test Renewal                         │
    │    $ sudo certbot renew --dry-run       │
    └─────────────────────────────────────────┘
         │
         ▼
    ┌─────────────────────────────────────────┐
    │ 4. Check Deploy Hook                    │
    │    $ sudo /usr/local/bin/                │
    │      restart_tomcat_after_ssl.sh        │
    └─────────────────────────────────────────┘
         │
         ▼
    [Issue Resolved]

═══════════════════════════════════════════════════════════════════
                         KEY FEATURES
═══════════════════════════════════════════════════════════════════

✅ One-line domain configuration
✅ Dry-run verification before installation
✅ Automatic dependency installation
✅ Auto-renewal with cron
✅ Automatic certificate deployment
✅ Service restart handling
✅ Email notifications
✅ Comprehensive logging
✅ Multi-server support
✅ Python server support (optional)
✅ No manual configuration needed
✅ Production-ready

═══════════════════════════════════════════════════════════════════
```

## Summary

1. **Edit** `ssl_config.env` (change domain)
2. **Verify** with `--dry-run`
3. **Install** with `ssl_certbot_config.sh`
4. **Forget** - it renews automatically!

## Timeline

- **Day 0:** Install certificate (valid 90 days)
- **Day 60:** Auto-renewal starts checking (30 days before expiry)
- **Day 60:** Certificate auto-renewed
- **Day 150:** Next auto-renewal
- **Forever:** Continues automatically

## Files You Touch

1. `ssl_config.env` - Change domain
2. That's it!

## Files You Never Touch

- `ssl_certbot_config.sh` - Works automatically
- `run_ssl_renew.sh` - Works automatically
- `restart_tomcat_after_ssl.sh` - Works automatically
- Cron job - Created automatically
- Certbot configs - Managed automatically

**Setup Time:** 2 minutes per server
**Maintenance Time:** 0 minutes (fully automatic!)
