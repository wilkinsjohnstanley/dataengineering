# LLMs and Transformers

Large language models are the headline AI technology of the last few years, and the transformer architecture is what makes them work. We don't need to derive the math to use them effectively, but a working mental model of *how* they process text — tokens, attention, parameters, embeddings — pays off everywhere downstream: prompt design, retrieval systems, cost estimation, debugging.

---

## What is an LLM

A **Large Language Model (LLM)** is a neural network trained to predict the next token in a sequence of text, on a corpus large enough (hundreds of billions to trillions of tokens) and with enough parameters (billions to trillions) that the resulting model can hold a conversation, write code, summarize documents, and reason about problems it has never seen.

That's the whole training objective: **given some text, predict what comes next.** Run that prediction repeatedly, feeding each output back as input, and the model generates text. Everything else — instruction-following, chat, tool use — is built on top of that simple foundation through additional training stages (instruction tuning, RLHF, etc.).

### How LLMs differ from older NLP

Before LLMs, **natural language processing (NLP)** was a patchwork of task-specific models:

- A sentiment classifier, separately trained.
- A named-entity recognizer, separately trained.
- A translation model, separately trained.
- A question-answering model, separately trained.

Each one needed its own labeled dataset, its own architecture choices, its own deployment. LLMs collapse this into one model that can do all of those tasks (and many more) through **prompting** — describe the task in natural language and the model handles it. The trade-off is size and cost: a small task-specific model can be cheaper and faster than an LLM, but the LLM's generality is often worth it.

### Why LLMs became dominant

Three things came together around 2017–2020:

1. **The transformer architecture** (2017) — a neural network design that handles sequences far more efficiently than its predecessors and scales beautifully on modern hardware.
2. **Scale** — researchers found that as we make these models bigger and train them on more data, capabilities keep improving in surprising ways. The **scaling laws** turned bigger-is-better into a predictable engineering discipline.
3. **Self-supervised pre-training** — using "predict the next token" as the objective means we can train on essentially any text. No labels required. The entire public internet becomes training data.

The result is that one model architecture, applied at scale, beats decades of specialized NLP work on most tasks.

---

## How Transformers Work: Attention, Tokens

The **transformer** is the neural network architecture behind essentially every modern LLM — GPT, Claude, Llama, Gemini, and the rest. Two ideas are at its core: **tokens** and **attention**.

### Tokens

Models don't read text as characters or words — they read **tokens**, which are sub-word chunks produced by a **tokenizer**. A tokenizer converts text into a sequence of integer IDs from a fixed vocabulary (typically 32K–200K tokens).

```
Text:     "Tokenization isn't magic."
Tokens:   ["Token", "ization", " isn", "'t", " magic", "."]
IDs:      [9817, 2065, 2129, 1700, 7842, 13]
```

Why tokens instead of characters or whole words? It's a compromise between two bad extremes. Character-level models produce sequences that are far too long — and since attention is quadratic in sequence length, that's catastrophic for compute. Word-level models need an enormous vocabulary to cover every word in every language, still miss novel words (typos, names, code identifiers), and have no graceful way to handle them. **Sub-word tokenization** splits common words into single tokens and rare ones into smaller pieces, giving a manageable vocabulary (tens of thousands of tokens) that can represent anything, including text the tokenizer has never seen before.

A few practical consequences:

- **Common words are usually one token; rare words and unusual strings get split.** "the" is one token; a UUID might be ten.
- **Whitespace and punctuation count.** Leading spaces are usually part of the following token.
- **Context windows are measured in tokens, not characters.** A "128K context window" means roughly 96K English words.
- **Pricing is per token.** Both input and output tokens are billed. Understanding tokenization is how we estimate cost.

Different model families use different tokenizers, so token counts aren't directly comparable across providers.

### Self-attention

The model's job at each step is to predict the next token given everything that came before. To do that, every token needs to look at every other token in the context and decide which ones are relevant — that's **self-attention**.

For each token, the model computes three vectors: a **query** (what am I looking for?), a **key** (what do I represent?), and a **value** (what information do I carry?). It compares each token's query to every other token's key, producing attention weights — how much each other token matters to this one — and then combines their values accordingly.

```
"The cat sat on the mat because it was tired."

When predicting after "it", attention lets the model weight
"cat" heavily and "mat" lightly — that's how it figures out
what "it" refers to.
```

