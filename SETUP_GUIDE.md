# OpsAutomator: Administrator's Handbook

This handbook details the architecture, configuration, and advanced usage of the OpsAutomator suite.

## Architecture

OpsAutomator uses a modular "lego-block" approach. The `auto_deploy.sh` script acts as the conductor, reading your JSON configuration and invoking specific component scripts (`install_java_17.sh`, `init_tomcat.sh`, etc.) in the correct order.

## Deployment Patterns

### Pattern 1: The "Clean Slate" Production Server
**Goal**: Go from a fresh Ubuntu install to a live HTTPS web server.

1.  **Configure**: Copy `examples/project_config.json` to `prod_config.json`. Update domain names.
2.  **Validate**:
    ```bash
    ./check_config.sh prod_config.json
    ```
3.  **Execute**:
    ```bash
    ./auto_deploy.sh --config prod_config.json
    ```

### Pattern 2: The "SSL Only" Renewal
**Goal**: Just fix an expired certificate or set up renewal for an existing server.

```bash
./setup_ssl_renew.sh
```
*Note: This reads the `ssl_config` block from your default `server_config.json`.*

### Pattern 3: Database Node
**Goal**: Set up a dedicated MySQL server without web components.

```bash
./auto_deploy.sh --preset database_only
```

## Advanced Configuration

### Custom Installation Order
You can override the default dependency graph in your JSON config:

```json
"installation_order": [
  "install_utils",
  "install_java_17",
  "install_mysql_8",
  "init_tomcat"
]
```

### Silent Mode
For CI/CD pipelines, use the `-y` or `--yes` flag to bypass confirmation prompts (ensure you validate first!).

```bash
./auto_deploy.sh --config ci_config.json --yes
```

## Troubleshooting

**"Command not found" error?**
Ensure all scripts have execution permissions:
```bash
chmod +x *.sh utils/*.sh
```

**JSON Parsing Errors?**
The suite uses `jq` heavily. If you get syntax errors, your JSON might be malformed. Use a linter or:
```bash
cat server_config.json | jq .
```

## Support

Refer to `QUICK_REFERENCE.md` for a cheatsheet of all available commands and flags.
