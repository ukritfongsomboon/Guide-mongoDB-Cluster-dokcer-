#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== MongoDB Cluster Status ===${NC}\n"

# Check container status
echo -e "${YELLOW}Container Status:${NC}"
docker ps --filter "name=mongo" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Check replica set status
echo -e "\n${YELLOW}Replica Set Status:${NC}"
docker exec mongo1 mongosh --eval "
try {
  const status = rs.status();
  print('Members:');
  status.members.forEach(member => {
    const healthStr = member.health === 1 ? '✓ Healthy' : '✗ Unhealthy';
    const stateStr = member.state === 1 ? 'PRIMARY' : (member.state === 2 ? 'SECONDARY' : 'UNKNOWN');
    print('  ' + member.name + ': ' + stateStr + ' (' + healthStr + ')');
  });
} catch (e) {
  print('Error: Replica set not initialized yet');
}
" --authenticationDatabase=admin -u admin -p qwerty1234567890 2>/dev/null || echo "Waiting for replica set initialization..."

# Check Mongo Express
echo -e "\n${YELLOW}Mongo Express Status:${NC}"
if docker ps --filter "name=mongo-express" --filter "status=running" | grep -q "mongo-express"; then
  echo -e "${GREEN}✓ Mongo Express is running${NC}"
  echo -e "  URL: http://localhost:8081"
else
  echo -e "${RED}✗ Mongo Express is not running${NC}"
fi

echo -e "\n${BLUE}=== End of Status ===${NC}"
