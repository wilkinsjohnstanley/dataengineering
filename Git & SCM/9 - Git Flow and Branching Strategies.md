# Git Flow & Branching Strategies

## Why Teams Need a Branching Strategy

A **branching strategy** is a team's agreed-upon convention for how branches are created, named, and merged. Without one, repositories become a tangle of long-lived branches with unclear purposes, and merging becomes painful. A clear strategy answers questions like: Where does new work start? What gets merged into what? How do we handle releases?

---

## Git Flow

**Git Flow** is a well-known branching model with clearly defined branch types:

- **`main`** — always reflects production. Every commit on `main` is a release.
- **`develop`** — the integration branch where features come together. This is the "next release" in progress.
- **`feature/*`** — branched from `develop`, merged back into `develop` when complete.
- **`release/*`** — branched from `develop` when preparing a release. Bug fixes go here, then it merges into both `main` and `develop`.
- **`hotfix/*`** — branched from `main` to fix urgent production issues. Merges into both `main` and `develop`.

```
main:       ──●─────────────────●──────●──
               \               /      /
develop:        ──●───●───●───●──────●──
                   \     /
feature:            ●───●
```

Git Flow works well for projects with scheduled releases and formal release processes. It's more structure than many teams need, but it provides clear guardrails.

---

## GitHub Flow

**GitHub Flow** is a simpler alternative used by many teams, especially those practicing continuous deployment:

1. `main` is always deployable
2. Create a feature branch from `main`
3. Commit and push to the feature branch
4. Open a pull request
5. After review, merge into `main`
6. Deploy

That's it. No `develop` branch, no release branches. The simplicity makes it easy to follow but assumes the team can deploy frequently and that `main` is always in a good state.

---

## Trunk-Based Development

**Trunk-based development** takes simplicity even further. Everyone commits to `main` (the "trunk") directly or through very short-lived branches (merged within a day or two). Long-lived feature branches are avoided entirely.

This approach relies heavily on:

- Strong automated testing (to catch issues immediately)
- Feature flags (to merge incomplete features without exposing them to users)
- Small, frequent commits

Trunk-based development is common at large tech companies and pairs naturally with continuous integration and continuous deployment (CI/CD).

---

## Choosing a Strategy

| Factor | Git Flow | GitHub Flow | Trunk-Based |
|---|---|---|---|
| Release cadence | Scheduled releases | Continuous deployment | Continuous deployment |
| Team size | Medium to large | Small to medium | Any (with strong CI) |
| Complexity | High | Low | Low |
| Long-lived branches | Yes (`develop`) | No | No |
| Best for | Versioned software, mobile apps | Web apps, SaaS | Teams with mature CI/CD |

There's no universally "best" strategy. The right choice depends on how the team releases software, how many people are contributing, and how mature the testing and deployment infrastructure is. Most teams we'll encounter in practice use either GitHub Flow or something close to it.