A transformer doesn't have just one attention computation — it has many **attention heads** running in parallel, each potentially learning a different relationship (syntactic dependency, coreference, topical similarity, etc.). Stack many layers of multi-head attention with feed-forward networks in between, and we have a transformer.

### Why this scales so well

Earlier sequence models (RNNs, LSTMs) processed tokens one at a time, left to right — slow and hard to parallelize. Transformers process every token in the context simultaneously, which maps onto GPU hardware beautifully. That single property — parallelizable training — is most of why transformers won.

The trade-off is that attention is **quadratic in sequence length**: doubling the context length quadruples the compute. That's why context windows were tiny at first and why expanding them has been a major research focus.

---

## Parameters and Embeddings

Two more terms come up constantly: **parameters** and **embeddings**. They're related but answer different questions.

### Parameters

The **parameters** of a model are the numbers — usually floating-point weights — that get adjusted during training. They are *the model*. When we say "Llama 3 has 70 billion parameters," we mean the network has 70 billion learned numerical weights.

A few things to keep in mind:

- **Parameter count drives size and cost.** A 70B parameter model in 16-bit precision needs ~140 GB of memory just to hold the weights. That's why large models need GPUs and why **quantization** (storing weights in lower precision, like 4-bit) is a big deal in deployment.
- **Bigger isn't always better.** A well-trained 8B model can outperform a poorly-trained 70B model. Architecture, data quality, and training technique matter as much as raw size.
- **Parameters are fixed at inference time.** When we call an LLM, we're not changing its weights — we're feeding text through a frozen network. Updating parameters requires retraining or fine-tuning.

### Embeddings

An **embedding** is a vector — a list of numbers, typically 256 to 4096 dimensions — that represents the meaning of a token (or a word, sentence, image, anything) in a way the model can compute with. Semantically similar inputs get similar vectors.

```
embedding("king")    ≈ [0.21, -0.43, 0.91, ..., 0.07]
embedding("queen")   ≈ [0.19, -0.41, 0.88, ..., 0.05]   # close to king
embedding("banana")  ≈ [-0.62, 0.11, 0.04, ..., 0.78]   # far from both
```

Inside a transformer, the first thing that happens to a token is it gets looked up in an **embedding table** — a learned matrix that maps each vocabulary ID to a vector. That vector flows through the rest of the network.

Embeddings turn out to be incredibly useful on their own, beyond generation:

- **Semantic search** — embed a query and a corpus of documents, then find documents whose vectors are closest (by cosine similarity). This works far better than keyword search for "find documents that mean the same thing."
- **Retrieval-Augmented Generation (RAG)** — the most common production LLM pattern. Embed the user's question, retrieve relevant chunks from a vector database, paste them into the prompt, and let the LLM answer using that context.
- **Clustering and recommendation** — group similar items by embedding distance.
- **Classification** — train a small classifier on top of embeddings instead of training a full model.

This is why **vector databases** (Pinecone, Weaviate, pgvector, etc.) have exploded in importance. Storing, indexing, and querying high-dimensional vectors at scale is a real data engineering problem — and it's one we'll see constantly when building AI applications.

```python
# Conceptual RAG flow
question = "How do I configure retention in Kafka?"

q_vec = embed(question)                       # turn question into a vector
chunks = vector_db.search(q_vec, top_k=5)     # nearest neighbors

prompt = f"Context:\n{chunks}\n\nQuestion: {question}"
answer = llm.generate(prompt)                 # LLM answers using retrieved context
```

The LLM here isn't being retrained — it's being *informed* at inference time by retrieved data. That separation between the model and the knowledge it draws on is a big part of why LLMs are practical to deploy.

---

## Key Takeaways

- An LLM is a neural network trained to predict the next token; everything else is built on that objective.
- Transformers process text as tokens (sub-word chunks) and use self-attention to let every token weigh the relevance of every other token.
- Self-attention is parallelizable, which is why transformers scale on GPU hardware where older sequence models couldn't.
- Parameters are the learned weights of the model — fixed at inference time, and the dominant factor in memory and compute cost.
- Embeddings are vector representations of meaning; they power semantic search, RAG, and most production LLM applications.
- Vector databases and embedding pipelines are now core data infrastructure, not a research curiosity.
