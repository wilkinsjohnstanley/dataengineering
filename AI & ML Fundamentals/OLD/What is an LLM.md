# What is an LLM

A **large language model (LLM)** is a type of neural network trained on massive amounts of text data to understand and generate human language. LLMs are the technology behind tools like ChatGPT, Claude, and GitHub Copilot. They represent a step change from earlier natural language processing (NLP) approaches, both in capability and in scale.

## From Earlier NLP to LLMs

To appreciate what LLMs are, it helps to understand what came before:

- **Rule-based NLP (1960s–1990s)** — Hand-coded grammar rules and keyword matching. Worked for narrow tasks but couldn't handle the ambiguity and variety of real language.
- **Statistical NLP (1990s–2010s)** — Models like n-grams and Hidden Markov Models that learned probabilities from text corpora. Better at handling variation, but still limited in how much context they could consider.
- **Word embeddings (2013+)** — Word2Vec and GloVe represented words as dense vectors, capturing semantic relationships ("king" - "man" + "woman" ≈ "queen"). A major step forward, but these were static — one vector per word regardless of context.
- **Recurrent neural networks (2015–2018)** — LSTMs and GRUs processed text sequentially, maintaining a hidden state. Better at context than statistical methods, but struggled with long sequences and were slow to train due to sequential processing.
- **Transformers and LLMs (2017–present)** — The transformer architecture (covered in the next set of notes) solved the long-range context and parallelization problems. Scaling transformers to billions of parameters on massive datasets produced LLMs.

## What Makes an LLM "Large"

The "large" in LLM refers to two things:

- **Parameter count** — Modern LLMs have billions of parameters (learned weights). GPT-3 has 175 billion. Larger models generally have more capacity to learn patterns, though the relationship between size and capability isn't perfectly linear.
- **Training data** — LLMs are trained on enormous text corpora — hundreds of billions to trillions of tokens drawn from books, websites, code repositories, academic papers, and more.

The combination of scale in both model size and training data is what gives LLMs their broad capabilities. Smaller models trained on less data can be effective for specific tasks, but the general-purpose fluency of LLMs comes from scale.

## How LLMs Work (High Level)

At their core, LLMs are **next-token predictors**. Given a sequence of text, the model predicts the most likely next piece of text (token). This simple objective, applied at massive scale, produces surprisingly sophisticated behavior.

The process:

1. **Input text is tokenized** — Broken into tokens (roughly word pieces). "Understanding" might become ["Under", "standing"] or ["understand", "ing"] depending on the tokenizer.
2. **Tokens are converted to numerical representations** — Each token becomes a high-dimensional vector (an embedding).
3. **The transformer processes these vectors** — Through multiple layers of attention and transformation, the model builds a rich representation of the input that captures context, meaning, and relationships.
4. **The model outputs a probability distribution** over the vocabulary — For each possible next token, it assigns a probability. The actual output is selected from this distribution.

The model doesn't "understand" language the way humans do. It has learned statistical patterns about how language works — which sequences follow which, how context modifies meaning, how to maintain coherence over long passages. The result is behavior that looks remarkably like understanding.

## Key Capabilities

LLMs can perform a wide range of language tasks without being explicitly trained for each one:

- **Text generation** — Writing prose, code, summaries, translations
- **Question answering** — Providing answers based on context or learned knowledge
- **Classification** — Categorizing text by sentiment, topic, intent
- **Extraction** — Pulling structured information from unstructured text
- **Reasoning** — Following logical chains, solving problems step by step
- **Code generation** — Writing, explaining, and debugging code

This versatility comes from **in-context learning** — the ability to adapt behavior based on instructions and examples provided in the input (the prompt), without retraining the model.

## Key Limitations

LLMs are powerful but have well-known limitations:

- **Hallucination** — LLMs can generate confident-sounding text that is factually wrong. They produce plausible continuations, not verified facts.
- **Knowledge cutoff** — The model only knows what was in its training data. It has no awareness of events after training.
- **Context window** — LLMs can only process a limited amount of text at once (the context window). Early models were limited to a few thousand tokens; newer models handle hundreds of thousands, but there are still limits.
- **No persistent memory** — Each conversation starts fresh (unless the application layer adds memory). The model doesn't remember previous interactions.
- **Cost and latency** — Large models are expensive to run and slower than smaller, task-specific models.

## LLMs in the Data Stack

For data engineers, LLMs show up in several places:

- **As tools** — Text-to-SQL, code generation, documentation, data quality checks
- **As workloads** — Applications that call LLM APIs need data pipelines for logging, monitoring, prompt management, and RAG (retrieval-augmented generation) data
- **As components** — LLMs embedded in larger systems that combine retrieval, reasoning, and action

Understanding what LLMs can and can't do — and what infrastructure they need — is increasingly part of the data engineering skill set.
