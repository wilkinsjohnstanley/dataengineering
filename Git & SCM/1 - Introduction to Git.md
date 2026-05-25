# Introduction to Git

## What is Version Control?

**Version control** (also called **source code management** or **SCM**) is a system that tracks changes to files over time. It records who changed what, when, and why — and it lets us roll back to any previous state if something goes wrong.

Without version control, teams end up with folders full of files like `report_final_v2_ACTUAL_final.docx`. With version control, there's one version of the truth, and the full history is always available.

---

## What is Git?

**Git** is a distributed version control system created by Linus Torvalds in 2005 (yes, the same person who created Linux). It's the industry standard — virtually every modern software team uses Git, and platforms like **GitHub**, **GitLab**, and **Bitbucket** are all built on top of it.

Git tracks changes at the file level, stores the complete history of a project, and provides tools for coordinating work across a team.

---

## Why Git Matters in a Team Environment

On a solo project, Git is useful for history and undo. On a team, it becomes essential. Git enables multiple people to work on the same codebase simultaneously without overwriting each other's work. It provides:

- **Parallel development** — team members work on separate branches without interfering with each other
- **History and accountability** — every change is recorded with who made it and why
- **Safe experimentation** — branches let us try things without risking stable code
- **Code review** — pull requests (covered later) give the team a chance to review changes before they're merged

---

## Centralized vs. Distributed Version Control

Older version control systems like **SVN** and **TFS** use a **centralized** model: there's one server with the repository, and everyone connects to it to get or submit changes. If the server goes down, nobody can work.

Git uses a **distributed** model. Every developer has a full copy of the entire repository — complete history and all — on their own machine. We can commit, branch, and view history entirely offline. The remote repository (e.g., on GitHub) is a shared hub for syncing work, but it's not the single point of failure.

| | Centralized (SVN) | Distributed (Git) |
|---|---|---|
| Repository location | Server only | Every developer's machine |
| Offline work | Limited | Full capability |
| Speed | Network-dependent | Local operations are instant |
| Single point of failure | Yes | No |

This distributed nature is one of the reasons Git became dominant — it's faster, more resilient, and gives developers more flexibility in how they work.
