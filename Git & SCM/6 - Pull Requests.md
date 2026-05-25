# Pull Requests

## What a Pull Request Is

A **pull request** (PR) is not a Git feature — it's a feature of platforms like GitHub, GitLab (where it's called a "merge request"), and Bitbucket. A PR is a request to merge changes from one branch into another, packaged with a description and a space for discussion and review.

PRs are the standard way teams get code from a feature branch into `main`. Instead of merging directly, we open a PR so that teammates can review the changes before they're merged.

---

## Creating a PR on GitHub

The typical workflow:

1. Push the branch to the remote:

```bash
git push -u origin feature/add-logging
```

2. On GitHub, navigate to the repository — GitHub usually shows a banner prompting us to create a PR for the recently pushed branch. Click **Compare & pull request**.

3. Fill in the PR:
   - **Title** — short summary of the change
   - **Description** — what changed and why. Link to any relevant issues
   - **Reviewers** — assign teammates to review
   - **Base branch** — the branch we're merging into (usually `main`)

---

## Code Review Basics

Once a PR is open, reviewers look at the changes and leave feedback. Reviews typically focus on:

- **Correctness** — does the code do what it's supposed to?
- **Clarity** — is it readable and understandable?
- **Edge cases** — are there scenarios that aren't handled?
- **Style** — does it follow the team's conventions?

Reviewers can **approve** the PR, **request changes**, or leave **comments** for discussion. Most teams require at least one approval before merging.

---

## Merging a PR

Once approved, the PR can be merged. GitHub offers three merge options:

- **Merge commit** — creates a merge commit that joins the two branches. Preserves full branch history.
- **Squash and merge** — combines all commits on the branch into a single commit. Keeps `main` history clean.
- **Rebase and merge** — replays the branch's commits on top of `main`. Linear history, no merge commit.

Which one to use depends on the team's preference. Squash-and-merge is common for feature branches where the individual commits aren't meaningful on their own.

---

## Cleaning Up After Merge

After merging, delete the branch — it's served its purpose:

```bash
# Delete the remote branch (GitHub also offers a button for this)
git push origin --delete feature/add-logging

# Delete the local branch
git branch -d feature/add-logging

# Pull the latest main
git checkout main
git pull
```

Keeping old branches around creates clutter. Delete merged branches as a habit.
