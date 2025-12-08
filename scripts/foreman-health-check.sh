#!/bin/bash
# Foreman/Katello Health Check Script
# Performs comprehensive health checks on Foreman/Katello server

set -e

# Load environment variables
if [ -f "$(dirname "$0")/../.env" ]; then
    source "$(dirname "$0")/../.env"
fi

# Configuration
FOREMAN_URL="${FOREMAN_URL:-https://foreman.example.com}"
FOREMAN_USER="${FOREMAN_USERNAME:-admin}"
FOREMAN_PASS="${FOREMAN_PASSWORD}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Counters
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_WARNING=0

echo -e "${GREEN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║   Foreman/Katello Health Check                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

# Function to check HTTP endpoint
check_http() {
    local name=$1
    local url=$2
    local expected_code=${3:-200}

    echo -n "  Checking $name... "

    HTTP_CODE=$(curl -k -s -o /dev/null -w "%{http_code}" \
        -u "$FOREMAN_USER:$FOREMAN_PASS" \
        "$url" 2>/dev/null || echo "000")

    if [ "$HTTP_CODE" = "$expected_code" ]; then
        echo -e "${GREEN}✓ OK${NC} (HTTP $HTTP_CODE)"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}✗ FAILED${NC} (HTTP $HTTP_CODE, expected $expected_code)"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Function to check JSON response
check_json() {
    local name=$1
    local url=$2
    local jq_filter=$3

    echo -n "  Checking $name... "

    RESPONSE=$(curl -k -s \
        -u "$FOREMAN_USER:$FOREMAN_PASS" \
        "$url" 2>/dev/null)

    RESULT=$(echo "$RESPONSE" | jq -r "$jq_filter" 2>/dev/null || echo "error")

    if [ "$RESULT" != "error" ] && [ -n "$RESULT" ]; then
        echo -e "${GREEN}✓ OK${NC} ($RESULT)"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}✗ FAILED${NC}"
        ((TESTS_FAILED++))
        return 1
    fi
}

# 1. API Connectivity
echo -e "\n${YELLOW}[1] API Connectivity Tests${NC}"
check_http "API Status" "$FOREMAN_URL/api/status"
check_json "API Version" "$FOREMAN_URL/api/status" '.api_version'
check_json "Foreman Version" "$FOREMAN_URL/api/status" '.version'

# 2. Katello Services
echo -e "\n${YELLOW}[2] Katello Service Tests${NC}"
check_http "Katello API" "$FOREMAN_URL/katello/api/ping"

PING_RESULT=$(curl -k -s -u "$FOREMAN_USER:$FOREMAN_PASS" \
    "$FOREMAN_URL/katello/api/ping" 2>/dev/null)

echo -n "  Checking Foreman service... "
FOREMAN_STATUS=$(echo "$PING_RESULT" | jq -r '.services.foreman.status' 2>/dev/null)
if [ "$FOREMAN_STATUS" = "ok" ]; then
    echo -e "${GREEN}✓ OK${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi

echo -n "  Checking Candlepin service... "
CANDLEPIN_STATUS=$(echo "$PING_RESULT" | jq -r '.services.candlepin.status' 2>/dev/null)
if [ "$CANDLEPIN_STATUS" = "ok" ]; then
    echo -e "${GREEN}✓ OK${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi

echo -n "  Checking Pulp service... "
PULP_STATUS=$(echo "$PING_RESULT" | jq -r '.services.pulp3.status' 2>/dev/null)
if [ "$PULP_STATUS" = "ok" ]; then
    echo -e "${GREEN}✓ OK${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi

# 3. Core Resources
echo -e "\n${YELLOW}[3] Core Resource Tests${NC}"
check_json "Organizations" "$FOREMAN_URL/api/organizations" '.total'
check_json "Locations" "$FOREMAN_URL/api/locations" '.total'
check_json "Users" "$FOREMAN_URL/api/users" '.total'

# 4. Content Management
echo -e "\n${YELLOW}[4] Content Management Tests${NC}"

