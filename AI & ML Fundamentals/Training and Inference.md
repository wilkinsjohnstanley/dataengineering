# Training and Inference

Every ML system has two distinct phases: **training** (teaching the model) and **inference** (using the model). They're so different in shape — different compute, different infrastructure, different cost profiles, different data flows — that mixing them up is one of the most common sources of confusion when planning ML infrastructure.

---

## Training vs Inference

**Training** is the process of fitting a model to data. We feed labeled (or self-supervised) examples through the network, compare its predictions to the desired outputs, and use **gradient descent** to adjust the parameters in the direction that reduces error. Repeat for billions of examples and many passes (**epochs**) until the model converges.

**Inference** is what happens after that: the parameters are frozen, and we run new inputs through the network to get predictions. No learning happens. It's just math — matrix multiplications and activations applied to the input.

```
Training:    data + labels  →  parameters
                 (slow, expensive, one-time-ish)

Inference:   input + parameters  →  prediction
                 (fast, cheap-per-call, runs forever)
```

That asymmetry shows up everywhere.

### Compute profile

Training is **throughput-bound**. We have a huge dataset, we want to push it through the model as fast as possible. Batch sizes are large (thousands of examples per step), and the work runs for hours, days, or months on clusters of GPUs or TPUs. For a frontier LLM, training might consume thousands of GPUs running continuously for months.

Inference is **latency-bound**. A user is waiting. We want a single prediction back as quickly as possible, ideally in milliseconds. Batch sizes are small (often one, or a handful of concurrent requests batched together for efficiency). Hardware is sized for response time, not raw throughput.

A useful way to think about it: training is a long-running batch job, inference is an online service.

### Infrastructure needs

| | Training | Inference |
|---|---|---|
| **Compute** | Massive parallel — clusters of GPUs/TPUs | Single device per request (or a small group) |
| **Memory** | Holds model + gradients + optimizer state — often 4–8× the parameter size | Holds just the model weights — and these can often be quantized to save memory |
| **Storage** | High-throughput access to training datasets (TBs to PBs) | Fast load of model weights once, then minimal disk I/O |
| **Network** | Critical — GPUs must exchange gradients constantly during distributed training | Less critical — each request is independent |
| **Scaling pattern** | Scale up a fixed cluster for the duration of the job | Scale out replicas behind a load balancer based on traffic |
| **Failure handling** | Checkpoint frequently; resume from last checkpoint | Stateless — kill and restart a replica with no consequence |

The two workloads are different enough that production ML stacks usually run them on different infrastructure entirely — training on dedicated GPU clusters, inference on autoscaling serving fleets (often using specialized inference servers like NVIDIA Triton or vLLM).

### Cost profile

For traditional ML, training is a one-time-ish cost (we retrain periodically) and inference is ongoing. The cost crossover depends on traffic: a high-volume model can spend more on inference in a month than its training cost.

For LLMs the picture is more extreme. Training a frontier model can cost tens of millions of dollars and take months. But that model then serves billions of inference requests, and **inference is where most of the operational cost sits** for an LLM-powered product. Optimizing inference (caching, batching, quantization, smaller distilled models) is often where the engineering effort goes.

### Data flow

Training data is **bulk, historical, and labeled**. We typically prepare it offline — extract from source systems, clean, label, deduplicate, split into train/validation/test sets, and store in a format optimized for sequential reads (Parquet, TFRecord, WebDataset). The training job reads this dataset many times.

Inference data is **streaming, fresh, and one-record-at-a-time** (or small batches). It arrives from production traffic — an API call, a user action, a Kafka message — and needs to be transformed into the same feature shape the model was trained on, *right now*.

That last point is critical and easy to get wrong. The same feature transformations must apply at training time and at inference time, or the model will see different distributions and silently misbehave. This is called **training/serving skew**, and avoiding it is a major reason **feature stores** exist:

```
Training:    raw data → feature pipeline → features → model.fit()
                              ↓
                       (must be the same logic)
                              ↓
Inference:   request → feature pipeline → features → model.predict()
```

A feature store centralizes the feature pipeline and serves the same features to both paths — offline (for training) and online (for inference) — so the model sees consistent inputs.

### Retraining

Inference doesn't change the model, but models still need to be **retrained periodically**. The world drifts: customer behavior changes, fraud patterns evolve, vocabulary shifts. A model trained on last year's data slowly gets worse on this year's data — **model drift**.

Production ML systems handle this with a retraining loop:

1. Continuously log production predictions and (eventually) the actual outcomes.
2. On a schedule or trigger, assemble a fresh training dataset.
3. Train a new candidate model on the updated data.
4. Evaluate it against the current production model on a held-out set.
5. If it's better, deploy it; if not, keep the old one.

Each step is a pipeline. Orchestrating them — usually with tools like Airflow, MLflow, Kubeflow, or SageMaker Pipelines — is squarely data engineering work.

### Where this affects us

For data engineers, the training/inference split shapes most of the decisions we make around ML systems:

- **Storage layer** — training wants large sequential reads of historical data (data lake, Parquet on S3). Inference wants fast random access to fresh features (a low-latency key-value store or feature store).
- **Pipeline design** — feature transformations must run identically in offline (batch) and online (streaming or request-time) modes.
- **Capacity planning** — training compute is spiky and schedulable; inference compute follows traffic and needs to scale elastically.
- **Monitoring** — at training time we monitor loss curves and validation metrics; at inference time we monitor latency, throughput, error rates, and prediction distributions.

These are two different infrastructure problems sharing one model. Designing them as one system causes problems; designing them as two systems with a shared contract (the model and the feature definitions) works.

---

## Key Takeaways

- Training learns the model's parameters from data; inference applies the frozen parameters to new inputs.
- Training is throughput-bound, batched, and expensive but periodic. Inference is latency-bound, online, and ongoing.
- They typically run on different infrastructure: GPU clusters for training, autoscaling serving fleets for inference.
- Feature pipelines must produce identical results in both phases — preventing **training/serving skew** is what feature stores exist for.
- Models drift as the world changes, so production systems include automated retraining loops — themselves a pipeline problem.
- For LLMs, training is the headline cost but inference is usually the bigger operational expense over time.
