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
echo -e "${BLUE}║   MongoDB Cluster Startup Sequence     ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}\n"

# Step 0: Initialize data directories
echo -e "${YELLOW}Step 0/4: Initializing data directories...${NC}"
bash init-data-dirs.sh

if [ $? -ne 0 ]; then
  echo -e "${RED}✗ Failed to initialize data directories${NC}"
  exit 1
fi

echo -e ""

# Step 1: Start MongoDB containers only
echo -e "${YELLOW}Step 1/4: Starting MongoDB containers (mongo1, mongo2, mongo3)...${NC}"
docker-compose up -d mongo1 mongo2 mongo3

if [ $? -ne 0 ]; then
  echo -e "${RED}✗ Failed to start MongoDB containers${NC}"
  exit 1
fi

echo -e "${GREEN}✓ MongoDB containers started${NC}\n"

# Step 2: Wait for MongoDB to be healthy
echo -e "${YELLOW}Step 2/4: Waiting for MongoDB instances to be healthy...${NC}"
MAX_RETRIES=60
RETRY_COUNT=0

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
  # Check if all 3 MongoDB instances are healthy
  MONGO1_HEALTH=$(docker inspect --format='{{.State.Health.Status}}' mongo1 2>/dev/null)
  MONGO2_HEALTH=$(docker inspect --format='{{.State.Health.Status}}' mongo2 2>/dev/null)
  MONGO3_HEALTH=$(docker inspect --format='{{.State.Health.Status}}' mongo3 2>/dev/null)

  if [ "$MONGO1_HEALTH" = "healthy" ] && [ "$MONGO2_HEALTH" = "healthy" ] && [ "$MONGO3_HEALTH" = "healthy" ]; then
    echo -e "${GREEN}✓ All MongoDB instances are healthy${NC}\n"
    break
  fi

  RETRY_COUNT=$((RETRY_COUNT + 1))
  PERCENT=$((RETRY_COUNT * 100 / MAX_RETRIES))
  echo -ne "${YELLOW}  Waiting... ${PERCENT}% (${RETRY_COUNT}/${MAX_RETRIES})${NC}\r"
  sleep 1
done

if [ $RETRY_COUNT -ge $MAX_RETRIES ]; then
  echo -e "${RED}✗ MongoDB instances did not become healthy within timeout${NC}"
  exit 1
fi

# Step 3: Initialize replica set
echo -e "${YELLOW}Step 3/4: Initializing replica set...${NC}"
bash init-replica-set.sh

if [ $? -ne 0 ]; then
  echo -e "${RED}✗ Failed to initialize replica set${NC}"
  exit 1
fi

echo -e "${GREEN}✓ Replica set initialized${NC}\n"

# Step 4: Start remaining services
echo -e "${YELLOW}Step 4/4: Starting remaining services (Mongo Express, Prometheus, Grafana)...${NC}"
docker-compose up -d mongo-express mongodb_exporter prometheus grafana

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✓ All services started successfully!${NC}\n"

  # Wait a bit for services to be ready
  echo -e "${YELLOW}Waiting for all services to be fully ready (15 seconds)...${NC}"
  sleep 15

  # Display summary
  echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
  echo -e "${BLUE}║      Cluster Started Successfully!     ║${NC}"
  echo -e "${BLUE}╚════════════════════════════════════════╝${NC}\n"

  echo -e "${GREEN}Services Status:${NC}"
  docker-compose ps

  echo -e "\n${GREEN}Access Points:${NC}"
  echo -e "  ${YELLOW}Mongo Express:${NC}    http://localhost:8081"
  echo -e "  ${YELLOW}Grafana:${NC}          http://localhost:3000"
  echo -e "  ${YELLOW}Prometheus:${NC}       http://localhost:9090"
  echo -e "  ${YELLOW}MongoDB Exporter:${NC}  http://localhost:9216/metrics"

  echo -e "\n${GREEN}MongoDB Connection String:${NC}"
  echo -e "  mongodb://admin:qwerty1234567890@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin"

else
  echo -e "${RED}✗ Failed to start remaining services${NC}"
  exit 1
fi
