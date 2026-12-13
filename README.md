# Azure Resource Inventory Dashboard

An Azure Monitor Workbook that provides a comprehensive inventory of all Azure resources within a management group hierarchy.

## Overview

This dashboard provides visibility into Azure resources organized by:
- Management group hierarchy
- Subscription scope
- Resource group filtering
- Resource type categorization
- Tagging and ownership

## Prerequisites

1. **Azure Permissions**
   - Reader role at management group level (minimum)
   - Resource Graph Reader role on Log Analytics workspace

2. **Infrastructure**
   - Existing Log Analytics workspace with Azure Resource Graph integration
   - Azure CLI 2.0+ or Azure PowerShell

## Quick Start

### Deploy the Workbook

```bash
# Set variables
WORKSPACE_ID="<log-analytics-workspace-id>"
RESOURCE_GROUP="<resource-group-name>"

# Deploy via ARM template
az deployment group create \
  --resource-group $RESOURCE_GROUP \
  --template-file resource_inventory/workbooks/resource-inventory.json \
  --parameters workspaceId=$WORKSPACE_ID
```

### Access the Dashboard

1. Navigate to your Log Analytics workspace in Azure Portal
2. Select **Workbooks** from the left menu
3. Find "Azure Resource Inventory" in the list

## Dashboard Components

| Section | Purpose |
|---------|---------|
| Context Filters | Select management group, subscription, resource group scope |
| Summary Metrics | KPIs showing total resources, types, status |
| Resource Inventory | Detailed table of all resources with key properties |
| Region Distribution | Geographic distribution of resources |
| Type Breakdown | Resource types categorized by service family |
| Tagging Analysis | Ownership and tagging compliance |

## Parameter Configuration

Default parameters in `parameters/parameters.json`:

| Parameter | Default | Description |
|-----------|---------|-------------|
| `workspaceId` | (required) | Log Analytics workspace resource ID |
| `managementGroupSelector` | (empty) | Default management group to scope queries |
| `timeRange` | P30D | Default time range parameter |

## Modifying the Dashboard

To customize:
1. Edit the KQL queries in `queries/` directory
2. Update the workbook JSON in `workbooks/resource-inventory.json`
3. Redeploy via ARM template

## Troubleshooting

| Issue | Resolution |
|-------|------------|
| "No data returned" | Check management group selector scope |
| "Query timeout" | Reduce scope to specific subscriptions |
| "Missing resource types" | Verify Resource Graph is enabled |

## Related Files

```
resource_inventory/
├── README.md              # This file
├── SPEC.md                # Detailed specification
├── queries/
│   ├── management-groups.kql
│   ├── subscriptions.kql
│   ├── resource-groups.kql
│   ├── inventory.kql
│   ├── type-breakdown.kql
│   └── tagging-analysis.kql
├── workbooks/
│   └── resource-inventory.json
└── parameters/
    └── parameters.json
```

## Next Steps

1. Verify workspace has Resource Graph enabled
2. Test queries in Log Analytics Query Explorer
3. Deploy workbook to staging environment
4. Validate results match expected resource scope

---

*Version: 1.0.0 | Last Updated: 2026-12-13*