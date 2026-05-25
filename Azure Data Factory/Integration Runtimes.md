# Integration Runtimes

The **Integration Runtime (IR)** is the compute infrastructure that ADF uses to execute activities. ADF itself is a control plane — it doesn't run workloads directly. When a pipeline executes a Copy Activity, Data Flow, or external activity dispatch, the IR provides the actual compute.

Every linked service is associated with an IR. The IR determines *where* and *how* the activity runs.

---

## Three Types of Integration Runtime

| IR Type | Managed By | Network Location | Primary Use Cases |
|---------|-----------|------------------|-------------------|
| **Azure IR** | Microsoft (fully managed) | Azure public network (or managed VNet) | Cloud-to-cloud data movement, Data Flows, external activity dispatch |
| **Self-Hosted IR** | Customer (installed on your machine/VM) | On-premises or private network | On-prem data sources, private VNets, cross-cloud |
| **Azure-SSIS IR** | Microsoft (managed cluster) | Azure public network (or VNet) | Running SSIS packages natively in the cloud |

---

## Azure Integration Runtime

The **Azure IR** is the default. When we create a data factory, an auto-resolve Azure IR is provisioned automatically. It:

- Runs in the Azure region closest to the data source (auto-resolve) or in a specified region.
- Handles Copy Activities between cloud data stores.
- Executes Mapping Data Flows on managed Spark clusters.
- Dispatches external activities (Databricks, HDInsight, Azure Functions, etc.).

### Auto-Resolve vs. Fixed Region

- **Auto-Resolve** — ADF picks the IR region at runtime based on source/sink locations. Good for most scenarios. This is the default `AutoResolveIntegrationRuntime`.
- **Fixed Region** — We create a custom Azure IR pinned to a specific region. Necessary when data residency requirements mandate that processing stays in a particular geography.

```json
{
    "name": "EastUS_IR",
    "properties": {
        "type": "Managed",
        "typeProperties": {
            "computeProperties": {
                "location": "East US",
                "dataFlowProperties": {
                    "computeType": "General",
                    "coreCount": 8,
                    "timeToLive": 10
                }
            }
        }
    }
}
```

### Data Flow Compute Settings

When an Azure IR runs a Mapping Data Flow, it spins up a Spark cluster. We configure:

- **computeType** — `General`, `MemoryOptimized`, or `ComputeOptimized`. Determines the ratio of cores to memory per node.
- **coreCount** — Number of cores: 8, 16, 32, 48, 80, 144, 272. More cores = more parallelism.
- **timeToLive (TTL)** — Minutes to keep the Spark cluster warm after a Data Flow completes. Setting a TTL avoids cold-start spin-up time (5-7 minutes) for subsequent runs. Set to 0 if runs are infrequent.

### Managed Virtual Network

Azure IR can be configured with a **managed VNet**, which provides:

- Private endpoints to connect to Azure resources without traversing the public internet.
- Outbound traffic control and data exfiltration protection.
- No need for a self-hosted IR just for network isolation.

This is the recommended approach when security requirements demand private connectivity but we still want fully managed compute.

---

## Self-Hosted Integration Runtime

The **Self-Hosted IR** is software we install on a Windows machine (physical server, VM, or container). It bridges ADF's cloud control plane with resources that aren't publicly accessible.

### When We Need It

- Connecting to **on-premises databases** (SQL Server, Oracle, file shares).
- Accessing resources inside a **private VNet** without managed VNet/private endpoints.
- Connecting to data stores in **other clouds** (AWS, GCP) via a VM in that environment.
- **Compliance** requirements that mandate a customer-managed compute node.

### Setup

1. Register a self-hosted IR in ADF Studio.
2. Download and install the IR agent on a Windows machine (Windows 10+ or Windows Server 2016+).
3. Register the agent with the authentication key from step 1.
4. The agent establishes an outbound HTTPS connection to ADF — no inbound firewall rules needed.

### High Availability

For production, install the self-hosted IR on **multiple nodes** (up to 4). ADF distributes and fails over work across nodes automatically. All nodes register with the same IR key and share workload.

### Limitations

- Only supports **Copy Activity** and **external activity dispatch** (stored procedures, HDInsight, custom activities). Does **not** run Data Flows — those require Azure IR.
- Runs on Windows only.
- The machine needs enough resources (CPU, memory, network bandwidth) for the expected copy throughput.

---

## Azure-SSIS Integration Runtime

The **Azure-SSIS IR** provisions a cluster of Azure VMs dedicated to running **SQL Server Integration Services (SSIS)** packages. This exists for organizations migrating legacy SSIS workloads to the cloud.

- SSIS packages (.dtsx) are deployed to SSISDB (hosted on Azure SQL or SQL Managed Instance) or the file system.
- ADF triggers package execution via the **Execute SSIS Package** activity.
- The cluster can be started/stopped on demand to control costs.

Unless we're working with an existing SSIS estate, we typically use the Azure IR and native ADF activities instead.

---

## Choosing the Right IR

| Scenario | IR to Use |
|----------|-----------|
| Copy data between two Azure services (public endpoints) | Azure IR (auto-resolve) |
| Run a Mapping Data Flow | Azure IR (configure compute size) |
| Trigger a Databricks notebook | Azure IR |
| Copy from on-prem SQL Server to ADLS | Self-Hosted IR |
| Copy from an SFTP server in a corporate network | Self-Hosted IR |
| Access Azure SQL via private endpoint (no public access) | Azure IR with managed VNet, or Self-Hosted IR |
| Run legacy SSIS packages in the cloud | Azure-SSIS IR |

---

## Cost Implications

- **Azure IR (Copy/External)** — Billed per activity execution + Data Integration Units (DIUs) consumed. Pay only when running.
- **Azure IR (Data Flows)** — Billed per vCore-hour while the Spark cluster is active (including TTL warm time).
- **Self-Hosted IR** — No ADF charge for the IR itself, but we pay for the underlying VM/machine and any Copy Activity orchestration fees.
- **Azure-SSIS IR** — Billed per node-hour while the cluster is running, regardless of whether packages are executing. Start/stop the cluster around workload windows to save cost.

The TTL setting on Azure IR deserves attention: a 10-minute TTL means the Spark cluster stays warm (and billable) for 10 minutes after each Data Flow completes. For pipelines that run Data Flows in sequence, this avoids repeated 5-7 minute cold starts. For one-off runs, set TTL to 0.
