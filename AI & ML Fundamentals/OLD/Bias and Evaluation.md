# Bias and Evaluation

Models learn from data, and data reflects the world — including its inequities, blind spots, and measurement errors. **Bias** in ML refers to systematic errors that produce unfair or skewed outcomes. **Evaluation** is how we measure whether a model is actually doing what we want. Both topics are essential for building and supporting responsible AI systems.

## How Bias Enters Models

Bias isn't a single phenomenon. It enters models through multiple paths:

### Data Bias

The most common source. If the training data doesn't represent the real world fairly, the model won't either.

- **Selection bias** — The data over-represents some groups or scenarios and under-represents others. A hiring model trained on historical hiring data inherits past biases in who was hired.
- **Historical bias** — The data accurately reflects a reality that is itself biased. Crime data may reflect policing patterns more than actual crime distribution.
- **Measurement bias** — The way data is collected systematically distorts certain groups. Medical datasets that under-represent certain demographics lead to models that perform worse for those populations.
- **Representation bias** — Certain languages, cultures, or perspectives dominate the training corpus. LLMs trained primarily on English web text reflect English-speaking, internet-using populations disproportionately.

### Labeling Bias

Human annotators bring their own biases to labeling tasks. If labelers are more likely to flag certain types of content as "toxic" based on dialect or cultural context, the model learns that bias. Annotator disagreement isn't just noise — it often reflects genuine ambiguity or differing cultural norms.

### Algorithmic Bias

Even with perfectly representative data, model design choices can introduce or amplify bias:

- **Optimization targets** — A model optimized for overall accuracy may achieve that by performing well on the majority group while performing poorly on minority groups.
- **Feature selection** — Using features that serve as proxies for protected attributes (ZIP code as a proxy for race, for example).
- **Feedback loops** — A recommendation system that shows content based on past engagement creates a cycle that reinforces existing patterns and narrows exposure.

## Types of Bias in Practice

- **Stereotyping** — LLMs that associate certain professions with certain genders, or certain behaviors with certain ethnicities, based on patterns in training text.
- **Disparate performance** — A facial recognition system that works well for some skin tones and poorly for others because the training data was unbalanced.
- **Exclusion** — A voice assistant that struggles with non-standard accents because training data didn't include them.
- **Amplification** — A model that takes a slight imbalance in training data and produces outputs that exaggerate it.

## Model Evaluation

Evaluation tells us how well a model performs — and crucially, whether it performs well across different conditions and groups.

### Standard Metrics

**For classification tasks:**

| Metric | What It Measures |
|---|---|
| **Accuracy** | Percentage of correct predictions overall |
| **Precision** | Of predictions labeled positive, how many were actually positive |
| **Recall (Sensitivity)** | Of actual positives, how many did the model catch |
| **F1 Score** | Harmonic mean of precision and recall — balances both |
| **AUC-ROC** | Model's ability to distinguish between classes across all thresholds |

**For regression tasks:**

| Metric | What It Measures |
|---|---|
| **MAE (Mean Absolute Error)** | Average magnitude of errors |
| **RMSE (Root Mean Squared Error)** | Like MAE but penalizes large errors more heavily |
| **R² (R-Squared)** | Proportion of variance explained by the model |

**For language models:**

| Metric | What It Measures |
|---|---|
| **Perplexity** | How surprised the model is by the test data (lower is better) |
| **BLEU / ROUGE** | Overlap between generated text and reference text (translation/summarization) |
| **Human evaluation** | Human raters assess quality, helpfulness, accuracy, safety |

### The Limits of Aggregate Metrics

A model with 95% overall accuracy might have 99% accuracy for one group and 80% for another. Aggregate metrics hide these disparities. **Disaggregated evaluation** — breaking metrics down by demographic group, data source, or use case — reveals problems that top-line numbers mask.

### Evaluation Pitfalls

- **Data leakage** — If test data overlaps with training data, evaluation metrics are artificially inflated. The model looks better than it actually is.
- **Benchmark overfitting** — Optimizing for specific benchmarks can improve scores without improving real-world performance. A model can "study for the test" just like a student can.
- **Static benchmarks** — Benchmarks become less useful over time as models are specifically optimized for them and as the tasks they measure become less representative of real challenges.
- **Metric gaming** — Optimizing for one metric at the expense of others. Maximizing recall (catching every positive case) can tank precision (too many false positives).

## Evaluation for Fairness

Fairness evaluation goes beyond "does the model work well" to "does the model work well for everyone."

**Fairness metrics include:**

- **Demographic parity** — The model's positive prediction rate is the same across groups.
- **Equal opportunity** — The model's true positive rate is the same across groups (people who deserve a positive outcome get one at equal rates).
- **Predictive parity** — The model's precision is the same across groups.

These metrics often conflict — satisfying one can make it impossible to satisfy another. There's no single "correct" definition of fairness. The right choice depends on the context, the stakes, and the values of the stakeholders.

## Mitigation Strategies

Bias can be addressed at multiple points:

### Pre-training (data level)

- Balanced data collection and sampling
- Deduplication to prevent over-weighting
- Data augmentation to fill representation gaps
- Careful curation of training corpora

### During training (algorithm level)

- Fairness constraints built into the loss function
- Adversarial debiasing — training the model to be unable to predict protected attributes
- Reweighting — giving more weight to under-represented examples

### Post-training (output level)

- Calibration — adjusting model outputs to correct for known biases
- Threshold adjustment — using different decision thresholds for different groups
- Human review — flagging edge cases for human judgment

### Ongoing (operational level)

- Monitoring model performance across groups in production
- Collecting feedback to identify emerging disparities
- Regular re-evaluation as data and populations shift

## Why This Matters for Data Engineers

Bias and evaluation aren't solely ML team concerns. Data engineers contribute to — and can help mitigate — these issues:

- **Data pipeline transparency** — Building pipelines with clear lineage so the ML team can trace model behavior back to data sources.
- **Representation monitoring** — Adding checks to pipelines that flag when training data becomes skewed or when a demographic group is under-represented.
- **Evaluation infrastructure** — Supporting disaggregated evaluation by ensuring metadata (demographics, source, timestamp) flows through the pipeline alongside the data itself.
- **Feedback loops** — Building the pipelines that capture model predictions in production, enabling monitoring for drift and bias over time.

A model is only as fair as the data and infrastructure behind it. Data engineers play a direct role in both.
