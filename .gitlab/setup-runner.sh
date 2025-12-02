#!/bin/bash
# GitLab Runner Setup Script for Localhost Deployment
# This script helps set up a GitLab Runner on localhost

set -e

echo "========================================="
echo "GitLab Runner Setup for Localhost"
echo "========================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   echo -e "${RED}This script should not be run as root${NC}"
   echo "Please run without sudo. It will ask for password when needed."
   exit 1
fi

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Check prerequisites
echo "Checking prerequisites..."
echo ""

# Check Docker
if command -v docker &> /dev/null; then
    print_success "Docker is installed: $(docker --version)"
else
    print_error "Docker is not installed"
    echo "Please install Docker first: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check if user can run Docker
if docker ps &> /dev/null; then
    print_success "Docker is accessible"
else
    print_error "Cannot access Docker"
    echo "You may need to add your user to the docker group:"
    echo "  sudo usermod -aG docker $USER"
    echo "Then log out and log back in."
    exit 1
fi

# Check GitLab Runner
if command -v gitlab-runner &> /dev/null; then
    print_success "GitLab Runner is installed: $(gitlab-runner --version | head -n1)"
    RUNNER_INSTALLED=true
else
    print_info "GitLab Runner is not installed"
    RUNNER_INSTALLED=false
fi

echo ""
echo "========================================="
echo "GitLab Runner Installation"
echo "========================================="
echo ""

if [ "$RUNNER_INSTALLED" = false ]; then
    read -p "Install GitLab Runner? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "Installing GitLab Runner..."

        # Detect OS
        if [[ "$OSTYPE" == "linux-gnu"* ]]; then
            # Linux
            sudo curl -L --output /usr/local/bin/gitlab-runner https://gitlab-runner-downloads.s3.amazonaws.com/latest/binaries/gitlab-runner-linux-amd64
            sudo chmod +x /usr/local/bin/gitlab-runner
            sudo useradd --comment 'GitLab Runner' --create-home gitlab-runner --shell /bin/bash 2>/dev/null || true
            sudo gitlab-runner install --user=gitlab-runner --working-directory=/home/gitlab-runner
            sudo gitlab-runner start
            print_success "GitLab Runner installed successfully"
        elif [[ "$OSTYPE" == "darwin"* ]]; then
            # macOS
            if command -v brew &> /dev/null; then
                brew install gitlab-runner
                brew services start gitlab-runner
                print_success "GitLab Runner installed successfully"
            else
                print_error "Homebrew not found. Please install it first: https://brew.sh/"
                exit 1
            fi
        else
            print_error "Unsupported operating system"
            exit 1
        fi
    fi
fi

# Add gitlab-runner to docker group
if id "gitlab-runner" &>/dev/null; then
    print_info "Adding gitlab-runner user to docker group..."
    sudo usermod -aG docker gitlab-runner 2>/dev/null || true
    print_success "gitlab-runner user added to docker group"
fi

echo ""
echo "========================================="
echo "GitLab Runner Registration"
echo "========================================="
echo ""

print_info "To register your runner, you need:"
print_info "1. Your GitLab instance URL (e.g., https://gitlab.com/)"
print_info "2. Your project's registration token"
print_info "   Find it at: Project → Settings → CI/CD → Runners"
echo ""

read -p "Register GitLab Runner now? (y/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    read -p "Enter GitLab URL [https://gitlab.com/]: " GITLAB_URL
    GITLAB_URL=${GITLAB_URL:-https://gitlab.com/}

    read -p "Enter registration token: " REGISTRATION_TOKEN

    if [ -z "$REGISTRATION_TOKEN" ]; then
        print_error "Registration token cannot be empty"
        exit 1
    fi

    read -p "Enter runner description [localhost-shell-runner]: " RUNNER_DESC
    RUNNER_DESC=${RUNNER_DESC:-localhost-shell-runner}

    print_info "Registering runner..."
    sudo gitlab-runner register \
        --non-interactive \
        --url "$GITLAB_URL" \
        --registration-token "$REGISTRATION_TOKEN" \
        --executor "shell" \
        --description "$RUNNER_DESC" \
        --tag-list "localhost,shell" \
        --run-untagged="false" \
        --locked="false"

    print_success "Runner registered successfully!"

    # Restart runner
    print_info "Restarting GitLab Runner..."
    sudo gitlab-runner restart
    print_success "GitLab Runner restarted"
fi

echo ""
echo "========================================="
echo "Verification"
echo "========================================="
echo ""

# Verify runner is running
if sudo gitlab-runner status | grep -q "running"; then
    print_success "GitLab Runner is running"
else
    print_error "GitLab Runner is not running"
    echo "Try: sudo gitlab-runner start"
fi

# List registered runners
echo ""
print_info "Registered runners:"
sudo gitlab-runner list

echo ""
echo "========================================="
echo "Setup Complete!"
echo "========================================="
echo ""
print_success "Your GitLab Runner is ready for localhost deployments"
echo ""
echo "Next steps:"
echo "1. Ensure your .gitlab-ci.yml is in your repository"
echo "2. Commit and push your code"
echo "3. The pipeline will automatically start"
echo "4. Use the manual deploy jobs to deploy to localhost"
echo ""
echo "For more information, see PIPELINE.md"
echo ""

# Create deployment directories
print_info "Creating deployment directories..."
sudo mkdir -p /opt/deployments
sudo chown -R gitlab-runner:gitlab-runner /opt/deployments
print_success "Deployment directories created at /opt/deployments"

echo ""
print_success "All done! 🎉"
