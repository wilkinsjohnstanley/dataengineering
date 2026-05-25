# Scala 2.13.18 Install Reference

Quick reference for installing Scala 2.13.18 and VSCode tooling. Instructor will walk through this in class.

## Windows

1. Go to: https://www.scala-lang.org/download/
2. Scroll to the bottom and find the **"Current releases"** section
3. Locate **2.13.18** in the list
4. Download the MSI installer
5. Run the installer and follow the prompts
6. Open a new terminal (Command Prompt or PowerShell) and verify:
   ```
   scala -version
   scalac -version
   ```

## macOS

Two options.

### Option A: Direct download (matches the Windows path)
1. Go to: https://www.scala-lang.org/download/
2. Scroll to **"Current releases"** and find **2.13.18**
3. Download the macOS package
4. Install and verify in Terminal:
   ```
   scala -version
   ```

### Option B: Coursier (CLI-based)
```bash
brew install coursier/formulas/coursier
cs setup
cs install scala:2.13.18 scalac:2.13.18
```

Then verify:
```bash
scala -version
```

If `which scala` shows an unexpected path (e.g. an old Homebrew Scala 3), restart your terminal or `source ~/.zshrc`.

## Java Requirement

Scala runs on the JVM. You need **JDK 17 or 21** (for Spark 4.x compatibility). Check with:
```
java -version
```

If you don't have it:
- **Windows:** install Temurin JDK 17 from https://adoptium.net/
- **macOS:** `brew install --cask temurin@17` or download from Adoptium

## VSCode + Metals Extension

1. Install VSCode if you don't have it: https://code.visualstudio.com/
2. Open VSCode
3. Open the Extensions panel (Ctrl+Shift+X / Cmd+Shift+X)
4. Search for **"Scala (Metals)"** by Scalameta
5. Click **Install**

When you open a Scala file or SBT project, Metals will prompt to import the build. Say yes.

## Verifying Everything Works

Create a file `Hello.scala`:
```scala
object Hello {
  def main(args: Array[String]): Unit = {
    println("Hello, Scala!")
  }
}
```

From the same folder:
```
scalac Hello.scala
scala Hello
```

Should print `Hello, Scala!`.