# REPL and Jupyter

Python gives you multiple ways to write and run code. Two of the most common for exploration and learning are the **REPL** and **Jupyter notebooks**.

---

## The REPL

**REPL** stands for **Read-Eval-Print Loop**. It's an interactive shell where you type a Python expression, Python evaluates it, prints the result, and waits for the next input.

To start it, open a terminal and type `python` (or `python3` on some systems):

```
$ python
Python 3.12.0 (main, Oct  2 2023, 00:00:00)
>>> 2 + 3
5
>>> "hello".upper()
'HELLO'
>>> x = 10
>>> x * 2
20
```

The `>>>` prompt is where you type. Results are printed immediately after each expression.

**What the REPL is good for:**

- Testing small snippets of code quickly.
- Exploring how a function or method works.
- Checking syntax or behavior without creating a file.
- Quick arithmetic or string manipulation.

**What the REPL is not good for:**

- Writing anything longer than a few lines. There's no easy way to edit or save your work.
- Running scripts. For that, you save your code in a `.py` file and run it with `python script.py`.

Type `exit()` or press `Ctrl+D` (`Ctrl+Z` on Windows) to leave the REPL.

---

## IPython

**IPython** is an enhanced REPL that adds features the default Python shell lacks:

- Tab completion for variable names, methods, and file paths.
- Syntax highlighting.
- Built-in magic commands like `%timeit` (benchmark a line of code) and `%run` (execute a script).
- Better error messages with more context.
- Command history that persists across sessions.

Install it with `pip install ipython` and launch it by typing `ipython` in your terminal. If you use Jupyter, IPython is already installed — Jupyter is built on top of it.

---

## Jupyter Notebooks

A **Jupyter notebook** is an interactive document that combines code, output, and text in a single file. The file format is `.ipynb` (IPython Notebook).

A notebook is made up of **cells**. Each cell is either:

- **Code cell** — Contains Python code. Run it and the output appears directly below.
- **Markdown cell** — Contains formatted text, headers, lists, links, images. Used for documentation and explanation.

```python
# This would be in a code cell
import pandas as pd
df = pd.read_csv("sales.csv")
df.head()
```

The output of `df.head()` — a formatted table — renders right below the cell.

**Key characteristics:**

- **Execution order matters.** Cells can be run in any order, not just top to bottom. This is powerful but also a common source of confusion — if you run cells out of order, your variables may not be what you expect. A good habit is to periodically restart the kernel and run all cells from the top to verify everything works sequentially.
- **Kernel.** The notebook runs a Python process in the background called a **kernel**. All cells share the same kernel, meaning variables defined in one cell are available in every other cell.
- **Rich output.** Notebooks can render tables, charts (Matplotlib, Plotly), images, and even interactive widgets inline.

**Starting Jupyter:**

```bash
pip install jupyter
jupyter notebook
```

This opens a browser-based interface where you can create and manage notebooks.

**JupyterLab** is the newer, more full-featured interface that also runs in the browser. It supports multiple notebooks, a file browser, terminals, and extensions in a single window.

```bash
pip install jupyterlab
jupyter lab
```

---

## When to Use What

| Scenario | Tool |
|---|---|
| Quick one-off test or calculation | REPL |
| Exploring a library or API interactively | IPython or Jupyter |
| Data exploration and visualization | Jupyter notebook |
| Writing production code or scripts | `.py` files in an editor/IDE |
| Sharing analysis with narrative explanation | Jupyter notebook |

In data engineering, Jupyter notebooks are common during development and exploration — prototyping a transformation, inspecting data, or testing a query. Production pipelines are typically `.py` scripts or modules, not notebooks.
