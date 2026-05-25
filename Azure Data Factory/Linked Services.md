# Linked Services

A **linked service** defines the connection information ADF needs to reach an external resource. It's analogous to a connection string, but richer — it includes authentication method, runtime configuration, and parameterization.

Every dataset references a linked service. Some activities (Databricks, Azure Functions, Web Activity) reference linked services directly without going through a dataset.

---

## Linked Service Structure

```json
{
    "name": "AzureBlobStorageLS",
    "properties": {
        "type": "AzureBlobStorage",
        "typeProperties": {
            "connectionString": "DefaultEndpointsProtocol=https;AccountName=mystorageacct;AccountKey=***;EndpointSuffix=core.windows.net"
        },
        "connectVia": {
            "referenceName": "AutoResolveIntegrationRuntime",
            "type": "IntegrationRuntimeReference"
        }
    }
}
```

Key components:

- **type** — Identifies the connector (e.g., `AzureBlobStorage`, `AzureSqlDatabase`, `AzureDatabricks`, `HttpServer`).
- **typeProperties** — Connector-specific settings: connection strings, URLs, cluster IDs, etc.
- **connectVia** — Which Integration Runtime to use for this connection.

---

## Common Linked Service Types

| Type | Connects To | Key Properties |
|------|------------|----------------|
| `AzureBlobStorage` | Azure Blob Storage | `connectionString` or `sasUri` |
| `AzureBlobFS` | Azure Data Lake Storage Gen2 | `url`, authentication config |
| `AzureSqlDatabase` | Azure SQL Database | `connectionString` |
| `AzureSqlDW` | Azure Synapse Analytics | `connectionString` |
| `SqlServer` | On-prem or VM SQL Server | `connectionString`, requires self-hosted IR |
| `AzureDatabricks` | Databricks workspace | `domain`, `accessToken` or MSI |
| `AzureKeyVault` | Azure Key Vault | `baseUrl` — used to retrieve secrets for other linked services |
| `HttpServer` | Any HTTP/REST endpoint | `url`, `authenticationType` |
| `Sftp` | SFTP server | `host`, `port`, `userName`, authentication |
| `CosmosDb` | Azure Cosmos DB | `connectionString`, `database` |
| `AzureFunction` | Azure Functions app | `functionAppUrl`, `functionKey` |

---

## Authentication Methods

Linked services support multiple authentication strategies depending on the connector:

### Connection String / Account Key

The simplest approach — credentials embedded directly (or more commonly, referenced from Key Vault).

```json
"typeProperties": {
    "connectionString": "DefaultEndpointsProtocol=https;AccountName=myacct;AccountKey=***"
}
```

### Azure Key Vault Reference

Rather than storing secrets in the linked service definition, we reference a secret stored in **Azure Key Vault**. This is the recommended approach for production.

First, create a linked service to Key Vault itself:

```json
{
    "name": "KeyVaultLS",
    "properties": {
        "type": "AzureKeyVault",
        "typeProperties": {
            "baseUrl": "https://my-keyvault.vault.azure.net/"
        }
    }
}
```

Then reference a secret from another linked service:

```json
{
    "name": "AzureSQLLinkedService",
    "properties": {
        "type": "AzureSqlDatabase",
        "typeProperties": {
            "connectionString": {
                "type": "AzureKeyVaultSecret",
                "store": {
                    "referenceName": "KeyVaultLS",
                    "type": "LinkedServiceReference"
                },
                "secretName": "sql-connection-string"
            }
        }
    }
}
```

### Managed Identity

ADF's **system-assigned managed identity** is created automatically when the data factory is provisioned. We can grant this identity access to Azure resources (e.g., Storage Blob Data Reader on a storage account), and the linked service authenticates without any stored credentials.

```json
{
    "name": "ADLSManagedIdentityLS",
    "properties": {
        "type": "AzureBlobFS",
        "typeProperties": {
            "url": "https://myadlsaccount.dfs.core.windows.net/"
        }
    }
}
```

No credentials in the definition — ADF presents its managed identity token. The target resource's RBAC controls access. This is the most secure option for Azure-to-Azure connections.

### Service Principal

Register an app in Azure AD, grant it access to the target resource, and configure the linked service with the app's client ID and secret (or certificate). Useful when managed identity isn't feasible or when we need a dedicated identity separate from ADF's own.

```json
"typeProperties": {
    "url": "https://myadlsaccount.dfs.core.windows.net/",
    "servicePrincipalId": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
    "servicePrincipalKey": {
        "type": "AzureKeyVaultSecret",
        "store": { "referenceName": "KeyVaultLS", "type": "LinkedServiceReference" },
        "secretName": "sp-key"
    },
    "tenant": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
}
```

---

## Parameterized Linked Services

Like datasets, linked services support parameters. This lets us use a single linked service definition to connect to multiple servers, databases, or accounts — driven by pipeline parameters.

```json
{
    "name": "DynamicSQLLinkedService",
    "properties": {
        "type": "AzureSqlDatabase",
        "typeProperties": {
            "connectionString": {
                "value": "Server=@{linkedService().serverName}.database.windows.net;Database=@{linkedService().dbName};...",
                "type": "Expression"
            }
        },
        "parameters": {
            "serverName": { "type": "String" },
            "dbName": { "type": "String" }
        }
    }
}
```

Parameter values flow down from the pipeline through the dataset to the linked service at runtime.

---

## Testing and Connectivity

The ADF Studio UI provides a **Test Connection** button for linked services. This verifies that:

1. The Integration Runtime can reach the target.
2. The credentials are valid.
3. The specified resource (database, container, etc.) exists.

Always test connections after creating or modifying a linked service. Failures here surface clearer error messages than failures mid-pipeline-run.

---

## Best Practices

- **Use Key Vault or Managed Identity** for all credentials. Never store raw secrets in linked service definitions — they end up in the JSON/ARM template and potentially in source control.
- **Minimize linked services.** One per distinct data store is usually sufficient. Use parameterization if the same store type appears in multiple environments or databases.
- **Name them clearly.** `ADLS_Production` or `AzureSQL_SalesDB` beats `LinkedService1`. The name appears throughout datasets and activities.
- **Specify the Integration Runtime explicitly** when connecting to on-premises or private-network resources. The default auto-resolve IR only works for public Azure endpoints.
