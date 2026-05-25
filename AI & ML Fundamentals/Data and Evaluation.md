# Data and Evaluation

Two truths drive almost every successful ML project: the model is only as good as its data, and we only know it's good if we can measure it. Both are squarely in the data engineer's lane. We don't tune hyperparameters, but we do shape the dataset and build the infrastructure that evaluation runs on — and those are usually where models actually succeed or fail.

---

## Datasets and Data Quality

A model learns from whatever we show it. If the data is wrong, biased, narrow, or leaky, the model will reflect that — no architecture choice will save us. Getting the data right is the highest-leverage thing we can do.

### What makes training data good

A few properties matter consistently:

- **Coverage** — the data spans the inputs the model will see in production. A fraud model trained only on transactions from one region will struggle when deployed elsewhere. A chatbot trained on formal text will trip on slang.
- **Volume** — enough examples to learn the patterns. How much is enough depends on the model and task, but more is almost always better, up to a point.
- **Balance** — for classification problems, the classes should appear in reasonable proportions. A dataset that's 99% "not fraud" will produce a model that learns to always predict "not fraud" — technically 99% accurate, completely useless.
- **Freshness** — the data reflects the world the model will operate in. Customer behavior from five years ago may not predict today.
- **Cleanliness** — duplicates, malformed records, encoding errors, and inconsistent formats all degrade learning. Standard data engineering hygiene applies.
- **Correct labels** — for supervised learning, the labels need to actually be right. Mislabeled examples teach the model the wrong thing, and at scale this is one of the biggest hidden problems in ML.

### Labeling

For supervised learning, labels often don't exist naturally — we have to create them. A few common approaches:

- **Manual labeling** — humans review examples and assign labels. Slow and expensive but high quality when done well. Crowdsourcing platforms (Mechanical Turk, Scale, Labelbox) industrialize this.
- **Programmatic labeling** — write rules or use heuristics to generate labels at scale (sometimes called **weak supervision**). Faster but noisier.
- **Implicit labels** — derive labels from user behavior. A recommendation system can use "did the user click?" as a label without anyone manually labeling anything.
- **Synthetic data** — generate examples (sometimes with another model) to fill gaps in real data. Useful but introduces its own risks if the synthetic distribution doesn't match reality.

Label quality is often the bottleneck. A medium-sized clean dataset routinely beats a giant noisy one.

### Data leakage

**Data leakage** is when information from the future, or from the answer, sneaks into the features the model trains on. It looks like success during training and collapses in production. A few classic forms:

- **Target leakage** — a feature that's a near-duplicate of the label. Example: training a "will this loan default?" model with a `has_defaulted_in_last_30_days` field included.
- **Time leakage** — splitting train/test randomly when the data has a time dimension. The model effectively gets to see future examples during training. The fix: split chronologically (train on older data, test on newer).
- **Group leakage** — the same entity appearing in both train and test sets. If we're predicting user behavior, the same user shouldn't be in both — split by user, not by row.
- **Preprocessing leakage** — applying a transformation (normalization, imputation) using statistics computed on the full dataset, including the test set. The fix: compute statistics on the training set only and apply them to test.

Catching leakage requires understanding the *temporal* and *entity* structure of the data, not just its schema. This is data engineering work, not modeling work, and getting it wrong invalidates every metric we report.

### Train, validation, test

The standard practice is to split data into three sets:

- **Training set** — the model learns from this.
- **Validation set** — used during training to tune hyperparameters and decide when to stop. The model never directly trains on this, but we make decisions based on it, so it's not fully unseen.
- **Test set** — held out until the very end. Touched once, to get an honest estimate of how the model will perform on data it has truly never seen.

The test set is sacred. The moment we start iterating against it ("the model did worse — let me change something and re-test"), it stops being a test set and starts being a second validation set. Then we're left with no honest performance estimate at all.

### The data engineer's role

In an ML team, the data engineer typically owns:

- **Sourcing and ingestion** — extracting training data from operational systems, logs, third-party feeds.
- **Cleaning and deduplication** — removing junk, harmonizing formats, deduplicating examples across sources.
- **Versioning** — tracking which exact dataset was used to train which model (often with tools like DVC, LakeFS, or dataset snapshots in object storage).
- **Splitting** — generating train/val/test splits with the right semantics (chronological, by entity, etc.).
- **Pipelines for evaluation data** — ground-truth labels for production performance monitoring don't appear by themselves.

Data scientists and ML engineers care about the *content* of the data; data engineers care about the *infrastructure* that delivers it correctly and reproducibly.

---

## Bias and Evaluation

A model trained on biased data will be a biased model — there's no algorithmic magic that filters this out. And a model we haven't evaluated rigorously is just a model we don't yet know is broken.

### How models inherit bias

Bias in ML usually comes from data, not algorithms. A few common sources:

- **Historical bias** — the data reflects historical patterns we don't want to perpetuate. A hiring model trained on past hiring decisions inherits the biases of the past hirers.
- **Sampling bias** — the dataset over-represents some groups and under-represents others. A facial recognition system trained mostly on one demographic will perform worse on others.
- **Measurement bias** — the way data is collected differs across groups. If error rates in data collection vary by region, the model will look better in some places than others — for reasons unrelated to its actual capability.
- **Label bias** — the labels themselves reflect bias. If labelers from one background label sentiment differently than another, the model averages that in.

