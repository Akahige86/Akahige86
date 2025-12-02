# Akahige86

Universal GitLab CI/CD Pipeline for Localhost Deployment

## Overview

This project includes a comprehensive, modular GitLab CI/CD pipeline designed to deploy applications to localhost using a locally installed GitLab Runner agent.

## Features

- ✨ **Universal & Templated**: Modular template-based architecture for easy customization
- 🔧 **Compartmentalized**: Separate templates for build, test, and deploy stages
- 🏠 **Localhost Deployment**: Deploy directly to your local machine using GitLab Runner
- 🐳 **Docker Support**: Build and deploy Docker containers automatically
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
│   │   └── deploy.yml                  # Deploy stage templates
│   ├── pipeline-config.example.yml     # Configuration examples
│   ├── runner-config.example.toml      # Runner configuration
│   └── setup-runner.sh                 # Automated setup script
├── Dockerfile                          # Application Dockerfile
├── PIPELINE.md                         # Detailed documentation
└── README.md                           # This file
```

## Deployment Environments

The pipeline supports three environments, each on a different port:

| Environment | Port | URL | Branch Trigger |
|------------|------|-----|----------------|
| Development | 8080 | http://localhost:8080 | develop, feature/* |
| Staging | 8081 | http://localhost:8081 | main, master |
| Production | 8082 | http://localhost:8082 | tags, main, master |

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

## Prerequisites

- **Docker**: For building and running containers
- **GitLab Runner**: Locally installed and registered
- **Git**: For version control
- **Linux/macOS**: Recommended (Windows with WSL2 also works)

## Configuration

### Environment Variables

Key variables that can be set in GitLab (Settings → CI/CD → Variables):

```yaml
DOCKER_IMAGE_NAME: "my-app"
DEPLOY_STRATEGY: "docker"
ENABLE_TESTS: "true"
AUTO_DEPLOY: "false"
```

See `.gitlab/pipeline-config.example.yml` for all available options.

### Runner Tags

The pipeline requires a runner with these tags:
- `localhost` - Identifies localhost runner
- `shell` - Indicates shell executor

## Usage Examples

### Build and Deploy to Development

1. Push to `develop` branch
2. Pipeline automatically builds
3. Manually click deploy:dev job
4. Access at http://localhost:8080

### Deploy to Production

1. Create a git tag: `git tag v1.0.0`
2. Push tag: `git push origin v1.0.0`
3. Pipeline builds automatically
4. Manually click deploy:prod job
5. Access at http://localhost:8082

### View Deployed Container

```bash
# List running containers
docker ps

# View logs
docker logs Akahige86-dev

# Stop deployment
docker stop Akahige86-dev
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
