# Azure Resource Inventory Dashboard - Specification

## Overview

Azure Resource Inventory Dashboard provides an operational view of all Azure resources within a management group hierarchy, enabling governance, cost management, and operational oversight.

## Recommended Dashboard Surface

**Azure Monitor Workbook** (preferred over Azure Portal Dashboard)

**Rationale:**
- Supports KQL queries across management group subscriptions
- Interactive filtering with parameters for management group, subscription, and resource group
- Cross-resource-type queries using Azure Resource Graph
- Export capabilities (CSV, Excel, PDF)
- Version control through ARM template export

## Architecture

### Data Sources

| Source | Table | Purpose |
|--------|-------|---------|
| Azure Resource Graph | `ResourceContainers` | Management groups, subscriptions |
| Azure Resource Graph | `Resources` | All Azure resources |
| Azure Resource Graph | `ResourceInventory` | Detailed resource inventory |

### Required Permissions

- **Reader** role at management group level (for viewing resources)
- **Resource Graph Reader** role in Log Analytics workspace
- Workbook viewer permissions on the workspace

## Dashboard Sections & Panels

### 1. Header - Context Filters

| Component | Type | Description |
|-----------|------|-------------|
| Management Group Selector | Dropdown | Select management group scope |
| Subscription Selector | Multi-select | Filter by subscriptions within selected MG |
| Resource Group Selector | Multi-select | Filter by resource groups |
| Resource Type Filter | Multi-select | Filter by resource type categories |
| Time Range | Dropdown | Last 24h, 7d, 30d, All time |

### 2. Summary Metrics (At-a-Glance)

| Panel | Query Source | Visualization |
|-------|--------------|---------------|
| Total Resources | `Resources` count | KPI Tile |
| Resources by Type | `Resources` by type | Pie Chart |
| Resources by Status | `Resources` provisioning state | Bar Chart |
| Subscriptions Count | `ResourceContainers` (type=Subscription) | KPI Tile |
| Management Groups Count | `ResourceContainers` (type=ManagementGroup) | KPI Tile |

### 3. Resource Inventory Table

**Columns:**
- Resource Name
- Resource Group
- Subscription ID
- Subscription Name
- Resource Type
- Location
- Provisioning State
- Sku Name
- Tags (as key-value pairs)
- Created On
- Updated On

**Features:**
- Column sorting
- Column filtering
- Row drill-down to Azure portal

### 4. Resource Distribution by Region

| Visualization | Query |
|---------------|-------|
| World Map | Resources grouped by region/location |
| Region Bar Chart | Count by Azure region |

### 5. Resource Type Breakdown

**Panels:**
- Stacked bar chart: Resource types by category (Compute, Storage, Network, Database, Security, etc.)
- Top 10 resource types table with counts

### 6. Ownership & Tagging Analysis

| Panel | Description |
|-------|-------------|
| Untagged Resources | Count of resources missing tags |
| Tag Value Distribution | Most common tag keys/values |
| Resources by Owner Tag | Group by owner/contact tag |

### 7. Cost-Related Fields (Optional - if Cost Management enabled)

| Panel | Description |
|-------|-------------|
| Estimated Monthly Cost | Sum by resource type |
| Resources without EA Discount | Filter for reserved instances |

## KQL Queries

### Query 1: Get Root Management Groups
```kql
ResourceContainers
| where type == ".managementGroup"
| where properties.displayName == "Root" or isempty(parent)
| project managementGroupIds = tostring(properties.managementGroupIds),
          name = name,
          displayName = properties.displayName,
          depth = tostring(properties.depth)
```

### Query 2: Get Subscriptions in Management Group
```kql
ResourceContainers
| where type == "microsoft.resources/subscriptions"
| extend mgId = tostring(properties.managementGroupId)
| where mgId in (~managementGroupSelector) or mgId startswith ~managementGroupSelector
| project subscriptionId = tostring(subscriptionId),
          subscriptionName = name,
          mgId = properties.managementGroupId,
          state = tostring(properties.state),
          billingSubscriptionId = tostring(properties.billingSubscriptionId)
```

### Query 3: Get Resource Groups
```kql
Resources
| where type == "microsoft.resources/resourcegroups"
| extend subscriptionId = subscriptionId
| where subscriptionId in (~subscriptionSelector) or isempty(~subscriptionSelector)
| project resourceGroupName = name,
          subscriptionId = subscriptionId,
          location = location,
          provisioningState = tostring(properties.provisioningState),
          tags = tags
```

### Query 4: Get All Resources with Filters
```kql
let selectedMG = managementGroupSelector;
let selectedSubscriptions = subscriptionSelector;
let selectedResourceGroups = resourceGroupSelector;
Resources
| where type != "microsoft.resources/subscriptions" and type != "microsoft.resources/resourcegroups"
| extend subscriptionId = tostring(subscriptionId),
         resourceGroupName = tostring(properties.resourceGroup),
         location = tostring(location),
         provisioningState = tostring(properties.provisioningState),
         sku = tostring(properties.sku.name),
         createdOn = todatetime(properties.systemData.createdAt),
         updatedOn = todatetime(properties.systemData.lastModifiedAt)
| where (isempty(selectedSubscriptions) or subscriptionId in (selectedSubscriptions))
  and (isempty(selectedResourceGroups) or resourceGroupName in (selectedResourceGroups))
| project name,
          resourceId,
          subscriptionId,
          resourceGroupName,
          type,
          location,
          provisioningState,
          sku,
          tags,
          createdOn,
          updatedOn
| order by type asc, name asc
```

