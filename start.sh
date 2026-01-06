#!/bin/bash

# Config file path
ENV_FILE=".env"

# Function to extract variables from .env file
get_val() {
    [ -f "$ENV_FILE" ] && grep "^$1=" "$ENV_FILE" | cut -d'=' -f2
}

echo -e "\033[1;34m[INFO]\033[0m Loading configurations..."

# 1. Setup GITLAB_HOME
GITLAB_HOME=$(get_val "GITLAB_HOME")
if [ -z "$GITLAB_HOME" ]; then
    read -p "Enter GITLAB_HOME (default: /srv/gitlab): " IN_GH
    GITLAB_HOME=${IN_GH:-/srv/gitlab}
fi

# 2. Setup GITLAB_RUNNER_HOME
GITLAB_RUNNER_HOME=$(get_val "GITLAB_RUNNER_HOME")
if [ -z "$GITLAB_RUNNER_HOME" ]; then
    read -p "Enter GITLAB_RUNNER_HOME (default: /srv/gitlab-runner): " IN_GRH
    GITLAB_RUNNER_HOME=${IN_GRH:-/srv/gitlab-runner}
fi

# 3. Setup GITLAB_PORT
GITLAB_PORT=$(get_val "GITLAB_PORT")
if [ -z "$GITLAB_PORT" ]; then
    read -p "Enter GitLab Port (default: 8998): " IN_PORT
    GITLAB_PORT=${IN_PORT:-8998}
fi

# 4. Setup HOST_IP
HOST_IP=$(get_val "HOST_IP")
if [ -z "$HOST_IP" ]; then
    DETECTED_IP=$(hostname -I | awk '{print $1}')
    read -p "Enter Host IP (detected: $DETECTED_IP): " IN_IP
    HOST_IP=${IN_IP:-$DETECTED_IP}
fi

# Save all to .env file only
cat > "$ENV_FILE" <<EOF
GITLAB_HOME=$GITLAB_HOME
GITLAB_RUNNER_HOME=$GITLAB_RUNNER_HOME
HOST_IP=$HOST_IP
GITLAB_PORT=$GITLAB_PORT
EOF

# Export variables for the current execution session
export GITLAB_HOME GITLAB_RUNNER_HOME HOST_IP GITLAB_PORT

echo -e "\033[0;32m[OK]\033[0m Variables saved to $ENV_FILE and exported for this run."

# Check for root
if [ "$EUID" -ne 0 ]; then
    echo -e "\033[0;31m[ERROR]\033[0m Run with sudo."
    exit 1
fi

# Create network if missing
NET="gitlab-net"
if ! docker network ls | grep -q "$NET"; then
    echo "🔧 Creating network: $NET"
    docker network create "$NET"
fi

# Detect Docker Compose command
if docker compose version &>/dev/null; then
    DCMD="docker compose"
elif docker-compose version &>/dev/null; then
    DCMD="docker-compose"
else
    echo -e "\033[0;31m[ERROR]\033[0m Docker Compose not found."
    exit 1
fi

# Bring up the stack
echo "🚀 Running $DCMD up..."
$DCMD up -d

if [ $? -eq 0 ]; then
    echo -e "\033[0;32m[SUCCESS]\033[0m GitLab is up: http://$HOST_IP:$GITLAB_PORT"
else
    echo -e "\033[0;31m[ERROR]\033[0m Startup failed."
    exit 1
fi
