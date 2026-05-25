# Git Exercise — Clone, Branch, and Pull

## Part 1: Clone the Repo

1. Go to the repo on GitHub and copy the HTTPS URL.
2. In your terminal, navigate to where you want the project to live and clone it:
   ```
   git clone <repo-url>
   ```
3. Move into the repo folder:
   ```
   cd <repo-name>
   ```
4. Run `git status` to confirm you're on the `main` branch with a clean working directory.

## Part 2: Create Your Branch

1. Create a new branch named after yourself and switch to it:
   ```
   git checkout -b yourname
   ```
   We use `checkout -b` instead of `git branch` because `git branch` creates the branch but leaves you on the current one. `checkout -b` creates it and switches to it in one step.

2. Run `git branch` to confirm you're on your new branch.

3. Push your branch to the remote so it exists on GitHub:
   ```
   git push -u origin yourname
   ```

## Part 3: Pull from Main

The trainer will now push a change to `main`. Once that's done:

1. Run `git pull` on your branch:
   ```
   git pull
   ```
2. Check `git log` — the trainer's change does not appear. Your branch is still where it was. A `git pull` on your branch only pulls changes for *your* branch from the remote. It doesn't bring in changes from other branches.

## Part 4: Pull Another Branch into Yours

To get the trainer's changes into your branch, you need to explicitly pull from `main`:

```
git pull origin main
```

This fetches the latest changes from the remote `main` branch and merges them into your current local branch. It's equivalent to running `git fetch origin main` followed by `git merge origin/main`.

Check `git log` again — the trainer's change is now in your branch's history. This is how you stay up to date with changes happening on another branch.