# Akahige86

Universal GitLab CI/CD Pipeline for Localhost Deployment

## Overview

This project includes a comprehensive, modular GitLab CI/CD pipeline designed to deploy applications to localhost using a locally installed GitLab Runner agent.

## Features

- ✨ **Universal & Templated**: Modular template-based architecture for easy customization
- 🔧 **Compartmentalized**: Separate templates for build, test, and deploy stages
- 🏠 **Localhost Deployment**: Deploy directly to your local machine using GitLab Runner
- 🐳 **Docker Support**: Build and deploy Docker containers automatically
- 🗄️ **Docker Compose Support**: Deploy multi-container apps with databases (PostgreSQL, MySQL, MongoDB)
- 💾 **Database Management**: Automated initialization, migrations, and backups
- 🔄 **Multi-Environment**: Support for dev, staging, and production environments
- 📊 **Test Integration**: Built-in unit, integration, and security testing
- 🚀 **Easy Setup**: Automated setup script for GitLab Runner installation

## Quick Start

### 1. Install and Configure GitLab Runner

Use the automated setup script:

```bash
./.gitlab/setup-runner.sh
```

Or follow the manual steps in [PIPELINE.md](PIPELINE.md).

### 2. Push to GitLab

```bash
git add .
git commit -m "Add GitLab CI/CD pipeline"
git push origin <your-branch>
```

### 3. Run the Pipeline

The pipeline will start automatically. Go to your GitLab project:
- Navigate to: **CI/CD → Pipelines**
- Watch the build complete
- Manually trigger deployments as needed

## Pipeline Structure

```
.
├── .gitlab-ci.yml                      # Main pipeline configuration
├── .gitlab/
│   ├── ci-templates/
│   │   ├── build.yml                   # Build stage templates
│   │   ├── test.yml                    # Test stage templates
│   │   ├── deploy.yml                  # Single container deploy
│   │   └── deploy-compose.yml          # Multi-container deploy
│   ├── pipeline-config.example.yml     # Configuration examples
│   ├── runner-config.example.toml      # Runner configuration
│   └── setup-runner.sh                 # Automated setup script
├── docker-compose.yml                  # PostgreSQL + Redis + App
├── docker-compose.mysql.yml            # MySQL alternative
├── docker-compose.mongo.yml            # MongoDB alternative
├── init-db/                            # Database initialization scripts
│   ├── 01-init.sql                     # PostgreSQL schema
│   ├── 02-seed-data.sql                # Seed data
│   ├── mysql-init.sql                  # MySQL init
│   └── mongo-init.js                   # MongoDB init
├── .env.example                        # Environment template
├── .env.compose-dev                    # Dev environment config
├── .env.compose-staging                # Staging config
├── .env.compose-prod                   # Production config
├── Dockerfile                          # Application Dockerfile
├── PIPELINE.md                         # Pipeline documentation
├── DOCKER-COMPOSE.md                   # Docker Compose guide
└── README.md                           # This file
```

## Deployment Strategies

The pipeline supports two deployment strategies:

### 1. Single Container Deployment (`DEPLOY_STRATEGY=docker`)
Deploy standalone Docker containers for simple applications.

| Environment | Port | URL |
|------------|------|-----|
| Development | 8080 | http://localhost:8080 |
| Staging | 8081 | http://localhost:8081 |
| Production | 8082 | http://localhost:8082 |

### 2. Docker Compose Deployment (`DEPLOY_STRATEGY=compose`)
Deploy multi-container stacks with databases and services.

| Environment | App Port | DB Port | Redis Port |
|------------|----------|---------|------------|
| Development | 8080 | 5432 | 6379 |
| Staging | 8081 | 5433 | 6380 |
| Production | 8082 | 5434 | 6381 |

**Supported Databases:**
- PostgreSQL 15 (default)
- MySQL 8.0
- MongoDB 7

## Pipeline Stages

1. **Build** - Builds Docker images and application artifacts
2. **Test** - Runs unit tests, integration tests, and security scans
3. **Deploy** - Deploys containers to localhost environments
4. **Cleanup** - Removes old Docker images and containers

## Documentation

- **[PIPELINE.md](PIPELINE.md)** - Complete pipeline documentation
  - Architecture details
  - Configuration options
  - Usage instructions
  - Customization guide
  - Troubleshooting

