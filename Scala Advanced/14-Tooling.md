# Tooling

A productive Scala project leans on a handful of tools — a build tool, an IDE, a formatter, and a linter — that work together to manage dependencies, structure multi-module codebases, enforce style, and surface errors quickly. We've used some of these casually; this is a closer look at what they do and when each one matters.

---

## SBT in Depth

**SBT** (the Scala Build Tool) is the standard build tool for Scala projects. It manages dependencies, compiles code, runs tests, and packages artifacts. The configuration lives in `build.sbt`:

```scala
name         := "my-project"
version      := "0.1.0"
scalaVersion := "2.13.12"

libraryDependencies ++= Seq(
  "org.apache.spark" %% "spark-sql" % "3.5.0",
  "org.scalatest"    %% "scalatest" % "3.2.18" % Test
)
```

A few things to notice:

- **`%%`** vs `%`. `%%` automatically appends the Scala binary version (`_2.13`) to the artifact name, so we don't have to hardcode `spark-sql_2.13`. `%` doesn't — used for plain Java dependencies.
- **`% Test`** restricts the dependency to the test classpath. Compile-only or runtime-only scopes exist similarly.
- The `:=` and `++=` operators are SBT setting operators — `:=` replaces, `++=` appends to a sequence.

### Multi-Module Projects

Larger projects split into multiple modules — for example, `core`, `api`, and `cli` — each with its own dependencies and source tree, all built together:

```scala
lazy val core = project.in(file("core"))
  .settings(libraryDependencies += "..." )

lazy val api = project.in(file("api"))
  .dependsOn(core)
  .settings(libraryDependencies += "..." )

lazy val cli = project.in(file("cli"))
  .dependsOn(core, api)
```

Modules can depend on each other (`dependsOn`) and can have separate scalaVersions, dependencies, and build settings. SBT keeps the dependency graph straight and rebuilds only what changed.

### Plugins and Custom Tasks

SBT plugins extend the build with new capabilities. They're declared in `project/plugins.sbt`:

```scala
addSbtPlugin("com.github.sbt" % "sbt-native-packager" % "1.9.16")
addSbtPlugin("org.scalameta"  % "sbt-scalafmt"        % "2.5.2")
```

Common ones: `sbt-assembly` (build a fat JAR with dependencies), `sbt-native-packager` (build distributables), `sbt-scoverage` (test coverage), `sbt-scalafmt` (formatting integration).

Custom tasks are just `TaskKey` definitions in `build.sbt`:

```scala
lazy val printVersion = taskKey[Unit]("print the project version")
printVersion := { println(version.value) }
```

In the SBT shell, `printVersion` runs the task. We can wire tasks together — make `compile` depend on `printVersion`, define hooks before/after `test`, and so on.

The SBT shell itself (`sbt` with no arguments) is interactive — `compile`, `test`, `~test` (auto-rerun on file change), `console` (REPL with project classpath loaded), `clean`, and many more commands are available. Triggered execution (`~`) is one of the highest-leverage workflow features — keep `~test` running while editing and tests run on every save.

---

## Cross-Compilation

Scala major versions aren't binary-compatible. A library compiled for Scala 2.12 won't load in a 2.13 project. To support multiple Scala versions, we **cross-compile** — build the same code against each supported version, producing separate artifacts.

In SBT, we declare:

```scala
crossScalaVersions := Seq("2.12.18", "2.13.12", "3.3.1")
scalaVersion       := "2.13.12"
```

Then `+test` (with the leading `+`) runs the task across all listed versions, and `+publish` produces artifacts for each. SBT manages the per-version build directories so they don't collide.

For library authors, cross-compilation is essential. For application authors, we usually pick one Scala version and stick with it — apps don't need to be cross-published the way libraries do.

---

## Publishing Libraries

Open-source Scala libraries are typically published to **Sonatype**, which feeds into Maven Central — the default repository for JVM dependencies. Publishing involves:

- An **artifact coordinate** like `groupId %% artifactId % version` (e.g., `org.apache.spark %% spark-sql % 3.5.0`).
- A **PGP signature** on the artifacts (Sonatype requires this).
- An account on Sonatype with rights to the chosen `groupId` (typically a reverse-DNS name we control).

The SBT `sbt-sonatype` plugin handles most of the mechanics — staging, signing, releasing. The first-time setup (account, signing key, group ownership verification) is the friction point; subsequent releases are mostly `sbt +publishSigned sonatypeBundleRelease`.

For internal libraries inside an organization, we usually publish to a private repository (Artifactory, Nexus, or AWS CodeArtifact) instead of Maven Central, with appropriate `publishTo` configuration in `build.sbt`.

---

## IntelliJ IDEA

**IntelliJ IDEA** with the Scala plugin is the most full-featured Scala IDE. JetBrains develops the Scala plugin in cooperation with the Scala team, and it has the deepest support for the language: refactoring, navigation, type information, implicit hints, debugger, build integration with SBT.

The main alternative is **VSCode + Metals**. Metals is a Scala language server built on the standard LSP protocol; it works in VSCode, Vim, Emacs, and other LSP-aware editors. It's lighter than IntelliJ and increasingly competitive on features, but IntelliJ still tends to win on raw refactoring power and on understanding tricky implicit-heavy code.

A few IntelliJ-specific features worth knowing:

- **Implicit hints** (toggleable in the editor) show which implicits are being inserted at each call site. Indispensable for understanding implicit-heavy code.
- **Type-on-hover** and **Show type info** (`Ctrl+Shift+P`) reveal inferred types — useful when reading code that omits annotations.
- **Compiler errors stream in real time** via the in-process compiler, often before we save the file.
- **SBT shell integration** lets us run SBT commands without leaving the editor.

The choice between IntelliJ and VSCode + Metals is largely personal preference. Teams often standardize on one for shared configuration (run configurations, code style, etc.), but the same code works either way.

---

## Scalafmt and Scalafix

**Scalafmt** is the standard Scala code formatter — analogous to `prettier` for JavaScript or `black` for Python. Configuration lives in `.scalafmt.conf`:

```hocon
version = "3.7.17"
runner.dialect = scala213
maxColumn = 100
align.preset = some
```

Run with `sbt scalafmtAll` (formats everything) or `sbt scalafmtCheckAll` (CI-friendly check that fails if anything is unformatted). Most teams add the format check to CI and run formatting on save in their editor; that combination eliminates style debates.

**Scalafix** is a refactoring and linting tool. It applies rules — built-in or custom — to detect or rewrite code. Common uses:

- **Linting rules** that catch unused imports, dead code, suspicious patterns.
- **Migration rules** that automatically rewrite Scala 2 code to Scala 3, or update API usages when a library introduces breaking changes.
- **Custom rules** for organization-specific conventions (e.g., "always use `LoggerFactory` from this package").

Scalafmt is about formatting (whitespace, alignment, line breaks). Scalafix is about semantics (renaming, refactoring, deprecating). Most projects use both: Scalafmt to keep style uniform, Scalafix to enforce more substantive rules.

The combined toolchain — SBT, IntelliJ or Metals, Scalafmt, Scalafix, plus CI integration — is the standard production setup. It takes some up-front configuration but pays back quickly: builds are reproducible, code is consistently formatted, errors surface fast, and contributions from new team members go through the same checks as everyone else's.
