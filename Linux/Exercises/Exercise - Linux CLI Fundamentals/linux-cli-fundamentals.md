# Linux Command Line Basics

**Duration:** ~30 minutes  
**Environment:** macOS/Linux terminal, or Windows via WSL or the MinGW terminal (Git Bash)

By the end of this exercise you'll be comfortable navigating the filesystem, managing files, and searching through content — all without leaving the terminal.

---

## The Manual

Every command has built-in documentation called a **man page** (short for manual). If you want to know what a command does or what flags it supports, you can look it up without leaving the terminal:

```bash
man ls
```

Use the arrow keys to scroll, and press `q` to quit.

> **Windows/MinGW users:** `man` may not be available in MinGW. Use `--help` instead, e.g. `ls --help`.

---

## Part 1 — Navigation & Files

### Where am I?

Open your terminal. You can always find out where you are with:

```bash
pwd
```

This prints your **current working directory** — think of it as your terminal's "current location" on the filesystem.

### What's here?

List the contents of the current directory:

```bash
ls
```

Useful `ls` flags:
- `-a` — show hidden files (names starting with `.`)
- `-l` — long format: shows permissions, size, and modification date
- `-h` — human-readable file sizes (use with `-l`, e.g. `ls -lh`)
- `-t` — sort by modification time, newest first

### Moving around

Navigate into a directory with `cd`:

```bash
cd Documents
```

Go back up one level with `..`:

```bash
cd ..
```

You can also navigate using an **absolute path** (starting from the root of the filesystem):

```bash
cd /home/yourname
# or on macOS:
cd /Users/yourname
```

A shortcut to jump straight to your home directory:

```bash
cd ~
```

### Creating directories and files

Make a new directory:

```bash
mkdir practice
cd practice
```

Useful `mkdir` flags:
- `-p` — create nested directories in one go, e.g. `mkdir -p src/controllers/auth`

Create an empty file:

```bash
touch notes.txt
```

Confirm it's there:

```bash
ls
```

### Copying, moving, and deleting

Copy a file:

```bash
cp notes.txt notes_backup.txt
```

Useful `cp` flags:
- `-r` — copy a directory and all its contents recursively, e.g. `cp -r src src_backup`

Rename (or move) a file:

```bash
mv notes_backup.txt old_notes.txt
```

Delete a file:

```bash
rm old_notes.txt
```

Useful `rm` flags:
- `-r` — delete a directory and all its contents recursively
- `-i` — prompt for confirmation before each deletion (safer when you're unsure)

> ⚠️ There's no recycle bin — `rm` is permanent. Double-check before you run it.

---

## Part 2 — Viewing Files, Searching & Filtering

For this part, you'll need a file with some content. Let's create one using `nano`:

```bash
nano notes.txt
```

Type a few lines of text — anything you like, but include the word `error` somewhere in there. Save with `Ctrl+O`, then `Enter`, and exit with `Ctrl+X`.

### Viewing file contents

Print the entire file to the terminal:

```bash
cat notes.txt
```

For longer files, `less` lets you scroll through page by page (press `q` to quit):

```bash
less notes.txt
```

View just the first or last few lines:

```bash
head notes.txt
tail notes.txt
```

By default these show 10 lines. You can specify a number:

```bash
head -5 notes.txt
tail -3 notes.txt
```

### Searching with grep

Search for a word or phrase inside a file:

```bash
grep "error" notes.txt
```

`grep` will print every line that contains a match. Useful flags:
- `-i` — case-insensitive search
- `-n` — show line numbers alongside matches
- `-r` — search recursively through all files in a directory, e.g. `grep -r "error" src/`

```bash
grep -i "error" notes.txt
```

### Piping

The `|` character lets you send the output of one command into another. For example, to list all files in a directory and filter the results:

```bash
ls | grep "notes"
```

This is especially useful when a directory has many files and you're looking for something specific.

---

## Part 3 — Mini Project

Now you'll put it all together. Using only the terminal, set up a Python project with the following structure:

```
my_project/
├── .venv/
├── docs/
│   └── placeholder.txt
└── src/
    ├── main.py
    ├── controllers/
    ├── services/
    └── daos/
```

Work through these steps:

**1. Create the project folder and move into it**

```bash
mkdir my_project
cd my_project
```

**2. Create the virtual environment**

```bash
python -m venv .venv
```

Confirm it was created (remember, it's a hidden directory):

```bash
ls -a
```

**3. Create the top-level folders**

```bash
mkdir docs src
```

**4. Create the placeholder file in docs/**

```bash
touch docs/placeholder.txt
```

**5. Create main.py in src/**

```bash
touch src/main.py
```

**6. Create the subdirectories inside src/**

```bash
mkdir src/controllers src/services src/daos
```

**7. Verify your structure**

Check each level:

```bash
ls
ls docs
ls src
```

If everything looks right, you're done! Your project is ready to build on.