ORG_ID=$(curl -k -s -u "$FOREMAN_USER:$FOREMAN_PASS" \
    "$FOREMAN_URL/api/organizations" | jq -r '.results[0].id' 2>/dev/null)

if [ -n "$ORG_ID" ] && [ "$ORG_ID" != "null" ]; then
    check_json "Lifecycle Environments" \
        "$FOREMAN_URL/katello/api/organizations/$ORG_ID/environments" '.total'
    check_json "Content Views" \
        "$FOREMAN_URL/katello/api/organizations/$ORG_ID/content_views" '.total'
    check_json "Activation Keys" \
        "$FOREMAN_URL/katello/api/organizations/$ORG_ID/activation_keys" '.total'
else
    echo -e "${RED}  Cannot test - No organizations found${NC}"
    ((TESTS_WARNING++))
fi

# 5. System Resources (if SSH access available)
echo -e "\n${YELLOW}[5] System Resource Tests (SSH required)${NC}"

if command -v ssh >/dev/null 2>&1; then
    FOREMAN_HOST=$(echo "$FOREMAN_URL" | sed 's|https://||' | sed 's|http://||' | cut -d'/' -f1)

    if ssh -o ConnectTimeout=5 -o BatchMode=yes "$FOREMAN_HOST" exit 2>/dev/null; then
        echo -n "  Checking disk space... "
        DISK_USAGE=$(ssh "$FOREMAN_HOST" "df -h /var/lib/pulp | tail -1 | awk '{print \$5}'" | tr -d '%')
        if [ "$DISK_USAGE" -lt 80 ]; then
            echo -e "${GREEN}✓ OK${NC} (${DISK_USAGE}% used)"
            ((TESTS_PASSED++))
        elif [ "$DISK_USAGE" -lt 90 ]; then
            echo -e "${YELLOW}⚠ WARNING${NC} (${DISK_USAGE}% used)"
            ((TESTS_WARNING++))
        else
            echo -e "${RED}✗ CRITICAL${NC} (${DISK_USAGE}% used)"
            ((TESTS_FAILED++))
        fi

        echo -n "  Checking memory... "
        MEM_AVAILABLE=$(ssh "$FOREMAN_HOST" "free -g | grep Mem | awk '{print \$7}'")
        if [ "$MEM_AVAILABLE" -gt 2 ]; then
            echo -e "${GREEN}✓ OK${NC} (${MEM_AVAILABLE}GB available)"
            ((TESTS_PASSED++))
        else
            echo -e "${YELLOW}⚠ WARNING${NC} (${MEM_AVAILABLE}GB available)"
            ((TESTS_WARNING++))
        fi
    else
        echo -e "${YELLOW}  Skipped - No SSH access${NC}"
    fi
else
    echo -e "${YELLOW}  Skipped - SSH not available${NC}"
fi

# 6. Database Check
echo -e "\n${YELLOW}[6] Database Tests${NC}"
check_json "Host Count" "$FOREMAN_URL/api/hosts" '.total'
check_json "Smart Proxies" "$FOREMAN_URL/api/smart_proxies" '.total'

# Summary
echo -e "\n${GREEN}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║   Health Check Summary                                    ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

TOTAL_TESTS=$((TESTS_PASSED + TESTS_FAILED + TESTS_WARNING))

echo -e "  Total Tests:   $TOTAL_TESTS"
echo -e "  ${GREEN}Passed:        $TESTS_PASSED${NC}"
echo -e "  ${RED}Failed:        $TESTS_FAILED${NC}"
echo -e "  ${YELLOW}Warnings:      $TESTS_WARNING${NC}"

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "\n${GREEN}✓ Overall Status: HEALTHY${NC}"
    exit 0
elif [ $TESTS_FAILED -lt 3 ]; then
    echo -e "\n${YELLOW}⚠ Overall Status: DEGRADED${NC}"
    exit 1
else
    echo -e "\n${RED}✗ Overall Status: UNHEALTHY${NC}"
    exit 2
fi
