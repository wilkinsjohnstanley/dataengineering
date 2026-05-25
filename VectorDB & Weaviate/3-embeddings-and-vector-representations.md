# Embeddings and Vector Representations

## What is an Embedding?

An **embedding** is a numerical representation of a piece of data — typically an array (vector) of floating-point numbers. The key property of an embedding is that it captures the **meaning** or **semantic content** of the data, not just its surface form.

Here's what that means concretely. Take these three sentences:

1. "The cat sat on the mat"
2. "A kitten was resting on the rug"
3. "Stock prices fell sharply on Tuesday"

An embedding model would produce vectors for each of these. Sentences 1 and 2 would have vectors that are **close together** in the vector space — they're about the same thing. Sentence 3 would be **far away** from both — it's about something completely different. The model has learned to map semantically similar inputs to nearby points in a high-dimensional space.

An embedding might look something like this (greatly simplified — real embeddings have hundreds or thousands of dimensions):

```
"The cat sat on the mat"           → [0.12, -0.34, 0.56, 0.78, -0.11, ...]
"A kitten was resting on the rug"  → [0.14, -0.31, 0.52, 0.81, -0.09, ...]
"Stock prices fell sharply"        → [-0.67, 0.42, -0.15, 0.03, 0.89, ...]
```

Notice how the first two vectors have similar values across their dimensions, while the third is completely different.

## How Embeddings Are Generated

Embeddings come from **machine learning models** that have been trained on massive amounts of data. These models learn to map inputs into a vector space where distance corresponds to similarity. You don't need to train these models yourself — you use pre-trained models or API services.

Common approaches for generating text embeddings:

- **OpenAI Embeddings API** — send text, get back a vector (e.g., `text-embedding-3-small` produces 1536-dimensional vectors). Simple API call, pay per token.
- **Sentence Transformers** — open-source models you can run locally. Models like `all-MiniLM-L6-v2` are popular for their balance of quality and speed.
- **Cloud provider models** — Google's Vertex AI, AWS Bedrock, and Azure all offer embedding endpoints.

The same concept applies to other data types:

- **Images** — models like CLIP produce embeddings from images, mapping them into the same space as text (so you can search images with text queries)
- **Audio** — models like Whisper can transcribe audio to text, which you then embed, or specialized audio embedding models exist
- **Multimodal** — some models embed text and images into a shared space, enabling cross-modal search

## Dimensionality

The **dimensionality** of an embedding is the number of values in the vector. This varies by model:

- `text-embedding-3-small` (OpenAI) — 1536 dimensions
- `all-MiniLM-L6-v2` (Sentence Transformers) — 384 dimensions
- `text-embedding-3-large` (OpenAI) — 3072 dimensions

Higher dimensionality can capture more nuance but requires more storage and compute. In practice, the choice of model matters far more than raw dimensionality — a well-trained 384-dimensional model often outperforms a poorly trained 1536-dimensional one.

## What Embeddings Capture (and What They Don't)

This is worth being clear about. Embeddings capture **semantic similarity as learned by the model**. They're remarkably good at:

- Recognizing synonyms and paraphrases
- Grouping related concepts together
- Capturing topical similarity across different phrasings

But they have limitations:

- **They don't understand your domain automatically** — a general-purpose model may not distinguish between technical terms in your specific field
- **They can reflect biases** present in their training data
- **They're a lossy compression** — you can't reconstruct the original text from an embedding. Information is lost.
- **Negation and subtle logic** can be tricky — "this movie is not good" and "this movie is good" may end up closer together than you'd like

## Why This Matters

Embeddings are the bridge between unstructured data and vector databases. Without embeddings, you just have raw text or images. With embeddings, you have numerical representations that a database can index, compare, and search efficiently. The entire value proposition of a vector database depends on the quality of the embeddings you feed into it.

When you're designing a pipeline that involves a vector database, the choice of embedding model is one of the most consequential decisions you'll make. It determines what "similarity" means in your system.
