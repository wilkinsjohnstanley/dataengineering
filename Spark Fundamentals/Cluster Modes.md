# Cluster Modes — Client vs. Cluster Deploy Mode

When running Spark on a cluster, there's an important distinction between **client mode** and **cluster mode**. This determines where the **driver process** runs — and that has real implications for how your job behaves.

## The Driver's Role

The **driver** is the process that:

1. Runs your `main()` function
2. Creates the SparkSession
3. Builds the DAG of transformations
4. Sends tasks to executors
5. Collects results from executors
6. Coordinates the entire application lifecycle

The driver needs to communicate with every executor throughout the job. Where the driver runs determines the latency of that communication and what happens if your local machine disconnects.

## Client Mode

In **client mode**, the driver runs on the machine that submitted the job — typically your laptop or a gateway node.

```bash
spark-submit --deploy-mode client --master yarn my_script.py
```

```
Your Machine                    Cluster
┌──────────┐                ┌──────────────┐
│  Driver   │ ◄────────────►│  Executor 1  │
│ (your     │ ◄────────────►│  Executor 2  │
│  laptop)  │ ◄────────────►│  Executor 3  │
└──────────┘                └──────────────┘
```

**Advantages:**
- You see stdout/stderr directly in your terminal
- Easy to debug — attach a debugger locally
- Interactive tools (PySpark shell, notebooks) use client mode by default

**Disadvantages:**
- Your machine must stay connected for the entire job. Close your laptop = job dies.
- Network latency between your machine and the cluster affects performance
- Driver memory and CPU come from your local machine, not the cluster

**When to use:** Interactive development, debugging, short-running jobs, notebooks.

## Cluster Mode

In **cluster mode**, the driver runs on a node inside the cluster, managed by the cluster manager.

```bash
spark-submit --deploy-mode cluster --master yarn my_script.py
```

```
Your Machine                    Cluster
┌──────────┐   submit       ┌──────────────┐
│  Client   │ ─────────────►│   Driver     │
│ (submits  │                │  (cluster    │
│  then     │                │   node)      │
│  exits)   │                │   ▲  ▲  ▲   │
└──────────┘                │   │  │  │   │
                            │   ▼  ▼  ▼   │
                            │  Executors   │
                            └──────────────┘
```

**Advantages:**
- Job runs independently of your machine — submit and disconnect
- Driver-to-executor communication is cluster-local (low latency)
- Driver memory and CPU are allocated from the cluster
- Suitable for production pipelines, scheduled jobs, long-running processes

**Disadvantages:**
- Logs aren't visible in your terminal — you have to retrieve them from the cluster manager (e.g., `yarn logs -applicationId <id>`)
- Harder to debug interactively
- Can't use with interactive shells (PySpark, notebooks)

**When to use:** Production jobs, scheduled pipelines, long-running processes, anything that shouldn't depend on your laptop staying open.

## How the Driver and Executors Communicate

Regardless of deploy mode, the communication pattern is the same:

1. **Driver → Cluster Manager:** "I need N executors with X cores and Y memory each."
2. **Cluster Manager → Workers:** "Launch executor containers on these nodes."
3. **Driver → Executors:** "Here are your tasks" (serialized closures — the code to run on each partition).
4. **Executors → Driver:** "Here are my results" (for actions like `collect()`) or "Task complete" (for writes).
5. **Executors ↔ Executors:** During shuffles, executors exchange data directly with each other.

The driver is the coordinator. It doesn't process data itself — it plans the work and dispatches it. If the driver dies, the entire application fails. If a single executor dies, its tasks are rescheduled on a surviving executor.

## Choosing a Deploy Mode

| Factor | Client Mode | Cluster Mode |
|---|---|---|
| **Driver location** | Your machine | Cluster node |
| **Interactive use** | Yes | No |
| **Job survives disconnect** | No | Yes |
| **Log visibility** | Direct (terminal) | Indirect (cluster logs) |
| **Network overhead** | Higher (remote driver) | Lower (co-located) |
| **Production use** | Not recommended | Standard |

The rule of thumb: **client mode for development, cluster mode for production.**
