# AI & ML Basics

Before we get into language models, transformers, and the rest of the modern stack, it's worth grounding ourselves in what **AI** and **machine learning** actually are — and why a data engineer should care. The systems we build pipelines for don't just store and move data anymore; increasingly, they learn from it.

---

## What is Artificial Intelligence

**Artificial Intelligence (AI)** is the broad field of building systems that perform tasks we'd normally associate with human intelligence — recognizing images, understanding language, planning, decision-making, playing games. It's an umbrella term, not a single technique.

Historically, AI has gone through a few major paradigms:

- **Symbolic AI (1950s–80s)** — encode human knowledge as explicit rules and logic. Expert systems were the high point: hand-written if/then rules captured by domain experts. Powerful when the rules were clean and finite; brittle in the messy real world.
- **Statistical / classical ML (1990s–2010s)** — instead of writing rules, learn patterns from data using algorithms like decision trees, support vector machines, and logistic regression. Required heavy **feature engineering** — humans deciding which signals to extract from the raw data.
- **Deep learning (2012–present)** — neural networks with many layers, trained on large datasets with GPUs. The model learns its own features from raw inputs. This is the era of image recognition, speech-to-text, and large language models.

Today when people say "AI," they almost always mean machine learning, and often specifically deep learning. The older symbolic approaches still exist (rules engines, planners), but the dominant paradigm is learned, not programmed.

### Where AI fits in the stack

It's easy to conflate three terms that overlap but aren't the same:

- **AI** — the broad field.
- **Machine Learning (ML)** — a subset of AI focused on systems that learn from data.
- **Deep Learning** — a subset of ML using deep neural networks.

All deep learning is ML; all ML is AI; not all AI is ML.

---

## What is Machine Learning

In traditional programming, we write explicit rules: *given input X, do Y*. In machine learning, we flip it around — we show the system many examples of inputs paired with desired outputs, and it figures out the rules on its own.

```
Traditional programming:
  rules + data  →  answers

Machine learning:
  data + answers  →  rules (the model)
```

Once the model is trained, we use it on new data to predict the answer. The "rules" it learned are encoded as numerical **parameters** (more on that in the next file).

### The three main categories

ML algorithms are usually grouped by what kind of feedback they learn from:

- **Supervised learning** — train on labeled examples (input → known correct output). The model learns to map inputs to outputs. Examples: spam detection (email → spam/not spam), price prediction (house features → price), image classification (image → label). The vast majority of practical ML today is supervised.
- **Unsupervised learning** — train on unlabeled data; the model finds structure on its own. Examples: clustering customers into segments, detecting anomalies, reducing dimensionality. Useful when labels are expensive or impossible to get.
- **Reinforcement learning** — an agent interacts with an environment and learns by trial and error, getting rewards or penalties. Examples: game-playing AIs (AlphaGo), robotics, recommendation systems that optimize long-term engagement. Powerful but data-hungry and tricky to set up.

A fourth flavor — **self-supervised learning** — has become important with LLMs: the model generates its own labels from raw data (e.g., predict the next word given the previous ones). It's technically unsupervised but behaves like supervised learning at scale, which is why it works so well for training language models.

### A small example

A supervised classifier in scikit-learn — the canonical "hello world" of ML:

```python
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split

# X: features (e.g., customer attributes); y: labels (churned or not)
X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2)

model = RandomForestClassifier()
model.fit(X_train, y_train)              # training
predictions = model.predict(X_test)      # inference
```

Two lines do the real work: `fit` learns from the labeled data, `predict` applies the learned model to new inputs. Everything else in ML — at any scale — is a variation on this pattern.

---

## AI for Data Engineering

Why does this matter for data engineers? Because every ML system runs on a data pipeline, and those pipelines are our job.

A model is only as good as the data fed into it, and at every stage there's a data engineering problem hiding:

- **Training data pipelines** — ML models train on huge datasets that have to be collected, cleaned, deduplicated, labeled, versioned, and stored efficiently. A model trained on bad data will fail in production no matter how clever its architecture.
- **Feature pipelines and feature stores** — production models need the same features at training time and at inference time. Building reliable feature pipelines (and centralizing them in a **feature store**) is a core data engineering responsibility.
- **Serving infrastructure** — inference workloads have very different shapes from training: low latency, high concurrency, often GPU-backed. Getting predictions to applications in milliseconds is an infrastructure problem.
- **Monitoring and observability** — models silently degrade as the world changes underneath them (**data drift**, **concept drift**). Detecting that requires logging predictions, comparing distributions over time, and alerting — classic data pipeline work.
- **Retraining loops** — production ML systems usually retrain on a schedule or trigger. That means orchestrating training jobs, managing dataset snapshots, and tracking model versions, often through tools like Airflow, MLflow, or Kubeflow.
- **Working with LLMs** — even when we're not training models, modern AI applications lean on **retrieval-augmented generation (RAG)**, vector databases, embedding pipelines, and prompt management. All of that is data infrastructure.

The shorthand: **MLOps** (the operational discipline around ML systems) is mostly data engineering with a model in the loop. We don't need to become ML researchers, but we do need to understand the vocabulary and lifecycle well enough to build the systems that ML practitioners depend on.

---

## Key Takeaways

- AI is the broad field; ML is the data-driven subset; deep learning is the neural-network-based subset of ML.
- ML flips traditional programming: instead of writing rules, we provide data and let the system learn the rules.
- The main flavors are supervised (labeled data), unsupervised (no labels), and reinforcement (learn from rewards) — with self-supervised as a key variant behind LLMs.
- For data engineers, ML systems are mostly a pipeline problem: training data, features, serving, monitoring, retraining.
- We don't need to build models, but we do need to understand them well enough to build the infrastructure they run on.
