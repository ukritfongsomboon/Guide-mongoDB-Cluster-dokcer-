#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Stopping MongoDB Cluster...${NC}\n"

docker-compose down

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✓ Cluster stopped successfully!${NC}"
else
  echo -e "${RED}✗ Failed to stop cluster${NC}"
  exit 1
fi
