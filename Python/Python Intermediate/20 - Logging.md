# Logging

Python's built-in `logging` module provides a flexible way to emit log messages from your code. Unlike `print()`, logging gives you control over message severity, output destination, and formatting — all without changing the code that generates the messages.

---

## Why Not Just Use print()?

`print()` works fine for quick debugging, but it falls short in real applications:

- No severity levels. You can't distinguish a debug message from a critical error.
- No easy way to send output to a file, a remote service, or multiple destinations.
- No timestamps or context (which module, which function).
- Hard to turn off in production without removing the print statements.

`logging` solves all of these.

---

## Basic Usage

```python
import logging

logging.basicConfig(level=logging.INFO)

logging.debug("Detailed trace info")         # won't show (below INFO)
logging.info("Process started")              # shows
logging.warning("Disk space is low")         # shows
logging.error("Failed to connect")           # shows
logging.critical("System is shutting down")  # shows
```

Output:

```
INFO:root:Process started
WARNING:root:Disk space is low
ERROR:root:Failed to connect
CRITICAL:root:System is shutting down
```

---

## Log Levels

Each message has a severity level. The logger only processes messages at or above its configured level.

| Level | Numeric Value | Use for |
|---|---|---|
| `DEBUG` | 10 | Detailed diagnostic info during development |
| `INFO` | 20 | Confirmation that things are working as expected |
| `WARNING` | 30 | Something unexpected, but the program still works |
| `ERROR` | 40 | A failure — some functionality didn't work |
| `CRITICAL` | 50 | A serious failure — the program may not continue |

The default level is `WARNING`, which means `DEBUG` and `INFO` messages are suppressed unless you configure otherwise.

---

## Configuring with basicConfig

`basicConfig` is the simplest way to set up logging. Call it once, before any logging calls:

```python
import logging

logging.basicConfig(
    level=logging.DEBUG,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
    filename="app.log",        # write to a file instead of the console
    filemode="a",              # append (default) or "w" to overwrite
)

logging.info("Application started")
```

Output in `app.log`:

```
2026-03-24 10:30:00 - root - INFO - Application started
```

Common format fields:

| Field | Description |
|---|---|
| `%(asctime)s` | Timestamp |
| `%(name)s` | Logger name |
| `%(levelname)s` | Level (DEBUG, INFO, etc.) |
| `%(message)s` | The log message |
| `%(filename)s` | Source file name |
| `%(lineno)d` | Line number |
| `%(funcName)s` | Function name |

---

## Named Loggers

In real projects, each module gets its own logger. This lets you control logging granularity per module:

```python
import logging

logger = logging.getLogger(__name__)

def process_data(data):
    logger.info("Processing %d records", len(data))
    # ... processing logic ...
    logger.debug("Processing complete")
```

`__name__` gives the logger the module's name (e.g., `mypackage.utils`), so you can see where each message came from.

Logger names form a hierarchy using dots. `logging.getLogger("myapp.db")` is a child of `logging.getLogger("myapp")`. Child loggers pass messages up to their parents by default.

---

## Handlers

**Handlers** determine where log messages go. You can send messages to multiple destinations simultaneously:

```python
import logging

logger = logging.getLogger("myapp")
logger.setLevel(logging.DEBUG)

# Console handler — show INFO and above
console_handler = logging.StreamHandler()
console_handler.setLevel(logging.INFO)

# File handler — log everything (DEBUG and above)
file_handler = logging.FileHandler("debug.log")
file_handler.setLevel(logging.DEBUG)

# Formatter
formatter = logging.Formatter("%(asctime)s - %(levelname)s - %(message)s")
console_handler.setFormatter(formatter)
file_handler.setFormatter(formatter)

# Add handlers to logger
logger.addHandler(console_handler)
logger.addHandler(file_handler)

logger.debug("This goes to the file only")
logger.info("This goes to both console and file")
```

Common handler types:

- `StreamHandler` — Writes to console (stdout/stderr).
- `FileHandler` — Writes to a file.
- `RotatingFileHandler` — Writes to a file, rotates when it reaches a size limit.
- `TimedRotatingFileHandler` — Rotates log files based on time intervals.

---

## Logging Variables

Use the `%` style formatting in the logging call (not f-strings) — this defers string formatting until the message is actually emitted:

```python
# Preferred — formatting only happens if the message is logged
logger.info("Processing file: %s, rows: %d", filename, row_count)

# Works but less efficient — string is always formatted
logger.info(f"Processing file: {filename}, rows: {row_count}")
```

The difference is minor in most cases, but the `%` style is the convention in the logging module.

---

## Logging Exceptions

Use `logger.exception()` inside an `except` block to automatically include the traceback:

```python
try:
    result = process(data)
except Exception:
    logger.exception("Failed to process data")
    # Logs the message + full traceback at ERROR level
```

Alternatively, pass `exc_info=True` to any logging method:

```python
logger.error("Something failed", exc_info=True)
```

---

## Practical Configuration Pattern

A common setup for a small application:

```python
import logging

def setup_logging(level=logging.INFO):
    logging.basicConfig(
        level=level,
        format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S",
    )

# In your main entry point
if __name__ == "__main__":
    setup_logging()
    logger = logging.getLogger(__name__)
    logger.info("Starting application")
```

For larger projects, logging configuration is often stored in a dictionary or config file and loaded with `logging.config.dictConfig()`.
