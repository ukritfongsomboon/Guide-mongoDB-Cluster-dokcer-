#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== MongoDB Cluster Test Suite ===${NC}\n"

# Test 1: Check if all containers are running
echo -e "${YELLOW}Test 1: Checking if all containers are running...${NC}"
containers=("mongo1" "mongo2" "mongo3" "mongo-express")
all_running=true

for container in "${containers[@]}"; do
  if docker ps --filter "name=$container" --filter "status=running" | grep -q "$container"; then
    echo -e "${GREEN}✓ $container is running${NC}"
  else
    echo -e "${RED}✗ $container is NOT running${NC}"
    all_running=false
  fi
done

if [ "$all_running" = false ]; then
  echo -e "${RED}Please start the containers with: docker-compose up -d${NC}"
  exit 1
fi

# Test 2: Check replica set status
echo -e "\n${YELLOW}Test 2: Checking replica set status...${NC}"
docker exec mongo1 mongosh --eval "rs.status()" --authenticationDatabase=admin -u admin -p qwerty1234567890

# Test 3: Create a test database and collection
echo -e "\n${YELLOW}Test 3: Creating test database and collection...${NC}"
docker exec mongo1 mongosh --eval "
db.getSiblingDB('test').testCollection.insertOne({
  test: true,
  timestamp: new Date(),
  message: 'Test document from cluster test'
});
print('✓ Document inserted successfully');
" --authenticationDatabase=admin -u admin -p qwerty1234567890

# Test 4: Read from all nodes
echo -e "\n${YELLOW}Test 4: Reading from all nodes...${NC}"
for node in mongo1 mongo2 mongo3; do
  echo -e "${BLUE}Reading from $node:${NC}"
  docker exec $node mongosh --eval "
  db.getSiblingDB('test').testCollection.findOne();
  " --authenticationDatabase=admin -u admin -p qwerty1234567890
done

# Test 5: Verify Mongo Express accessibility
echo -e "\n${YELLOW}Test 5: Verifying Mongo Express accessibility...${NC}"
if docker ps --filter "name=mongo-express" --filter "status=running" | grep -q "mongo-express"; then
  echo -e "${GREEN}✓ Mongo Express is running on http://localhost:8081${NC}"
  echo -e "${GREEN}✓ Credentials: admin / qwerty1234567890${NC}"
else
  echo -e "${RED}✗ Mongo Express is not running${NC}"
fi

echo -e "\n${GREEN}=== All tests completed! ===${NC}"
