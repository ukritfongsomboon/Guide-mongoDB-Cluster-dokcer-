#!/bin/bash

# Load environment variables from .env file
if [ -f .env ]; then
  export $(cat .env | grep -v '#' | xargs)
fi

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Initializing Data Directories        ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}\n"

# List of directories to create
DIRS=(
  "./data"
  "./data/mongo1"
  "./data/mongo2"
  "./data/mongo3"
  "./data/prometheus"
  "./data/grafana"
)

# Create directories
echo -e "${YELLOW}Creating directories...${NC}"
for dir in "${DIRS[@]}"; do
  if [ ! -d "$dir" ]; then
    mkdir -p "$dir"
    echo -e "${GREEN}✓ Created: $dir${NC}"
  else
    echo -e "${YELLOW}→ Already exists: $dir${NC}"
  fi
done

echo -e "\n${YELLOW}Setting permissions...${NC}"

# Set permissions for data directories
chmod 755 ./data
chmod 755 ./data/mongo1
chmod 755 ./data/mongo2
chmod 755 ./data/mongo3
chmod 755 ./data/prometheus
chmod 755 ./data/grafana

echo -e "${GREEN}✓ Permissions set correctly${NC}"

# Check if mongodb.key exists
echo -e "\n${YELLOW}Checking mongodb.key...${NC}"
if [ ! -f "./mongodb.key" ]; then
  echo -e "${RED}✗ mongodb.key not found!${NC}"
  echo -e "${YELLOW}Creating mongodb.key...${NC}"

  # Try to create using openssl
  if command -v openssl &> /dev/null; then
    openssl rand -base64 756 > mongodb.key
    chmod 400 mongodb.key
    echo -e "${GREEN}✓ Created: mongodb.key${NC}"
  else
    echo -e "${RED}✗ openssl not found. Please create mongodb.key manually:${NC}"
    echo -e "${YELLOW}  openssl rand -base64 756 > mongodb.key${NC}"
    echo -e "${YELLOW}  chmod 400 mongodb.key${NC}"
  fi
else
  echo -e "${GREEN}✓ mongodb.key exists${NC}"
fi

echo -e "\n${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║    Initialization Complete!            ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}\n"

echo -e "${GREEN}Ready to start cluster with:${NC}"
echo -e "${YELLOW}  bash start-cluster.sh${NC}\n"
