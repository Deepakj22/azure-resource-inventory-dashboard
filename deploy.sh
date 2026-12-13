#!/bin/bash
# Deploy Azure Resource Inventory Workbook
# Usage: ./deploy.sh <resource-group> <workspace-id> [management-group-name]

set -e

RESOURCE_GROUP=${1:-"rg-monitoring"}
WORKSPACE_ID=${2:-"<log-analytics-workspace-id>"}
MG_NAME=${3:-""}
WORKBOOK_NAME="Azure Resource Inventory"

echo "=========================================="
echo "Deploying Azure Resource Inventory Workbook"
echo "=========================================="
echo "Resource Group: $RESOURCE_GROUP"
echo "Workspace ID: $WORKSPACE_ID"
echo "Management Group: $MG_NAME"
echo ""

# Validate workspace ID format
if [[ ! "$WORKSPACE_ID" =~ ^/subscriptions/.*/resourceGroups/.*/providers/Microsoft.OperationalInsights/workspaces/.*$ ]]; then
    echo "ERROR: Invalid workspace ID format. Expected:"
    echo "/subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.OperationalInsights/workspaces/{workspace}"
    exit 1
fi

# Deploy the workbook
echo "Deploying workbook ARM template..."
az deployment group create \
    --resource-group "$RESOURCE_GROUP" \
    --template-file "$(dirname "$0")/workbooks/resource-inventory.json" \
    --parameters workspaceId="$WORKSPACE_ID" \
    --parameters workbookName="$WORKBOOK_NAME" \
    --parameters managementGroupSelector="$MG_NAME"

echo ""
echo "=========================================="
echo "Deployment Complete"
echo "=========================================="
echo "Workbook Name: $WORKBOOK_NAME"
echo "To access: Azure Portal -> Log Analytics Workspace -> Workbooks"
echo ""