### Query 5: Resource Counts by Type
```kql
Resources
| where type != "microsoft.resources/subscriptions" and type != "microsoft.resources/resourcegroups"
| extend typeCategory = case(
    type startswith "microsoft.compute/", "Compute",
    type startswith "microsoft.storage/", "Storage",
    type startswith "microsoft.network/", "Network",
    type startswith "microsoft.sql/", "Database",
    type startswith "microsoft.documentdb/", "Database",
    type startswith "microsoft.cosmosdb/", "Database",
    type startswith "microsoft.keyvault/", "Security",
    type startswith "microsoft.authorization/", "Security",
    type startswith "microsoft.insights/", "Monitoring",
    type startswith "microsoft.managedidentity/", "Identity",
    "Other"
)
| summarize resourceCount = count() by typeCategory,resourceType=type
| order by resourceCount desc
```

## Workbook Structure

### JSON Structure (ARM Template Format)

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#",
  "contentVersion": "1.0.0.0",
  "resources": [
    {
      "type": "Microsoft.Insights/workbooks",
      "apiVersion": "2022-10-01",
      "name": "[parameters('workbookName')]",
      "location": "[parameters('location')]",
      "tags": "[parameters('tags')]",
      "properties": {
        "displayName": "Azure Resource Inventory",
        "serializedData": "[parameters('serializedData')]"
      }
    }
  ],
  "parameters": {
    "workbookName": {
      "type": "string",
      "defaultValue": "Resource-Inventory-[workspaceName]",
      "metadata": {
        "description": "Name of the workbook"
      }
    },
    "location": {
      "type": "string",
      "defaultValue": "[resourceGroup().location]",
      "metadata": {
        "description": "Location for the workbook"
      }
    },
    "tags": {
      "type": "object",
      "defaultValue": {},
      "metadata": {
        "description": "Tags to apply to the workbook"
      }
    },
    "serializedData": {
      "type": "object",
      "metadata": {
        "description": "Workbook definition JSON"
      }
    }
  }
}
```

## Implementation Files

See the following directory structure:

```
resource_inventory/
├── SPEC.md                    # This specification file
├── README.md                  # Setup and usage guide
├── queries/
│   ├── management-groups.kql
│   ├── subscriptions.kql
│   ├── resource-groups.kql
│   ├── inventory.kql
│   ├── type-breakdown.kql
│   └── tagging-analysis.kql
├── workbooks/
│   └── resource-inventory.json
├── parameters/
│   └── parameters.json
└── README.md
```

## Deployment Requirements

### Prerequisites

1. **Log Analytics Workspace** with Resource Graph enabled
2. **Azure CLI** (latest version) or **Azure PowerShell**
3. **Contributor** role on the resource group for deployment
4. Azure Resource Graph enabled (default in most tenants)

### Deployment Commands

```bash
# Using Azure CLI
az deployment group create \
  --resource-group <target-rg> \
  --template-file workbooks/resource-inventory.json \
  --parameters '@parameters/parameters.json'

# Using Azure PowerShell
New-AzResourceGroupDeployment \
  -ResourceGroupName <target-rg> \
  -TemplateFile workbooks/resource-inventory.json \
  -TemplateParameterFile parameters/parameters.json
```

## Security Considerations

- No secrets or credentials in template files
- Parameters use reference-based authentication (no inline secrets)
- Workbook access controlled via workspace RBAC
- Sensitive tags should be excluded from display

## Known Limitations

1. **Resource Graph Query Limits:** Maximum 5000 resources returned per query in interactive mode
2. **Tag Rendering:** Tags rendered as string key-value pairs, complex nested tags may require special handling
3. **Management Group Depth:** Deep management group hierarchies may require pagination
4. **Time Zone:** All timestamps displayed in UTC; consider adding time zone conversion if needed

## Assumptions

| Item | Assumption | Confirmation Needed |
|------|------------|---------------------|
| Target Workspace | Existing Log Analytics workspace exists | ✅ Yes / ❌ No |
| Management Group | User will specify root management group | User input |
| Refresh Rate | Default 5-minute refresh for workbooks | ⚠️ Optional |
| Cost Data | Cost Management API not enabled (omitted for now) | ⚠️ Optional |

## Next Steps

1. [ ] Confirm target Log Analytics workspace
2. [ ] Identify root management group scope
3. [ ] Deploy workbook to test environment
4. [ ] Validate queries against actual schema
5. [ ] Adjust filters and parameters based on environment size

---

*Version: 1.0.0 | Last Updated: 2026-12-13 | Author: Claude*