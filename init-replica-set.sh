#!/bin/bash

# Load environment variables from .env file
if [ -f .env ]; then
  export $(cat .env | grep -v '#' | xargs)
fi

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Use environment variables or default values
MONGO_USERNAME=${MONGO_USERNAME:-admin}
MONGO_PASSWORD=${MONGO_PASSWORD:-qwerty1234567890}

echo -e "${YELLOW}Waiting for MongoDB instances to be ready...${NC}"
sleep 10

echo -e "${YELLOW}Initializing Replica Set...${NC}"

# Try to initialize the replica set
INIT_OUTPUT=$(docker exec mongo1 mongosh --eval "
rs.initiate({
  _id: 'myReplicaSet',
  members: [
    {_id: 0, host: 'mongo1:27017'},
    {_id: 1, host: 'mongo2:27017'},
    {_id: 2, host: 'mongo3:27017'}
  ]
})" --authenticationDatabase=admin -u $MONGO_USERNAME -p $MONGO_PASSWORD 2>&1)

# Check if already initialized or successfully initialized
if echo "$INIT_OUTPUT" | grep -q "already initialized\|ok.*1"; then
  echo -e "${GREEN}✓ Replica set is ready!${NC}"

  # Wait for replica set to stabilize
  echo -e "${YELLOW}Waiting for replica set to stabilize...${NC}"
  sleep 5

  # Check replica set status
  echo -e "${YELLOW}Checking replica set status...${NC}"
  docker exec mongo1 mongosh --eval "rs.status()" --authenticationDatabase=admin -u $MONGO_USERNAME -p $MONGO_PASSWORD
else
  echo -e "${RED}✗ Failed to initialize replica set${NC}"
  echo -e "${RED}Error: $INIT_OUTPUT${NC}"
  exit 1
fi

echo -e "\n${GREEN}Setup complete!${NC}"
echo -e "${GREEN}You can now access:${NC}"
echo -e "${GREEN}  - MongoDB Replica Set: mongodb://$MONGO_USERNAME:$MONGO_PASSWORD@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin${NC}"
echo -e "${GREEN}  - Mongo Express: http://localhost:8081${NC}"
