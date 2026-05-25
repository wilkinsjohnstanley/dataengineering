# PyPI and pip

Python's standard library is extensive, but most real-world projects also rely on third-party packages. **PyPI** is where those packages live, and **pip** is the tool you use to install them.

---

## PyPI — The Python Package Index

**PyPI** (pronounced "pie-pee-eye") is the official repository of third-party Python packages. It hosts over 500,000 packages covering everything from web frameworks to data processing to machine learning.

When you run `pip install something`, pip downloads the package from PyPI by default.

Browse packages at [pypi.org](https://pypi.org).

---

## pip — The Package Installer

**pip** comes bundled with Python (3.4+). It installs, upgrades, and removes packages.

### Installing packages

```bash
pip install requests                # install latest version
pip install requests==2.31.0        # install a specific version
pip install "requests>=2.28,<3.0"   # install within a version range
pip install requests pandas flask   # install multiple packages
```

### Upgrading packages

```bash
pip install --upgrade requests      # upgrade to latest
pip install -U requests             # shorthand
```

### Uninstalling packages

```bash
pip uninstall requests
```

### Listing installed packages

```bash
pip list                            # all installed packages
pip list --outdated                 # packages with newer versions available
pip show requests                   # details about a specific package
```

---

## Requirements Files

A **requirements file** lists all the packages a project depends on. This is how you make your project's dependencies reproducible — anyone can install the same versions you used.

Create one by freezing your current environment:

```bash
pip freeze > requirements.txt
```

This produces a file like:

```
requests==2.31.0
pandas==2.1.4
flask==3.0.0
```

Install from a requirements file:

```bash
pip install -r requirements.txt
```

**Best practice:** Pin exact versions in `requirements.txt` for deployable applications. This prevents unexpected breakage from upstream updates. For libraries, use version ranges to allow flexibility.

---

## Virtual Environments

Installing packages globally (system-wide) causes problems when different projects need different versions of the same package. **Virtual environments** solve this by giving each project its own isolated set of packages.

### Creating and using a virtual environment

```bash
# Create a virtual environment named 'venv'
python -m venv venv

# Activate it
# On Windows:
venv\Scripts\activate
# On macOS/Linux:
source venv/bin/activate

# Your prompt changes to show the active environment:
(venv) $ pip install requests       # installs only in this environment

# Deactivate when done
deactivate
```

### Why it matters

Without virtual environments:

- Project A needs `requests==2.28` and Project B needs `requests==2.31` — they conflict.
- Installing a package for one project might break another.
- You can't cleanly reproduce your dependencies.

With virtual environments, each project is isolated. The standard workflow is:

1. Create a virtual environment for the project.
2. Activate it.
3. Install dependencies with `pip install -r requirements.txt`.
4. Work on the project.
5. Deactivate when switching to another project.

---

## Common Packages for Data Engineering

| Package | Purpose |
|---|---|
| `pandas` | Data manipulation and analysis |
| `numpy` | Numerical computing, arrays |
| `requests` | HTTP requests (API calls) |
| `pyspark` | Python interface for Apache Spark |
| `sqlalchemy` | SQL toolkit and ORM |
| `psycopg2` | PostgreSQL adapter |
| `pymysql` | MySQL adapter |
| `boto3` | AWS SDK for Python |
| `pyarrow` | Apache Arrow, Parquet file support |
| `pytest` | Testing framework |
| `black` | Code formatter |
| `pylint` | Code linter |

---

## pip vs. conda

You may encounter **conda**, another package manager commonly used in data science:

- **pip** installs Python packages from PyPI. It's the standard tool for Python development.
- **conda** installs packages from Anaconda repositories. It can manage non-Python dependencies (C libraries, R packages) and Python versions. Common in data science environments.

They can coexist but mixing them carelessly can cause conflicts. In data engineering, pip with virtual environments is the standard approach. conda is more common in data science and ML environments where complex native dependencies (like CUDA or MKL) are involved.

---

## pyproject.toml

Modern Python projects use `pyproject.toml` as their configuration file (replacing the older `setup.py` and `setup.cfg`). If you're building a package rather than just a script, this is where you define your project metadata and dependencies:

```toml
[project]
name = "my-package"
version = "1.0.0"
dependencies = [
    "requests>=2.28",
    "pandas>=2.0",
]

[project.optional-dependencies]
dev = [
    "pytest",
    "pylint",
]
```

Install a project with its dependencies using:

```bash
pip install .                       # install the package
pip install ".[dev]"                # install with dev dependencies
pip install -e .                    # install in editable/development mode
```