Mitigating bias is harder than identifying it, for several reasons that compound:

- **The bias is in the data, not the algorithm.** Retraining the same model on the same data produces the same bias. The fix has to reach back into how the data is collected, sampled, or labeled.
- **Correlated features sneak it back in.** Removing an obvious sensitive feature (like a demographic field) rarely solves the problem, because other features often correlate with it. A model can reconstruct the removed signal from zip code, name, browsing history, or dozens of other proxies.
- **"Fair" has multiple, conflicting definitions.** Equal error rates across groups, equal positive prediction rates across groups, and equal calibration across groups are all reasonable fairness criteria — and except in trivial cases, they're mathematically impossible to satisfy simultaneously. Picking one means accepting that we're not satisfying the others.
- **There's usually a trade-off with the headline metric.** Reducing bias often costs accuracy on the metric the model was optimized for. Whether that trade-off is acceptable is a business and ethical question, not a technical one.
- **Historical bias is embedded in reality.** If past decisions were biased, the outcomes the model is trying to predict are themselves biased. The training signal is the problem.

Most mitigations live in the data pipeline — rebalancing samples, relabeling, augmenting underrepresented groups — but no purely technical fix removes bias completely. Recognizing where it comes from is the first step; the rest is ongoing work.

### Evaluation metrics for classical ML

For traditional ML, evaluation is mostly a question of picking the right metric for the task:

- **Accuracy** — fraction of predictions that are correct. Easy to understand, but misleading on imbalanced data (the 99%-not-fraud model is "99% accurate" and useless).
- **Precision** — of the predictions we said were positive, how many actually were? High precision = few false positives.
- **Recall** — of the actual positives, how many did we catch? High recall = few false negatives.
- **F1** — harmonic mean of precision and recall. A single number when both matter.
- **AUC-ROC** — how well the model ranks positives above negatives across all decision thresholds. Useful when we care about ranking, not a fixed cutoff.
- **RMSE / MAE** — for regression tasks (predicting numbers), how far off are the predictions on average.

Which metric matters depends on the cost of different errors. A medical screening test wants high recall (don't miss cases) even at the cost of some precision (some false alarms are acceptable). A spam filter wants high precision (don't quarantine real mail) even at the cost of some recall (some spam gets through).

```
                  Predicted Positive   Predicted Negative
Actual Positive       TP                    FN
Actual Negative       FP                    TN

  precision = TP / (TP + FP)     "of what we flagged, how much was right"
  recall    = TP / (TP + FN)     "of what was real, how much did we catch"
```

### Evaluation for generative systems

LLMs and other generative models are harder to evaluate because the output is open-ended — there's no single "correct" answer to compare against. A few approaches in use:

- **Reference-based metrics** — compare generated text against a reference using metrics like BLEU or ROUGE. Cheap and automatic, but they reward surface-level overlap rather than meaning. Limited for modern LLMs.
- **Embedding-based similarity** — embed the generated and reference texts, compare vectors. Better at capturing meaning than n-gram overlap, but still requires a reference.
- **Benchmarks** — standardized test sets like MMLU (knowledge), HumanEval (code), GSM8K (math). Useful for comparing models, but easy to game and not representative of real use.
- **LLM-as-judge** — have a strong LLM grade the outputs against a rubric. Scales well, but inherits the judge's biases and blind spots.
- **Human evaluation** — humans rate outputs on quality, helpfulness, safety, etc. The gold standard for nuanced tasks, but slow and expensive.
- **Task-grounded evaluation** — evaluate on the actual downstream task. If the LLM is part of a customer support flow, the metric is "did the customer get their problem solved?" not BLEU score.

For production LLM applications, the realistic answer is usually a layered combination: automated benchmarks for regression detection, LLM-as-judge for scaled review, and human evaluation on a sample of real production traffic. Each layer catches different failure modes.

### Production monitoring

Evaluation doesn't end at deployment. Models in production need ongoing monitoring:

- **Performance metrics** — accuracy, precision, recall (or generative-task equivalents) against fresh ground-truth labels as they become available.
- **Prediction distribution** — is the model suddenly predicting "positive" twice as often as last week? Something may have changed upstream.
- **Input distribution (data drift)** — are the inputs themselves shifting? A model that's used to one input distribution will degrade silently if the world changes.
- **Latency and error rates** — the boring infrastructure metrics still matter.

All of this is a pipeline problem: log predictions and inputs, join with eventual outcomes, compute metrics, alert on anomalies. Same skill set as any other observability stack — just with ML semantics layered on top.

---

## Key Takeaways

- Data quality — coverage, balance, freshness, correct labels — drives model quality more than any modeling choice.
- Data leakage is the silent killer: features that contain future or target information, or sloppy train/test splits, produce models that look great offline and fail in production.
- Train/validation/test splits exist to give honest performance estimates; the test set is used once, at the end.
- Bias in models comes from bias in data; mitigations mostly live in the data pipeline.
- Pick evaluation metrics that match the cost of different errors — accuracy alone is rarely enough.
- Evaluating generative systems is fundamentally harder; production setups layer benchmarks, LLM-as-judge, and human review.
- Evaluation doesn't end at deployment — drift and performance monitoring are ongoing data pipeline work.
