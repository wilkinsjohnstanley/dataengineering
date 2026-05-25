# What is Artificial Intelligence

**Artificial intelligence (AI)** is the broad field of building systems that can perform tasks normally requiring human intelligence — recognizing images, understanding language, making decisions, generating content. It's been around as a discipline since the 1950s, but recent advances in compute power, data availability, and algorithmic design have made it a central part of the modern technology landscape.

## A Brief History

AI research has moved through several distinct eras:

- **1950s–1960s — Early optimism.** Alan Turing posed the question "Can machines think?" Researchers built programs that could prove theorems and play checkers. Expectations were high.
- **1970s–1980s — AI winters.** Progress stalled. Early systems couldn't scale beyond toy problems. Funding dried up — twice. These periods are known as the "AI winters."
- **1980s–1990s — Expert systems.** Rule-based systems that encoded human knowledge (if X then Y) saw commercial adoption in narrow domains like medical diagnosis and manufacturing. They worked, but were brittle and expensive to maintain.
- **2000s–2010s — Machine learning takes over.** Instead of hand-coding rules, researchers shifted to statistical approaches that learn patterns from data. This era gave us practical speech recognition, recommendation engines, and image classifiers.
- **2020s — The generative AI era.** Large language models (GPT, Claude), image generators (DALL-E, Stable Diffusion), and multimodal systems have made AI a mainstream tool. The shift from "AI as research curiosity" to "AI as infrastructure" is happening now.

## Major Paradigms

AI isn't one technique — it's a collection of approaches. The major paradigms we'll encounter:

- **Rule-based / symbolic AI** — Explicitly programmed logic. "If the temperature exceeds 100°C, trigger an alert." Predictable and explainable, but doesn't scale to complex, ambiguous problems.
- **Machine learning** — Systems that learn from data rather than being explicitly programmed. This is the dominant paradigm today, and we'll cover it in depth in the next set of notes.
- **Deep learning** — A subset of machine learning using neural networks with many layers. Powers most modern breakthroughs in vision, language, and generation.
- **Generative AI** — Models that create new content (text, images, code, audio) rather than just classifying or predicting. Built on deep learning, particularly the transformer architecture.

## Narrow AI vs. General AI

An important distinction:

- **Narrow AI (ANI)** — Systems designed for a specific task. A spam filter, a chess engine, a language model — each is extremely capable within its domain but can't transfer that ability to unrelated tasks. Every AI system in production today is narrow AI.
- **Artificial General Intelligence (AGI)** — A hypothetical system with human-level reasoning across any domain. AGI doesn't exist yet, and there's no consensus on when — or whether — it will.

When we talk about AI in a data engineering context, we're always talking about narrow AI: specific models solving specific problems, backed by specific data pipelines.

## Where AI Fits in the Technology Landscape

AI doesn't exist in isolation. It sits on top of a stack that data engineers build and maintain:

- **Data collection and storage** — Models need training data. That data has to be ingested, cleaned, stored, and versioned.
- **Compute infrastructure** — Training large models requires GPUs/TPUs, distributed computing, and orchestration. Inference (using a trained model) has its own scaling challenges.
- **MLOps and pipelines** — Getting a model from a notebook to production requires feature pipelines, model registries, serving infrastructure, and monitoring. This is where data engineering and ML engineering overlap most directly.
- **APIs and integration** — Most consumers of AI interact through APIs. The model is a service; the data pipeline feeds it.

Understanding AI at this level — what it needs, how it fails, and where the data engineering work fits — is the goal of this module.
