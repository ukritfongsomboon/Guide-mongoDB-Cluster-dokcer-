#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Starting MongoDB Cluster...${NC}\n"

# Start all services
docker-compose up -d

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✓ Containers started successfully!${NC}\n"

  # Wait for services to be ready
  echo -e "${YELLOW}Waiting for services to be ready (30 seconds)...${NC}"
  sleep 30

  # Initialize replica set
  echo -e "${YELLOW}Initializing replica set...${NC}"
  bash init-replica-set.sh
else
  echo -e "${RED}✗ Failed to start containers${NC}"
  exit 1
fi
