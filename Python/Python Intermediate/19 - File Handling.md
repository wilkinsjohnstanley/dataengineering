# File Handling: open() and close()

Python's built-in `open()` function is how you read from and write to files. File handling is fundamental to data engineering — reading CSVs, writing logs, processing text files, and working with configuration files all rely on it.

---

## Opening a File

```python
f = open("data.txt", "r")
```

`open()` takes a file path and a **mode** string:

| Mode | Description |
|---|---|
| `"r"` | Read (default). File must exist. |
| `"w"` | Write. Creates the file or truncates it if it exists. |
| `"a"` | Append. Creates the file or adds to the end if it exists. |
| `"x"` | Exclusive creation. Fails if the file already exists. |
| `"b"` | Binary mode. Combine with other modes: `"rb"`, `"wb"`. |
| `"t"` | Text mode (default). Combine with other modes: `"rt"`, `"wt"`. |
| `"+"` | Read and write: `"r+"`, `"w+"`. |

Common combinations:

```python
open("data.txt", "r")       # read text (default)
open("data.txt", "w")       # write text (overwrites existing content)
open("data.txt", "a")       # append text
open("image.png", "rb")     # read binary
open("output.bin", "wb")    # write binary
```

---

## The `with` Statement (Context Manager)

Always use `with` when working with files. It guarantees the file is closed when the block exits, even if an exception occurs:

```python
with open("data.txt", "r") as f:
    content = f.read()
# f is automatically closed here
```

Without `with`, you're responsible for closing the file manually:

```python
f = open("data.txt", "r")
try:
    content = f.read()
finally:
    f.close()
```

The `with` version is shorter, cleaner, and less error-prone. There's rarely a reason to manage file closing manually.

---

## Reading Files

### Read the entire file as a string

```python
with open("data.txt") as f:
    content = f.read()
```

Be careful with large files — `read()` loads the entire file into memory.

### Read all lines into a list

```python
with open("data.txt") as f:
    lines = f.readlines()       # ['line 1\n', 'line 2\n', 'line 3\n']
```

Each line includes the trailing newline character. Strip it if needed:

```python
lines = [line.strip() for line in f.readlines()]
```

### Read one line at a time

```python
with open("data.txt") as f:
    first_line = f.readline()   # reads one line
    second_line = f.readline()  # reads the next line
```

### Iterate line by line (memory-efficient)

```python
with open("data.txt") as f:
    for line in f:
        process(line.strip())
```

This is the preferred approach for large files. It reads one line at a time without loading the entire file into memory.

---

## Writing Files

### Write a string

```python
with open("output.txt", "w") as f:
    f.write("Hello, world!\n")
    f.write("Second line\n")
```

`write()` does not add a newline — you must include `\n` yourself.

### Write multiple lines

```python
lines = ["line 1\n", "line 2\n", "line 3\n"]
with open("output.txt", "w") as f:
    f.writelines(lines)
```

`writelines()` doesn't add newlines either — include them in the strings.

### Using print() to write to a file

```python
with open("output.txt", "w") as f:
    print("Hello, world!", file=f)
    print("Second line", file=f)
```

`print()` adds a newline by default, which can be more convenient than `write()`.

---

## Appending to Files

```python
with open("log.txt", "a") as f:
    f.write("New log entry\n")
```

Append mode (`"a"`) adds to the end of the file without erasing existing content.

---

## File Encoding

Text files use an encoding to convert bytes to characters. Python defaults to your system's encoding, but you should specify **UTF-8** explicitly for consistency:

```python
with open("data.txt", "r", encoding="utf-8") as f:
    content = f.read()

with open("output.txt", "w", encoding="utf-8") as f:
    f.write("café\n")
```

Failing to specify encoding can cause issues when moving code between systems (Windows defaults to a different encoding than Linux/macOS).

---

## Working with File Paths

Use `pathlib` for cross-platform path handling:

```python
from pathlib import Path

path = Path("data") / "files" / "report.txt"

# Check existence
path.exists()
path.is_file()
path.is_dir()

# Read/write shortcuts
content = path.read_text(encoding="utf-8")
path.write_text("new content", encoding="utf-8")

# List files in a directory
for file in Path("data").glob("*.csv"):
    print(file.name)
```

---

## Common Patterns

**Read a CSV manually** (for learning — use `csv` module or `pandas` in practice):

```python
with open("data.csv", encoding="utf-8") as f:
    header = f.readline().strip().split(",")
    for line in f:
        values = line.strip().split(",")
        record = dict(zip(header, values))
        process(record)
```

**Copy a file:**

```python
with open("source.txt", "r") as src, open("dest.txt", "w") as dst:
    for line in src:
        dst.write(line)
```

Note the `with` statement can open multiple files on one line.

**Check if a file exists before reading:**

```python
from pathlib import Path

if Path("config.txt").exists():
    with open("config.txt") as f:
        config = f.read()
else:
    config = default_config
```
