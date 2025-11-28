#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Waiting for MongoDB instances to be ready...${NC}"
sleep 10

echo -e "${YELLOW}Initializing Replica Set...${NC}"

# Initialize the replica set
docker exec mongo1 mongosh --eval "
rs.initiate({
  _id: 'myReplicaSet',
  members: [
    {_id: 0, host: 'mongo1:27017'},
    {_id: 1, host: 'mongo2:27017'},
    {_id: 2, host: 'mongo3:27017'}
  ]
})" --authenticationDatabase=admin -u admin -p qwerty1234567890

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✓ Replica set initialized successfully!${NC}"
else
  echo -e "${RED}✗ Failed to initialize replica set${NC}"
  exit 1
fi

# Wait for replica set to stabilize
echo -e "${YELLOW}Waiting for replica set to stabilize...${NC}"
sleep 5

# Check replica set status
echo -e "${YELLOW}Checking replica set status...${NC}"
docker exec mongo1 mongosh --eval "rs.status()" --authenticationDatabase=admin -u admin -p qwerty1234567890

echo -e "${GREEN}Setup complete!${NC}"
echo -e "${GREEN}You can now access:${NC}"
echo -e "${GREEN}  - MongoDB Replica Set: mongodb://admin:qwerty1234567890@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin${NC}"
echo -e "${GREEN}  - Mongo Express: http://localhost:8081${NC}"
echo -e "${GREEN}  - Mongo Express Credentials: admin / qwerty1234567890${NC}"
