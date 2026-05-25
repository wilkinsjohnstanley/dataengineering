# Interpreter vs. Compiler

Programming languages need a way to turn the code you write into instructions a computer can execute. The two fundamental approaches are **compilation** and **interpretation**. Python uses interpretation, but understanding both clarifies why Python behaves the way it does.

---

## Compiled Languages

A **compiler** translates your entire source code into machine code (or an intermediate form) *before* the program runs. The output is a standalone executable — a binary file that the operating system can run directly.

- You write code, compile it, then run the compiled output.
- Errors are caught at compile time, before execution begins.
- The compiled binary is typically fast because the translation work is already done.
- Examples: C, C++, Go, Rust.

```
source code → compiler → machine code (executable) → run
```

The tradeoff: you get speed at runtime, but you pay for it with a compile step. Every time you change the code, you recompile before you can test.

---

## Interpreted Languages

An **interpreter** reads and executes your source code line by line (or statement by statement) at runtime. There's no separate compilation step that produces a standalone binary.

- You write code and run it immediately.
- Errors are caught at runtime, when the interpreter hits the problematic line.
- Generally slower than compiled code because translation happens during execution.
- Examples: Python, Ruby, JavaScript.

```
source code → interpreter → execution (line by line)
```

The tradeoff: faster development cycle (no compile step), but slower execution.

---

## Where Python Actually Sits

Python is often called an interpreted language, and that's a reasonable shorthand, but the reality is slightly more nuanced. When you run a Python script, the **CPython** interpreter (the standard Python implementation) does two things:

1. **Compiles** your source code into **bytecode** — a lower-level, platform-independent set of instructions. This is not machine code; it's an intermediate representation. You'll sometimes see `.pyc` files in a `__pycache__` directory — that's cached bytecode.
2. **Interprets** the bytecode using the **Python Virtual Machine (PVM)**, which executes the bytecode instructions one at a time.

```
source code (.py) → bytecode (.pyc) → Python Virtual Machine → execution
```

So Python has a compilation step, but it compiles to bytecode (not machine code), and the bytecode is then interpreted. This is why Python is still categorized as an interpreted language — you never produce a standalone executable the way you would with C or Go.

---

## Why This Matters

- **No compile step in your workflow.** You write a `.py` file and run it. The bytecode compilation is automatic and invisible.
- **Runtime errors.** Since Python doesn't fully analyze your code before running it, many errors (typos in variable names, type mismatches, missing attributes) only surface when that specific line executes. A compiled language would catch some of these before the program ever starts.
- **Speed.** Python is slower than compiled languages for CPU-intensive tasks. This is the direct consequence of interpreting bytecode at runtime rather than running pre-compiled machine code. For most data engineering work, this is acceptable — the bottleneck is usually I/O (network, disk), not CPU.
- **Portability.** Python bytecode runs on any platform with a compatible Python interpreter. You don't compile separate binaries for Windows, Linux, and macOS.
