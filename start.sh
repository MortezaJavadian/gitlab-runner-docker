#!/bin/bash

# Configuration file
ENV_FILE=".env"

# Function to read variables from .env
get_from_env() {
    if [ -f "$ENV_FILE" ]; then
        grep "^$1=" "$ENV_FILE" | cut -d'=' -f2
    fi
}

echo -e "\033[1;34m[CONFIG]\033[0m Checking environment variables..."

# 1. Setup GITLAB_HOME
GITLAB_HOME=$(get_from_env "GITLAB_HOME")
if [ -z "$GITLAB_HOME" ]; then
    read -p "Enter GITLAB_HOME path (default: /srv/gitlab): " USER_GH
    GITLAB_HOME=${USER_GH:-/srv/gitlab}
fi

# 2. Setup GITLAB_RUNNER_HOME
GITLAB_RUNNER_HOME=$(get_from_env "GITLAB_RUNNER_HOME")
if [ -z "$GITLAB_RUNNER_HOME" ]; then
    read -p "Enter GITLAB_RUNNER_HOME path (default: /srv/gitlab-runner): " USER_GRH
    GITLAB_RUNNER_HOME=${USER_GRH:-/srv/gitlab-runner}
fi

# 3. Setup GITLAB_PORT
GITLAB_PORT=$(get_from_env "GITLAB_PORT")
if [ -z "$GITLAB_PORT" ]; then
    read -p "Enter GitLab Port (default: 8998): " USER_PORT
    GITLAB_PORT=${USER_PORT:-8998}
fi

# 4. Setup HOST_IP
HOST_IP=$(get_from_env "HOST_IP")
if [ -z "$HOST_IP" ]; then
    DETECTED_IP=$(hostname -I | awk '{print $1}')
    read -p "Enter Host IP (detected: $DETECTED_IP): " USER_IP
    HOST_IP=${USER_IP:-$DETECTED_IP}
fi

# Save all variables to .env (does not touch ~/.bashrc)
cat > "$ENV_FILE" <<EOF
GITLAB_HOME=$GITLAB_HOME
GITLAB_RUNNER_HOME=$GITLAB_RUNNER_HOME
HOST_IP=$HOST_IP
GITLAB_PORT=$GITLAB_PORT
EOF

echo -e "\033[0;32m[OK]\033[0m Environment variables saved to $ENV_FILE"

# Check for root privileges
if [ "$EUID" -ne 0 ]; then
    echo -e "\033[0;31m[ERROR]\033[0m Please run as root (sudo ./start.sh)"
    exit 1
fi

# Create Docker network if it doesn't exist
NETWORK_NAME="gitlab-net"
if ! docker network ls | grep -q "$NETWORK_NAME"; then
    echo "🔧 Creating network $NETWORK_NAME..."
    docker network create "$NETWORK_NAME"
fi

# Detect Docker Compose command (V2 or V1)
if docker compose version &>/dev/null; then
    COMPOSE_CMD="docker compose"
elif docker-compose version &>/dev/null; then
    COMPOSE_CMD="docker-compose"
else
    echo -e "\033[0;31m[ERROR]\033[0m Docker Compose not found. Please install it."
    exit 1
fi

# Start the containers
echo "🚀 Using '$COMPOSE_CMD' to bring up the stack..."
$COMPOSE_CMD up -d

if [[ $? -eq 0 ]]; then
    echo -e "\033[0;32m[SUCCESS]\033[0m GitLab is starting up!"
    echo -e "Access it at: http://$HOST_IP:$GITLAB_PORT"
else
    echo -e "\033[0;31m[ERROR]\033[0m Failed to start the stack."
    exit 1
fi
