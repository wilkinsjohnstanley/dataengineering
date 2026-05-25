# What is Machine Learning

**Machine learning (ML)** is the subset of AI where systems learn patterns from data rather than following explicitly programmed rules. Instead of writing `if/else` logic for every scenario, we give the system examples and let it figure out the rules on its own.

## Traditional Programming vs. Machine Learning

The difference is fundamental:

- **Traditional programming:** Rules + Data → Output. A developer writes the logic. Given an input, the program follows a deterministic path to produce a result.
- **Machine learning:** Data + Expected Output → Model (learned rules). We provide examples of inputs and their correct outputs. The algorithm finds patterns that map one to the other. The resulting model can then handle new, unseen inputs.

A spam filter illustrates this well. The traditional approach: a developer writes rules ("if subject contains 'FREE MONEY', mark as spam"). The ML approach: feed the system thousands of emails labeled spam or not-spam, and it learns which patterns (word frequency, sender reputation, formatting) predict spam. The ML version adapts as spam evolves; the rule-based version needs a developer to write new rules.

## The Three Main Categories

### Supervised Learning

The model learns from **labeled data** — examples where we already know the correct answer.

- **Classification** — Predict a category. Is this email spam or not? Is this transaction fraudulent? What digit is in this image?
- **Regression** — Predict a continuous value. What will this house sell for? How many units will we sell next quarter?

Supervised learning is the most common type in production systems. It requires labeled training data, which can be expensive and time-consuming to produce.

**Common algorithms:** linear regression, logistic regression, decision trees, random forests, gradient boosting (XGBoost, LightGBM), neural networks.

### Unsupervised Learning

The model finds structure in **unlabeled data** — no correct answers are provided.

- **Clustering** — Group similar items together. Customer segmentation, document grouping, anomaly detection.
- **Dimensionality reduction** — Compress high-dimensional data into fewer dimensions while preserving structure. Useful for visualization and as a preprocessing step.
- **Association** — Find items that frequently co-occur. Market basket analysis ("customers who bought X also bought Y").

Unsupervised learning is valuable when we don't have labels or when we want to discover patterns we didn't know to look for.

**Common algorithms:** k-means, DBSCAN, hierarchical clustering, PCA, t-SNE, autoencoders.

### Reinforcement Learning

The model learns by **interacting with an environment** and receiving rewards or penalties. There's no labeled dataset — instead, the agent takes actions, observes outcomes, and adjusts its strategy to maximize cumulative reward.

- **Examples:** Game-playing agents (AlphaGo), robotic control, recommendation systems that optimize for long-term engagement, autonomous driving.
- **Key concepts:** agent, environment, state, action, reward, policy.

Reinforcement learning is powerful but harder to set up than supervised learning. It requires a well-defined environment and reward signal, and training can be unstable.

## The ML Workflow

Regardless of the category, ML projects follow a common workflow:

1. **Define the problem** — What are we predicting? What does success look like? What data do we have?
2. **Collect and prepare data** — Gather training data, clean it, handle missing values, engineer features. This step typically consumes the majority of project time.
3. **Choose a model** — Select an algorithm appropriate for the problem type and data characteristics.
4. **Train the model** — Feed the training data to the algorithm. The model adjusts its internal parameters to minimize error.
5. **Evaluate** — Test the model on held-out data it hasn't seen. Measure performance with appropriate metrics (accuracy, precision, recall, F1, RMSE, etc.).
6. **Tune and iterate** — Adjust hyperparameters, try different features, or switch algorithms based on evaluation results.
7. **Deploy and monitor** — Put the model into production, serve predictions, and monitor for performance degradation over time.

## Key Concepts

**Overfitting** — The model memorizes the training data instead of learning general patterns. It performs well on training data but poorly on new data. This is one of the most common problems in ML.

**Underfitting** — The model is too simple to capture the patterns in the data. It performs poorly on both training and new data.

**Train/test split** — We hold out a portion of the data (typically 20-30%) that the model never sees during training. Performance on this test set tells us how well the model generalizes.

**Features** — The input variables the model uses to make predictions. **Feature engineering** — the process of creating, selecting, and transforming features — is often the difference between a mediocre model and a good one.

**Hyperparameters** — Settings that control the learning process (learning rate, number of layers, tree depth). Unlike model parameters, these are set by the practitioner, not learned from data.

## Why This Matters for Data Engineers

ML models are only as good as the data that feeds them. Data engineers build and maintain the pipelines that:

- Deliver clean, timely training data
- Compute and serve features at scale (feature stores)
- Move model predictions to downstream systems
- Monitor data drift that degrades model performance

Understanding how ML works — even at a high level — makes it possible to build pipelines that serve ML workloads effectively rather than treating the model as a black box.
