#!/bin/bash
# =============================================================================
# Deployment Script for Findly Now
# =============================================================================
# This script automates deployment to Gigalixir with pre-flight checks
# Usage: ./scripts/deploy.sh [environment]
# Environments: staging, production
# =============================================================================

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Default environment
ENVIRONMENT=${1:-staging}

# Configuration based on environment
if [ "$ENVIRONMENT" == "production" ]; then
    APP_NAME="findly-now-prod"
    BRANCH="main"
elif [ "$ENVIRONMENT" == "staging" ]; then
    APP_NAME="findly-now-staging"
    BRANCH="develop"
else
    echo -e "${RED}Error: Invalid environment. Use 'staging' or 'production'${NC}"
    exit 1
fi

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploying to $ENVIRONMENT${NC}"
echo -e "${GREEN}App: $APP_NAME${NC}"
echo -e "${GREEN}Branch: $BRANCH${NC}"
echo -e "${GREEN}========================================${NC}"

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Pre-flight checks
echo -e "\n${YELLOW}Running pre-flight checks...${NC}"

# Check for required tools
if ! command_exists gigalixir; then
    echo -e "${RED}Error: gigalixir CLI not installed${NC}"
    echo "Install with: pip install gigalixir"
    exit 1
fi

if ! command_exists mix; then
    echo -e "${RED}Error: Elixir/Mix not installed${NC}"
    exit 1
fi

if ! command_exists npm; then
    echo -e "${RED}Error: Node.js/npm not installed${NC}"
    exit 1
fi

# Check if on correct branch
CURRENT_BRANCH=$(git branch --show-current)
if [ "$CURRENT_BRANCH" != "$BRANCH" ]; then
    echo -e "${YELLOW}Warning: Not on $BRANCH branch (current: $CURRENT_BRANCH)${NC}"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check for uncommitted changes
if ! git diff-index --quiet HEAD --; then
    echo -e "${YELLOW}Warning: You have uncommitted changes${NC}"
    git status --short
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Run tests
echo -e "\n${YELLOW}Running tests...${NC}"
MIX_ENV=test mix test || {
    echo -e "${RED}Tests failed! Aborting deployment.${NC}"
    exit 1
}

# Check formatting
echo -e "\n${YELLOW}Checking code formatting...${NC}"
mix format --check-formatted || {
    echo -e "${RED}Code is not formatted! Run 'mix format' and commit.${NC}"
    exit 1
}

# Run Credo
echo -e "\n${YELLOW}Running Credo...${NC}"
mix credo --strict || {
    echo -e "${YELLOW}Warning: Credo found issues (continuing anyway)${NC}"
}

# Compile without warnings
echo -e "\n${YELLOW}Compiling application...${NC}"
MIX_ENV=prod mix compile --warnings-as-errors || {
    echo -e "${RED}Compilation warnings found! Fix before deploying.${NC}"
    exit 1
}

# Build assets
echo -e "\n${YELLOW}Building assets...${NC}"
cd assets && npm ci && npm run deploy && cd ..
MIX_ENV=prod mix phx.digest

# Login to Gigalixir
echo -e "\n${YELLOW}Logging into Gigalixir...${NC}"
gigalixir login || {
    echo -e "${RED}Failed to login to Gigalixir${NC}"
    exit 1
}

# Add Gigalixir remote if not exists
if ! git remote | grep -q gigalixir; then
    echo -e "${YELLOW}Adding Gigalixir remote...${NC}"
    gigalixir git:remote $APP_NAME
fi

# Deploy to Gigalixir
echo -e "\n${GREEN}Deploying to Gigalixir...${NC}"
git push gigalixir $BRANCH:master --force || {
    echo -e "${RED}Deployment failed!${NC}"
    exit 1
}

# Wait for deployment to complete
echo -e "\n${YELLOW}Waiting for deployment to complete...${NC}"
sleep 30

# Run migrations
echo -e "\n${YELLOW}Running database migrations...${NC}"
gigalixir run mix ecto.migrate -a $APP_NAME || {
    echo -e "${YELLOW}Warning: Migration may have already run${NC}"
}

# Health check
echo -e "\n${YELLOW}Running health check...${NC}"
HEALTH_URL="https://$APP_NAME.gigalixirapp.com/health"
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" $HEALTH_URL)

if [ "$HTTP_STATUS" == "200" ]; then
    echo -e "${GREEN}Health check passed!${NC}"
else
    echo -e "${RED}Health check failed! Status: $HTTP_STATUS${NC}"
    echo -e "${YELLOW}Check logs with: gigalixir logs -a $APP_NAME${NC}"
    exit 1
fi

# Show app status
echo -e "\n${YELLOW}App status:${NC}"
gigalixir ps -a $APP_NAME

# Show recent logs
echo -e "\n${YELLOW}Recent logs:${NC}"
gigalixir logs -a $APP_NAME --lines 20

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment successful!${NC}"
echo -e "${GREEN}App URL: https://$APP_NAME.gigalixirapp.com${NC}"
echo -e "${GREEN}========================================${NC}"

# Post-deployment reminders
echo -e "\n${YELLOW}Post-deployment checklist:${NC}"
echo "[ ] Test critical user flows"
echo "[ ] Check error tracking dashboard"
echo "[ ] Monitor performance metrics"
echo "[ ] Verify email delivery"
echo "[ ] Test media uploads"

# Optional: Send deployment notification
# curl -X POST https://hooks.slack.com/services/YOUR/SLACK/WEBHOOK \
#   -H 'Content-type: application/json' \
#   --data "{\"text\":\"Successfully deployed to $ENVIRONMENT\"}"