- **[DOCKER-COMPOSE.md](DOCKER-COMPOSE.md)** - Docker Compose deployment guide
  - Multi-container deployments
  - Database setup and management
  - Migration handling
  - Backup and restore
  - Service customization

## Prerequisites

- **Docker**: For building and running containers
- **GitLab Runner**: Locally installed and registered
- **Git**: For version control
- **Linux/macOS**: Recommended (Windows with WSL2 also works)

## Configuration

### Environment Variables

Key variables that can be set in GitLab (Settings → CI/CD → Variables):

```yaml
# Deployment strategy
DEPLOY_STRATEGY: "docker"      # Options: docker, compose

# Docker configuration
DOCKER_IMAGE_NAME: "my-app"

# Feature flags
ENABLE_TESTS: "true"
AUTO_DEPLOY: "false"

# Database credentials (for Docker Compose)
DB_PASSWORD: "your_secure_password"
POSTGRES_PASSWORD: "your_secure_password"
REDIS_PASSWORD: "your_redis_password"
```

See `.gitlab/pipeline-config.example.yml` for all available options.

### Runner Tags

The pipeline requires a runner with these tags:
- `localhost` - Identifies localhost runner
- `shell` - Indicates shell executor

## Usage Examples

### Single Container Deployment

1. Set deployment strategy (optional, default is `docker`):
   ```yaml
   # .gitlab-ci.yml
   variables:
     DEPLOY_STRATEGY: "docker"
   ```

2. Push to `develop` branch
3. Pipeline automatically builds
4. Manually click `deploy:dev` job
5. Access at http://localhost:8080

### Docker Compose Deployment (with Database)

1. Set deployment strategy:
   ```yaml
   # .gitlab-ci.yml or GitLab CI/CD Variables
   variables:
     DEPLOY_STRATEGY: "compose"
     DB_PASSWORD: "your_secure_password"
   ```

2. Push to `develop` branch
3. Pipeline automatically builds
4. Manually click `deploy:compose:dev` job
5. Access:
   - App: http://localhost:8080
   - PgAdmin: http://localhost:5050

### Managing Deployments

**View running containers:**
```bash
# Single container
docker ps | grep Akahige86

# Docker Compose
docker-compose --project-name Akahige86-compose-dev ps
```

**View logs:**
```bash
# Single container
docker logs -f Akahige86-dev

# Docker Compose services
docker-compose --project-name Akahige86-compose-dev logs -f
docker-compose --project-name Akahige86-compose-dev logs -f app
docker-compose --project-name Akahige86-compose-dev logs -f postgres
```

**Access database:**
```bash
# PostgreSQL
docker exec -it Akahige86-compose-dev-postgres-1 psql -U appuser -d myapp_dev

# Via PgAdmin
# Open http://localhost:5050 and login
```

**Backup database:**
```bash
# Via pipeline: Click "backup:database" job in GitLab

# Manual backup
docker exec Akahige86-compose-dev-postgres-1 pg_dump -U appuser myapp_dev > backup.sql
```

## Customization

### Add Custom Build Steps

Edit `.gitlab/ci-templates/build.yml`:

```yaml
.build_template:
  script:
    - npm install
    - npm run build
    - docker build -t myapp .
```

### Add Tests

Edit `.gitlab/ci-templates/test.yml`:

```yaml
test:custom:
  extends: .test_template
  script:
    - npm test
    - npm run lint
```

### Change Deployment Ports

Edit `.gitlab-ci.yml`:

```yaml
deploy:dev:
  variables:
    HOST_PORT: "9090"
```

## Troubleshooting

Common issues and solutions:

**Pipeline not running?**
```bash
# Check runner status
sudo gitlab-runner status

# Restart runner
sudo gitlab-runner restart
```

**Docker permission denied?**
```bash
# Add gitlab-runner to docker group
sudo usermod -aG docker gitlab-runner
sudo gitlab-runner restart
```

**Port already in use?**
```bash
# Find and kill process using port
sudo lsof -i :8080
kill -9 <PID>
```

See [PIPELINE.md](PIPELINE.md) for more troubleshooting tips.

## Contributing

Contributions are welcome! Please:

1. Create a feature branch
2. Make your changes
3. Test thoroughly
4. Submit a merge request

## Support

- 📖 [Full Documentation](PIPELINE.md)
- 🐛 [Report Issues](../../issues)
- 💬 [Discussions](../../discussions)

## License

This project is provided as-is for use in your projects.

---

**Made with ❤️ for local development and testing**
