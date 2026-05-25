# Azure Data Factory — Reading & Review Questions

Use these questions while you read the notes. Each one points at something worth understanding well enough to talk about on the job — not just recognize on a slide. The same set will be used as review questions later, so write your answers down as you go.

---

## What is Azure Data Factory?

1. ADF is described as an "orchestration service" rather than a "processing engine." What does that distinction mean in practice, and where does the actual data processing happen?

## Pipelines

2. Pipelines are described as a directed acyclic graph (DAG) of activities. How does ADF decide which activities to run in parallel versus sequentially, and what role does `dependsOn` play?

3. What's the difference between a parameter and a variable in a pipeline, and when would you reach for each?

## Activities

4. Activities fall into three categories — data movement, data transformation, and control flow. What does each category do, and which one actually runs the work itself versus dispatching it to external compute?

5. How is a Lookup activity typically combined with a ForEach to drive dynamic pipeline behavior? Walk through what each one contributes.

## Datasets

6. A dataset doesn't contain data — it points to data. What does a dataset actually describe, and what's its relationship to a linked service?

7. Why is parameterizing datasets considered the standard pattern, rather than creating one dataset per file or table?

## Linked Services

8. Linked services support several authentication methods. Why are Managed Identity and Key Vault references preferred over embedding credentials directly in the linked service definition?

## Integration Runtimes

9. What are the three types of Integration Runtime, and what's the main scenario each one is designed for?

## Triggers and Scheduling

10. What's the key difference between a Schedule trigger and a Tumbling Window trigger, and when would you prefer one over the other?

11. How does a Blob Event trigger enable file-arrival-driven pipelines, and what information does it pass into the pipeline?

## Data Flows

12. Data Flows are visual/code-free, but Spark runs under the hood. When would you reach for a Data Flow, and when would you write a Databricks notebook instead?

## Monitoring and Troubleshooting

13. If a pipeline "didn't run" when you expected it to, the notes suggest checking trigger runs separately from pipeline runs. Why might the issue be there rather than in the pipeline itself?

14. When a long pipeline fails partway through, how does "Rerun from failed activity" save time, and what does ADF actually do during that rerun?
