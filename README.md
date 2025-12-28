# OpsAutomator: Complete Server Infrastructure Suite

**OpsAutomator** is a production-grade, AI-ready automation suite designed to provision, secure, and maintain Java/Tomcat/MySQL web servers. It transforms complex manual operations into simple, reproducible code.

## Why OpsAutomator?

- **Infrastructure as Code**: Define your entire server state (domains, SSL, database versions) in a single JSON file.
- **Client Agnostic**: One codebase manages infinite clients or projects.
- **Security First**: Automatic SSL (Let's Encrypt), firewall configuration, and best-practice permissions out of the box.
- **Self-Healing**: Automated monitoring and SSL renewal scripts included.

## 🤖 AI-Native Deployment

**OpsAutomator is designed to be driven by AI agents.** 

Forget memorizing flags. Simply give this codebase to an AI assistant (Claude, ChatGPT, or similar) and prompt:
> *"Here is the repo. Please create an SSH key, connect to my server at 1.2.3.4, and install the full stack."*

The suite provides:
1.  **Context-Aware Scripts**: Clear exit codes and logs that allow AIs to debug failures autonomously.
2.  **Zero-Hallucination Config**: Strict JSON validation ensures the AI doesn't invent invalid settings.
3.  **SSH Bootstrapping**: Scripts like `add_temp_ssh_key.sh` allow the AI to set up its own access key securely.


## Quick Start

### 1. Minimal Install (Java + Tomcat)
```bash
./init_server.sh --preset minimal
```

### 2. Full Stack (Java + MySQL + Tomcat + SSL)
```bash
./auto_deploy.sh --preset full_stack
```

### 3. Interactive Mode
Not passed any arguments? The suite launches an interactive wizard:
```bash
./menu.sh
```

## Core Components

| Script | Purpose |
|--------|---------|
| `auto_deploy.sh` | **Main Engine**. Orchestrates the entire deployment based on config. |
| `menu.sh` | **Interactive UI**. Select tasks from a menu. |
| `init_server.sh` | **Bootstrap**. Sets up a fresh server from scratch. |
| `check_config.sh` | **Validator**. Ensures your JSON config is valid before deployment. |
| `setup_ssl_full.sh` | **Security**. Zero-touch SSL certificate acquisition and installation. |

## Configuration Philosophy

Stop editing shell scripts. Control everything via `server_config.json`:

```json
{
  "server_info": {
    "project_name": "my_new_app",
    "environment": "production"
  },
  "ssl_config": {
    "domains": [
      { "name": "app.example.com", "email": "ops@example.com" },
      { "name": "api.example.com", "email": "ops@example.com" }
    ]
  }
}
```

## Installation

### Prerequisites
- Ubuntu 20.04 / 22.04 LTS
- Root or Sudo access

### Dependencies
The suite will automatically install `jq` and other dependencies, but you can manually install them:
```bash
sudo apt-get install jq
```

## Directory Structure

```
ops_automator/
├── auto_deploy.sh           # Main Entry Point
├── config/                  # Configuration files
│   ├── server_config.json   # Default Configuration
│   └── examples/            # Reference Configs
├── scripts/                 # Core logic scripts
│   ├── install_java_17.sh
│   ├── install_tomcat_9.sh
│   └── ...
└── docs/                    # Detailed Documentation
```

## Credits

**OpsAutomator** is developed and maintained by **[Your Name/Company]**.
Open source philosophy, enterprise-grade reliability.
