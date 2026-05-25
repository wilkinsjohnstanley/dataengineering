# How Transformers Work: Attention, Tokens

The **transformer** is the architecture behind modern LLMs. Introduced in a 2017 paper titled "Attention Is All You Need," it replaced recurrent and convolutional approaches for sequence processing and became the foundation for GPT, BERT, Claude, and virtually every major language model since. Understanding how transformers work — at least at a conceptual level — makes it much easier to reason about model behavior, limitations, and infrastructure requirements.

## Tokenization

Before a transformer can process text, the text must be converted into **tokens** — discrete units the model operates on.

### How Tokenization Works

Tokens aren't exactly words. Most modern LLMs use **subword tokenization** (typically Byte-Pair Encoding or SentencePiece), which breaks text into pieces that balance vocabulary size with coverage:

- Common words stay whole: "the" → `[the]`
- Less common words get split: "tokenization" → `[token] [ization]`
- Rare words break down further: "defenestration" → `[def] [en] [est] [ration]`
- Numbers and code often tokenize character by character or in small chunks

A rough rule of thumb: one token ≈ 0.75 words in English (or about 4 characters).

### Why Tokenization Matters

- **Context window limits are measured in tokens**, not words. A model with a 128K token context window can process roughly 96,000 words.
- **Cost is per-token** for API-based models. Understanding tokenization helps estimate costs.
- **Tokenization affects model behavior.** Languages, code, and specialized terminology that tokenize into many small pieces are harder for the model to process efficiently.

## The Attention Mechanism

The core innovation of the transformer is **self-attention** — a mechanism that lets the model look at all parts of the input simultaneously and determine which parts are relevant to each other.

### The Problem Attention Solves

Consider the sentence: "The bank by the river was muddy, but the bank downtown approved the loan."

To understand each use of "bank," the model needs to consider the surrounding context. Older architectures (RNNs) processed text left to right, making it hard to connect distant words. Attention lets the model directly relate any token to any other token, regardless of distance.

### How Self-Attention Works

For each token in the input, the model computes three vectors:

- **Query (Q)** — "What am I looking for?"
- **Key (K)** — "What do I contain?"
- **Value (V)** — "What information do I provide?"

The attention score between two tokens is computed by comparing one token's Query with another's Key. High scores mean strong relevance. These scores are used to create a weighted combination of the Value vectors, producing a context-aware representation of each token.

In simplified terms:

1. Each token asks: "Which other tokens should I pay attention to?"
2. Attention scores determine the weights
3. The output for each token is a weighted blend of information from all tokens it attends to

### Multi-Head Attention

A single attention computation captures one type of relationship. **Multi-head attention** runs several attention computations in parallel (typically 8–96 "heads"), each focusing on different types of patterns — syntactic relationships, semantic similarity, positional patterns, etc. The results are concatenated and combined.

This is what gives transformers their ability to capture multiple types of relationships simultaneously.

## Transformer Architecture

A transformer model is built from stacked layers, each containing:

1. **Multi-head self-attention** — The layer where tokens attend to each other
2. **Feed-forward network** — A standard neural network applied to each token independently, adding non-linear transformation capacity
3. **Layer normalization and residual connections** — Techniques that keep training stable as models get deeper

A typical LLM stacks dozens to over a hundred of these layers. GPT-3 has 96 layers. Each layer refines the model's understanding of the input.

### Encoder vs. Decoder

The original transformer paper described an **encoder-decoder** architecture:

- **Encoder** — Processes the full input and builds a contextual representation. Attention can look at all tokens (bidirectional). Used in models like BERT.
- **Decoder** — Generates output one token at a time. Attention is **masked** so each token can only attend to previous tokens (left-to-right). Used in GPT-style models.

Most modern LLMs (GPT, Claude, LLaMA) are **decoder-only** models. They generate text autoregressively — one token at a time, each token conditioned on all previous tokens.

## Why Transformers Scale So Well

Two properties make transformers particularly suited to scaling:

- **Parallelization** — Unlike RNNs that must process tokens sequentially, attention computations can run in parallel across all tokens. This maps efficiently to GPU hardware.
- **Scalability** — Empirically, transformer performance improves predictably as model size, data, and compute increase. This "scaling law" is what motivated the push to build ever-larger models.

The trade-off is that self-attention has **quadratic complexity** with respect to sequence length — processing a sequence of length N requires N² attention computations. This is why context window limits exist and why extending them is an active area of research.

## Positional Encoding

Attention is **order-agnostic** by default — it doesn't inherently know that token 1 comes before token 2. To preserve sequence order, transformers add **positional encodings** to the input embeddings. These encodings give the model information about where each token sits in the sequence.

Modern approaches like **Rotary Position Embeddings (RoPE)** allow models to generalize better to sequences longer than those seen during training.

## Putting It Together

When a transformer-based LLM processes a prompt:

1. Text is tokenized into a sequence of token IDs
2. Token IDs are mapped to embedding vectors, and positional encodings are added
3. The sequence passes through dozens of transformer layers, each applying multi-head attention and feed-forward transformations
4. The final layer outputs a probability distribution over the vocabulary for the next token
5. A token is selected (via sampling or greedy decoding), appended to the sequence, and the process repeats

This loop continues until the model produces a stop token or hits a length limit. Every token generated requires a full forward pass through all layers, which is why generation is the expensive part of running an LLM.
