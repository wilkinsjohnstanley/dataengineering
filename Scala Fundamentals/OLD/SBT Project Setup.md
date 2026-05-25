# SBT Project Setup

**SBT** (Simple Build Tool, sometimes "Scala Build Tool") is the standard build tool for Scala projects. It handles compilation, dependency management, testing, and packaging — similar to Maven or Gradle in the Java world, but designed specifically for Scala.

---

## Standard Project Structure

An SBT project follows a conventional directory layout:

```
my-project/
├── build.sbt                  # Build definition
├── project/
│   ├── build.properties       # SBT version
│   └── plugins.sbt            # SBT plugins (optional)
└── src/
    ├── main/
    │   ├── scala/             # Application source code
    │   └── resources/         # Config files, data files
    └── test/
        ├── scala/             # Test source code
        └── resources/         # Test data files
```

This structure mirrors Maven's conventions. Source code goes under `src/main/scala/`, tests go under `src/test/scala/`, and SBT knows where to find everything without extra configuration.

---

## build.sbt

The `build.sbt` file is the heart of the project configuration. A basic example:

```scala
name := "my-spark-project"
version := "0.1.0"
scalaVersion := "2.12.18"

libraryDependencies ++= Seq(
  "org.apache.spark" %% "spark-core" % "3.5.0",
  "org.apache.spark" %% "spark-sql"  % "3.5.0",
  "org.scalatest"    %% "scalatest"  % "3.2.17" % Test
)
```

**Key settings:**

- **`name`** — The project name. Used in artifact names when packaging.
- **`version`** — The project version.
- **`scalaVersion`** — Which Scala compiler to use. This must be compatible with your dependencies (Spark 3.x requires Scala 2.12 or 2.13).
- **`libraryDependencies`** — External libraries the project needs.

---

## Dependency Syntax

SBT dependency declarations have a specific format:

```scala
"groupId" %% "artifactId" % "version"
```

- **`%%`** (double percent) — Appends the Scala version to the artifact name automatically. This is important because Scala libraries are published separately for each Scala version (`spark-core_2.12`, `spark-core_2.13`, etc.).
- **`%`** (single percent) — Uses the artifact name as-is. Used for Java libraries that aren't Scala-version-specific.

```scala
libraryDependencies ++= Seq(
  "org.apache.spark" %% "spark-core" % "3.5.0",   // Scala library — uses %%
  "mysql"             % "mysql-connector-java" % "8.0.33"  // Java library — uses %
)
```

**Test scope:** Adding `% Test` limits a dependency to the test classpath:

```scala
"org.scalatest" %% "scalatest" % "3.2.17" % Test
```

---

## project/build.properties

This file pins the SBT version:

```
sbt.version=1.9.7
```

Always include this file. It ensures everyone building the project uses the same SBT version, avoiding subtle build differences.

---

## Common SBT Commands

Run these from the terminal in the project root:

| Command | What It Does |
|---|---|
| `sbt compile` | Compiles all source code |
| `sbt run` | Compiles and runs the main class |
| `sbt test` | Runs all tests |
| `sbt clean` | Deletes compiled output (`target/` directory) |
| `sbt package` | Packages the project into a JAR |
| `sbt assembly` | Creates a fat JAR with all dependencies (requires sbt-assembly plugin) |
| `sbt console` | Opens a Scala REPL with project dependencies on the classpath |
| `sbt reload` | Reloads the build definition after changing `build.sbt` |

**Interactive mode:** Running `sbt` without a command drops into an interactive shell where you can type commands without the `sbt` prefix. This is faster for repeated commands since the JVM stays warm.

---

## The sbt-assembly Plugin

For Spark jobs, we often need a **fat JAR** (also called an uber JAR) that bundles the project code with all its dependencies into a single file. The `sbt-assembly` plugin handles this.

Add to `project/plugins.sbt`:

```scala
addSbtPlugin("com.eed3si9n" % "sbt-assembly" % "2.1.3")
```

Then in `build.sbt`, configure it to avoid conflicts with Spark's own JARs:

```scala
assembly / assemblyMergeStrategy := {
  case PathList("META-INF", _*) => MergeStrategy.discard
  case _                        => MergeStrategy.first
}

// Mark Spark as "provided" so it's not bundled (the cluster already has it)
libraryDependencies ++= Seq(
  "org.apache.spark" %% "spark-core" % "3.5.0" % "provided",
  "org.apache.spark" %% "spark-sql"  % "3.5.0" % "provided"
)
```

Running `sbt assembly` then produces a JAR in `target/scala-2.12/` that can be submitted to a Spark cluster with `spark-submit`.

---

## A Complete Example build.sbt for Spark

```scala
name := "sales-pipeline"
version := "1.0.0"
scalaVersion := "2.12.18"

libraryDependencies ++= Seq(
  "org.apache.spark" %% "spark-core" % "3.5.0" % "provided",
  "org.apache.spark" %% "spark-sql"  % "3.5.0" % "provided",
  "org.scalatest"    %% "scalatest"  % "3.2.17" % Test
)

assembly / assemblyMergeStrategy := {
  case PathList("META-INF", _*) => MergeStrategy.discard
  case _                        => MergeStrategy.first
}
```

This gives us a project that compiles against Spark (for development and testing) but doesn't bundle Spark into the fat JAR (since the cluster provides it). The `scalatest` dependency is only available during testing.

---

## Creating a New Project Quickly

The fastest way to start a new project is to create the directory structure manually:

```bash
mkdir -p my-project/src/main/scala
mkdir -p my-project/src/test/scala
mkdir -p my-project/project
echo 'sbt.version=1.9.7' > my-project/project/build.properties
```

Then create the `build.sbt` file and start writing code under `src/main/scala/`. SBT doesn't require a project generator — the structure is simple enough to set up by hand.
