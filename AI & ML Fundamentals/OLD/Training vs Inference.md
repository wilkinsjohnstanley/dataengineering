# Training vs. Inference

These are the two fundamental phases of a model's lifecycle. **Training** is where the model learns. **Inference** is where it's used. They have very different compute profiles, infrastructure requirements, and implications for data engineering.

## Training

Training is the process of teaching a model by exposing it to data and adjusting its parameters to minimize error.

### How Training Works

1. **Forward pass** — Input data flows through the model, producing a prediction.
2. **Loss calculation** — The prediction is compared to the expected output using a **loss function** (e.g., cross-entropy for classification, mean squared error for regression). The loss quantifies how wrong the model is.
3. **Backward pass (backpropagation)** — The gradient of the loss with respect to each parameter is computed. This tells the model how to adjust each parameter to reduce the error.
4. **Parameter update** — An **optimizer** (like Adam or SGD) uses the gradients to update the model's parameters by a small amount, controlled by the **learning rate**.
5. **Repeat** — This cycle runs over the training data many times. One complete pass through the training data is called an **epoch**.

### Training Characteristics

- **Compute-intensive** — Training large models requires massive GPU/TPU clusters running for days, weeks, or months. Training GPT-4-class models costs tens of millions of dollars in compute.
- **Batch processing** — Training data is processed in batches. The entire dataset is typically used multiple times (multiple epochs).
- **Offline** — Training usually happens offline, not in real-time. A training run is a scheduled job with a defined start and end.
- **Data-hungry** — LLM training requires enormous datasets — trillions of tokens for frontier models.
- **Fault tolerance matters** — A multi-week training run that crashes without checkpointing wastes enormous resources. Checkpointing (saving intermediate model states) is critical.

### Types of Training

- **Pre-training** — Training a model from scratch on a large general corpus. This is the most expensive phase and is typically done once by the model provider.
- **Fine-tuning** — Taking a pre-trained model and continuing training on a smaller, task-specific dataset. Much cheaper than pre-training. Used to adapt a general model to a specific domain or task.
- **RLHF (Reinforcement Learning from Human Feedback)** — A training phase where human preferences are used to align the model's outputs with desired behavior. This is how models like Claude and ChatGPT are tuned to be helpful and safe.

## Inference

Inference is using a trained model to make predictions on new data. When someone sends a prompt to an LLM and gets a response, that's inference.

### How Inference Works

1. Input data is preprocessed and tokenized
2. The input passes through the model (forward pass only — no backpropagation)
3. The model outputs a prediction (next token probabilities, a classification, etc.)
4. For generative models, this repeats token by token until the response is complete

### Inference Characteristics

- **Latency-sensitive** — Users expect fast responses. Inference optimization is largely about reducing latency.
- **Real-time** — Inference happens on-demand, often serving thousands of concurrent requests.
- **Lighter compute per request** — A single inference call is far cheaper than training, but at scale the cumulative cost is significant.
- **Scales with usage** — Training cost is fixed per run. Inference cost scales with the number of requests served.

### Inference Optimization Techniques

Because inference is where most of the operational cost accumulates, significant engineering goes into making it faster and cheaper:

- **Quantization** — Reducing the precision of model weights (e.g., from 32-bit to 8-bit or 4-bit floating point). Trades a small amount of quality for significant speedup and memory reduction.
- **Batching** — Grouping multiple inference requests and processing them together to better utilize GPU resources.
- **KV caching** — Caching the key-value pairs from the attention mechanism so they don't need to be recomputed for previously seen tokens. Essential for efficient autoregressive generation.
- **Model distillation** — Training a smaller model to mimic a larger one. The smaller model is faster and cheaper to serve.
- **Speculative decoding** — Using a small, fast model to draft tokens and a large model to verify them, reducing the number of expensive forward passes.

## Side-by-Side Comparison

| Aspect | Training | Inference |
|---|---|---|
| **Goal** | Learn from data | Make predictions |
| **Compute** | Massive (GPU clusters, days-weeks) | Per-request (single GPU, milliseconds-seconds) |
| **Data flow** | Batch — entire dataset, multiple passes | Real-time — one input at a time |
| **Gradient computation** | Yes (backpropagation) | No (forward pass only) |
| **Cost model** | Fixed per run | Scales with usage |
| **Latency requirements** | Low (it takes as long as it takes) | High (users waiting for responses) |
| **Failure impact** | Waste compute, restart from checkpoint | Dropped request, retry |

## Why This Matters for Data Engineers

Training and inference create different data engineering demands:

**For training:**
- Building data pipelines that deliver large, clean, versioned datasets
- Managing data storage for training corpora (often terabytes to petabytes)
- Ensuring reproducibility — the same data and code should produce the same model
- Scheduling and orchestrating training jobs

**For inference:**
- Building real-time feature pipelines that serve fresh data to models at low latency
- Logging inference inputs and outputs for monitoring and debugging
- Monitoring data drift — when incoming data deviates from training data distribution
- Managing the infrastructure that feeds context to LLMs (e.g., RAG pipelines that retrieve relevant documents)

Understanding this distinction helps data engineers design pipelines that match the actual demands of each phase rather than treating "the model" as a monolithic system.
