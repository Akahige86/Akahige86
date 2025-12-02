# GitLab CI/CD Pipeline - Localhost Deployment

This repository contains a universal, templated, and compartmentalized GitLab CI/CD pipeline designed for deploying applications to localhost using a locally installed GitLab Runner.

## 📋 Table of Contents

- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Pipeline Structure](#pipeline-structure)
- [Configuration](#configuration)
- [Usage](#usage)
- [Customization](#customization)
- [Troubleshooting](#troubleshooting)

## 🏗️ Architecture

The pipeline follows a modular, template-based architecture:

```
.
├── .gitlab-ci.yml                          # Main pipeline orchestrator
├── .gitlab/
│   ├── ci-templates/
│   │   ├── build.yml                       # Build stage templates
│   │   ├── test.yml                        # Test stage templates
│   │   └── deploy.yml                      # Deploy stage templates
│   ├── pipeline-config.example.yml         # Configuration variables example
│   └── runner-config.example.toml          # GitLab Runner configuration example
└── PIPELINE.md                             # This documentation
```

### Pipeline Stages

1. **Build**: Builds Docker images or application artifacts
2. **Test**: Runs unit tests, integration tests, and security scans
3. **Deploy**: Deploys to localhost environments (dev, staging, prod)
4. **Cleanup**: Cleans up old Docker images and containers

## 📦 Prerequisites

### 1. GitLab Runner Installation

Install GitLab Runner on your localhost machine:

**Linux:**
```bash
# Download the binary
sudo curl -L --output /usr/local/bin/gitlab-runner https://gitlab-runner-downloads.s3.amazonaws.com/latest/binaries/gitlab-runner-linux-amd64

# Give it permissions
sudo chmod +x /usr/local/bin/gitlab-runner

# Create a GitLab CI user
sudo useradd --comment 'GitLab Runner' --create-home gitlab-runner --shell /bin/bash

# Install and run as service
sudo gitlab-runner install --user=gitlab-runner --working-directory=/home/gitlab-runner
sudo gitlab-runner start
```

**macOS:**
```bash
# Using Homebrew
brew install gitlab-runner
brew services start gitlab-runner
```

**Windows:**
```powershell
# Download and install from https://docs.gitlab.com/runner/install/windows.html
```

### 2. Docker Installation

The pipeline requires Docker for building and deploying containers:

**Linux:**
```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker gitlab-runner
```

**macOS:**
```bash
brew install --cask docker
```

**Windows:**
```powershell
# Install Docker Desktop from https://www.docker.com/products/docker-desktop
```

### 3. Register GitLab Runner

Register your runner with your GitLab project:

```bash
sudo gitlab-runner register \
  --non-interactive \
  --url "https://gitlab.com/" \
  --registration-token "YOUR_PROJECT_TOKEN" \
  --executor "shell" \
  --description "localhost-shell-runner" \
  --tag-list "localhost,shell" \
  --run-untagged="false" \
  --locked="false"
```

**Important:**
- Get your registration token from: GitLab Project → Settings → CI/CD → Runners
- Make sure to use the tags: `localhost` and `shell`

## 🚀 Quick Start

### 1. Verify Pipeline Files

Ensure all pipeline files are present:
```bash
ls -la .gitlab-ci.yml
ls -la .gitlab/ci-templates/
```

### 2. Configure Pipeline Variables (Optional)

Copy the example configuration:
```bash
cp .gitlab/pipeline-config.example.yml .gitlab/pipeline-config.yml
```

Edit variables in GitLab UI:
- Go to: Project → Settings → CI/CD → Variables
- Add variables from `pipeline-config.example.yml` as needed

### 3. Commit and Push

```bash
git add .gitlab-ci.yml .gitlab/
git commit -m "Add GitLab CI/CD pipeline"
git push origin <your-branch>
```

### 4. Run the Pipeline

The pipeline will automatically start on push. You can also:
- Go to: CI/CD → Pipelines
- Click "Run Pipeline"
- Select your branch
- Click "Run Pipeline" button

## 📂 Pipeline Structure

### Build Stage Templates (`.gitlab/ci-templates/build.yml`)

**Template:** `.build_template`
- Builds Docker images
- Tags with commit SHA and 'latest'
- Creates build artifacts
- Customizable via variables

**Jobs:**
- `build:docker` - Main Docker build job

### Test Stage Templates (`.gitlab/ci-templates/test.yml`)

**Template:** `.test_template`
- Base template for all test jobs
- Collects test results and coverage

**Jobs:**
- `test:unit` - Unit tests
- `test:integration` - Integration tests
- `test:security` - Security scans (optional)

### Deploy Stage Templates (`.gitlab/ci-templates/deploy.yml`)

**Template:** `.deploy_template`
- Deploys Docker containers to localhost
- Manages container lifecycle
- Performs health checks
- Creates environment URLs

**Jobs:**
- `deploy:dev` - Deploy to development (port 8080)
- `deploy:staging` - Deploy to staging (port 8081)
- `deploy:prod` - Deploy to production (port 8082)
- `stop:dev/staging/prod` - Stop deployments

## ⚙️ Configuration

### Global Variables

Set in `.gitlab-ci.yml` or GitLab UI (Settings → CI/CD → Variables):

| Variable | Default | Description |
|----------|---------|-------------|
| `DOCKER_DRIVER` | `overlay2` | Docker storage driver |
| `DEPLOY_STRATEGY` | `docker` | Deployment method (docker/files) |
| `ENABLE_TESTS` | `true` | Enable/disable test stage |
| `ENABLE_SECURITY_SCAN` | `false` | Enable security scanning |
| `AUTO_DEPLOY` | `false` | Auto-deploy on commit |

### Build Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DOCKER_IMAGE_NAME` | `${CI_PROJECT_NAME}` | Docker image name |
| `DOCKER_IMAGE_TAG` | `${CI_COMMIT_SHORT_SHA}` | Image tag |
| `BUILD_CONTEXT` | `.` | Docker build context |
| `DOCKERFILE_PATH` | `./Dockerfile` | Path to Dockerfile |

### Deployment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DEPLOY_DIR` | `/opt/deployments/${CI_PROJECT_NAME}` | Deployment directory |
| `CONTAINER_NAME` | `${CI_PROJECT_NAME}-${CI_ENVIRONMENT_SLUG}` | Container name |
| `HOST_PORT` | `8080` | Host port mapping |
| `CONTAINER_PORT` | `8080` | Container port |
| `DOCKER_EXTRA_ARGS` | `` | Extra Docker run arguments |

### Environment-Specific Ports

- **Development**: `localhost:8080`
- **Staging**: `localhost:8081`
- **Production**: `localhost:8082`

## 🎯 Usage

### Running Builds

Builds run automatically on every commit. To manually trigger:

1. Go to CI/CD → Pipelines
2. Click "Run Pipeline"
3. Select branch
4. Run

### Deploying to Localhost

Deployments are manual by default. To deploy:

1. Wait for build stage to complete
2. Go to pipeline view
3. Click the play button (▶) on desired deployment job:
   - `deploy:dev` for development
   - `deploy:staging` for staging
   - `deploy:prod` for production

### Accessing Deployed Applications

After deployment, access your application:

- **Dev**: http://localhost:8080
- **Staging**: http://localhost:8081
- **Production**: http://localhost:8082

### Viewing Deployment Logs

```bash
# View running containers
docker ps

# View logs
docker logs <container-name>

# Follow logs
docker logs -f <container-name>

# Examples:
docker logs Akahige86-dev
docker logs Akahige86-staging
docker logs Akahige86-prod
```

### Stopping Deployments

1. Go to CI/CD → Environments
2. Click the stop button on the environment
   - Or use the `stop:dev/staging/prod` jobs in the pipeline

### Manual Container Management

```bash
# Stop a deployment
docker stop Akahige86-dev

# Remove a container
docker rm Akahige86-dev

# View all project containers
docker ps -a | grep Akahige86

# Clean up all stopped containers
docker container prune
```

## 🔧 Customization

### Adding Custom Build Steps

Edit `.gitlab/ci-templates/build.yml`:

```yaml
.build_template:
  script:
    - echo "Add your custom build commands here"
    # Example: npm install && npm run build
    # Example: mvn clean package
    # Example: go build -o app
```

### Adding Custom Tests

Edit `.gitlab/ci-templates/test.yml`:

```yaml
test:custom:
  extends: .test_template
  script:
    - echo "Your custom test commands"
    # Example: npm test
    # Example: pytest
    # Example: go test ./...
```

### Custom Deployment Strategy

For non-Docker deployments, use the `.deploy_files_template`:

```yaml
deploy:custom:
  extends: .deploy_files_template
  script:
    - rsync -av build/ ${DEPLOY_DIR}/
    - systemctl restart myapp
```

### Adding Environment Variables to Containers

Set `DOCKER_EXTRA_ARGS` in GitLab variables:

```bash
DOCKER_EXTRA_ARGS="-e NODE_ENV=production -e DATABASE_URL=postgres://localhost/db -v /host/data:/data"
```

### Branch-Specific Configuration

Modify `.gitlab-ci.yml` rules:

```yaml
deploy:dev:
  rules:
    - if: '$CI_COMMIT_BRANCH == "develop"'
      when: on_success
    - if: '$CI_COMMIT_BRANCH =~ /^feature\/.*$/'
      when: manual
```

## 🔍 Troubleshooting

### Pipeline Not Running

**Issue:** Pipeline doesn't start on push

**Solutions:**
```bash
# 1. Check if .gitlab-ci.yml is valid
cat .gitlab-ci.yml

# 2. Verify runner is registered and active
sudo gitlab-runner list

# 3. Check runner status
sudo gitlab-runner status

# 4. Restart runner
sudo gitlab-runner restart
```

### Runner Not Picking Up Jobs

**Issue:** Jobs stuck in "pending" state

**Solutions:**
```bash
# 1. Verify runner tags match job tags
# Check .gitlab-ci.yml uses: tags: [localhost, shell]

# 2. Check runner has correct tags
sudo gitlab-runner verify

# 3. Re-register runner with correct tags
sudo gitlab-runner register --tag-list "localhost,shell"
```

### Docker Permission Denied

**Issue:** `permission denied while trying to connect to Docker daemon`

**Solutions:**
```bash
# Add gitlab-runner user to docker group
sudo usermod -aG docker gitlab-runner

# Restart runner
sudo gitlab-runner restart

# Verify permissions
sudo -u gitlab-runner docker ps
```

### Port Already in Use

**Issue:** `bind: address already in use`

**Solutions:**
```bash
# Find process using the port
sudo lsof -i :8080
sudo netstat -tulpn | grep :8080

# Kill the process
kill -9 <PID>

# Or use different port in deployment variables
# Set HOST_PORT to different value
```

### Container Fails Health Check

**Issue:** Deployment fails during health check

**Solutions:**
```bash
# Check container logs
docker logs <container-name>

# Check if container is running
docker ps -a | grep <container-name>

# Manually test container
docker run --rm -p 8080:8080 <image-name>

# Increase health check timeout
# Set MAX_HEALTH_RETRIES to higher value
```

### Build Artifacts Not Found

**Issue:** Deployment job can't find build artifacts

**Solutions:**
```yaml
# Ensure build job has artifacts configuration
artifacts:
  paths:
    - build/
    - dist/
  expire_in: 1 day

# Ensure deploy job has dependencies
dependencies:
  - build:docker
```

### Template Include Errors

**Issue:** `could not be included because of a syntax error`

**Solutions:**
```bash
# Validate YAML syntax
yamllint .gitlab-ci.yml
yamllint .gitlab/ci-templates/*.yml

# Check file paths in includes
cat .gitlab-ci.yml | grep include -A 5

# Ensure files exist
ls -la .gitlab/ci-templates/
```

## 📊 Monitoring and Logs

### View Pipeline Logs

1. Go to CI/CD → Pipelines
2. Click on pipeline ID
3. Click on job name to view logs

### View Deployment Status

1. Go to Deployments → Environments
2. View status of each environment
3. Click environment name to see history

### Export Pipeline Metrics

```bash
# Get pipeline status via API
curl --header "PRIVATE-TOKEN: <your_access_token>" \
  "https://gitlab.com/api/v4/projects/<project_id>/pipelines"
```

## 🔐 Security Best Practices

1. **Never commit secrets** to the repository
2. **Use GitLab CI/CD Variables** for sensitive data:
   - Mark as "Protected" for production variables
   - Mark as "Masked" to hide in logs
3. **Limit runner access**:
   - Use specific tags
   - Lock runners to projects
4. **Enable security scanning**:
   - Set `ENABLE_SECURITY_SCAN=true`
   - Review scan results before deployment
5. **Use least privilege**:
   - Run containers as non-root when possible
   - Limit container capabilities

## 📚 Additional Resources

- [GitLab CI/CD Documentation](https://docs.gitlab.com/ee/ci/)
- [GitLab Runner Documentation](https://docs.gitlab.com/runner/)
- [Docker Documentation](https://docs.docker.com/)
- [YAML Syntax Reference](https://docs.gitlab.com/ee/ci/yaml/)

## 🤝 Contributing

To improve this pipeline:

1. Create a feature branch
2. Make your changes
3. Test thoroughly
4. Submit a merge request

## 📝 License

This pipeline configuration is provided as-is for use in your projects.

---

**Questions or Issues?** Check the troubleshooting section or create an issue in the repository.
