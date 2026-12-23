# SpannerCG Local

[日本語](README.jp.md)

**Explore your codebase with coding agents such as Codex and Claude Code using a local code graph, including Clojure-family code and EDN. No cloud service or MCP registration is required.**

SpannerCG Local is an independent extension of [SpannerCG](https://github.com/cloudspannerecosystem/spannercg) for Linux. It retains SpannerCG’s powerful code graph capabilities while running entirely locally on SQLite, without Google Cloud Spanner. It indexes definitions and relationships in your repository, so a coding agent can investigate callers, references, and change impact together with the relevant source code.

- **Find relationships across files.** Trace how a function is used, what it calls, and what may be affected by a change, without repeatedly searching the entire repository.
- **Explore Clojure and EDN together.** Follow a handler reference in an EDN configuration to its Clojure definition, or find the EDN files that refer to a definition. Explore namespaced keyword occurrences across both.
- **Keep indexing and exploration local.** The runtime runs in a separate network namespace and uses SQLite. Installation requires network access.
- **Use a skill or MCP.** Install the [skill](install-kit/examples/SKILL.md) to call the local CLI with no MCP registration, or register the [MCP server](#optional-mcp-registration) for native tool calls. Both access the same code graph.

## What this project adds

The extension uses clj-kondo to index `.clj`, `.cljs`, `.cljc`, `.cljn`, `.cljd`, and `.edn` files. It adds bidirectional reference exploration and the `all`, `both`, `edn`, and `clj` scopes while retaining SpannerCG's existing parsers, graph engine, SQLite storage, and MCP server. See the [analysis limitations](#limitations-and-precautions) for dialect-specific and interop constraints.

The installer fetches upstream source, checks and applies the [included patch](install-kit/spannercg-local.patch), builds the result, and runs the relevant tests. The full upstream source and dependencies are not bundled.

## Installation

### Requirements

- Linux with working user and network namespaces, and bubblewrap (`bwrap`) on PATH.
- Git, npm, and Node.js 22.16.0 or later in the 22.x series, or Node.js 24 or later (`^22.16.0 || >=24`).
- `clj-kondo` on PATH (tested with version 2025.02.20).
- Access to GitHub and the npm registry during installation, plus the tools needed to build dependencies.

### Install

Clone or download the entire repository, including LICENSE. Run from its root, choosing an absolute installation directory that does not already exist:

```bash
./install-kit/install.sh "$HOME/.local/share/spannercg-local"
```

The installer discovers clj-kondo and bubblewrap on PATH, verifies that they can start, tests bubblewrap network isolation, records the fetched upstream commit in `upstream-revision`, compares its license with the bundled upstream license, checks the patch with `git apply --check`, applies it, installs dependencies, builds the application, and runs the relevant Clojure and MCP tests. It stops on failure.

The installer refuses an existing destination directory. For a failed installation, resolve the reported cause and use the uninstaller to clean up the partial installation, or retry with another unused path. If the Node.js, clj-kondo, or bubblewrap executable moves, update the installed `node-path`, `clj-kondo-path`, or `bwrap-path` file with its new absolute path.

## Usage

Set the wrapper and project paths to match your installation:

```bash
tool="$HOME/.local/share/spannercg-local/spannercg-local"
project=/absolute/path/to/repository

"$tool" index "$project"
"$tool" status "$project"
"$tool" explore handler --scope both -p "$project"
"$tool" query handler --json -p "$project"
"$tool" sync "$project"
```

For `explore`, the scope selects which files may participate in the investigation:

| Scope | Files |
| --- | --- |
| `all` (default) | All supported languages, including EDN |
| `both` | Clojure-family code and EDN |
| `edn` | EDN only |
| `clj` | Clojure-family code only |

The MCP tool `spannercg_explore` accepts the same `scope` values. It returns relevant source ranges and graph relationships. The CLI `query`, `callers`, `callees`, `impact`, and `status` also support JSON output.

For example, if `app.clj` contains `(ns app) (defn handler [] :app/pool)` and `config.edn` contains `{:handler app/handler :app/pool 10}`, an exploration of `handler` can include relationships like:

```text
app/handler (config.edn:1) --references--> handler (app.clj:2)
:app/pool (app.clj:2) --same keyword occurrence--> config.edn:1
```

The example assumes that the namespace and function are on separate lines. The first relationship is a candidate reference, and the second indicates a shared namespaced keyword.

## Use with Codex or Claude Code

The skill prepares and updates the index and can invoke `explore` directly through the shell. If using MCP without the skill, prepare the project index with the `index` and `sync` commands above before calling the MCP tool.

### Skill and agent instructions

The shared [agent instruction example](install-kit/examples/AGENTS.md) applies to both Codex and Claude Code. Append its contents to the appropriate global `~/.codex/AGENTS.md` or `~/.claude/CLAUDE.md` after checking existing instructions for conflicts. These are examples: the installer does **not** change existing instruction files automatically. For Codex, copy [install-kit/examples/SKILL.md](install-kit/examples/SKILL.md) to `~/.agents/skills/spannercg-local/SKILL.md`; for Claude Code, copy it to `~/.claude/skills/spannercg-local/SKILL.md`. Replace `__WRAPPER__` in each copy with the actual absolute wrapper path. Inspect any existing skill with the same name before overwriting it. Restart the agent to load the skill and instructions. If MCP is also registered, verify that its tools are available.

### Optional MCP registration

Replace `USER` and the installation path with your own values. Add the following to Codex's `~/.codex/config.toml`, replacing the example with the actual absolute path. If a server with this name already exists, inspect it instead of adding a duplicate.

```toml
[mcp_servers.spannercg-local]
command = "/home/USER/.local/share/spannercg-local/spannercg-local"
args = ["serve", "--mcp"]
```

Register the same absolute path in Claude Code's user configuration:

```bash
claude mcp add --scope user spannercg-local -- /home/USER/.local/share/spannercg-local/spannercg-local serve --mcp
```

## Limitations and precautions

- This is an independent extension, and ClojureNative and ClojureDart support is experimental. These dialects use clj-kondo’s Clojure-compatible mode. Their native syntax is not fully analyzed, the `:cljn` and `:cljd` branches of `.cljc` are not indexed, and calls from these dialects into `.cljc` are not resolved.
- Cross-language interop to C/C++, Java, JavaScript, and Dart is not automatically connected. EDN references and shared keywords are static-analysis candidates, not proof of runtime calls. String references, schema-specific EDN semantics, macros, and dynamic calls may be missing.
- The wrapper uses `bwrap --unshare-net` and `env -i`, a dedicated HOME, and disables update checks and the daemon. It does not isolate accessible local Unix sockets or prevent project-supplied analysis hooks from running. Review hooks before investigating untrusted projects. These restrictions apply to the wrapper entry point.
- The index is stored in each repository's `.spannercg/` directory. Rebuild it with `index` after changing clj-kondo configuration or hooks, or upgrading the extractor. Use `sync` for ordinary source changes.
- The installer follows upstream's current default branch. A future incompatible change may require updating the patch.

## Uninstallation

Stop the agent and specify the absolute installation path.

```bash
./install-kit/install.sh --uninstall "$HOME/.local/share/spannercg-local" --dry-run
./install-kit/install.sh --uninstall "$HOME/.local/share/spannercg-local"
```

New installations also include a standalone uninstaller.

```bash
"$HOME/.local/share/spannercg-local/uninstall.sh" "$HOME/.local/share/spannercg-local"
```

Review the displayed destination and type `yes` to proceed. Use `--yes` for non-interactive execution. The uninstaller verifies the installation identity and refuses directories containing unrelated top-level files. It can remove incomplete installations made by the new installer. Earlier clone-based installations are recognized by their wrapper and Git origin.

The dedicated installation directory is removed. The following items are outside the uninstaller's scope and require manual cleanup if no longer needed.

- **SQLite indexes** — `.spannercg/spannercg.db` at the root of each indexed repository, including any `-wal` and `-shm` files. If an index is no longer needed, confirm that no other SpannerCG installation uses it before manually removing the corresponding repository's `.spannercg/` directory.
- **AGENTS.md / CLAUDE.md** — Manually remove SpannerCG-related instructions that you added to global or project instruction files if they are no longer needed. Preserve unrelated instructions.
- **MCP registration and skills** — Manually remove the relevant Codex / Claude Code MCP registration and skills.
- **Prerequisite tools** — Git, Node.js, npm, bubblewrap, and clj-kondo remain installed.

Manually assembled development environments containing a distribution kit and source tree are outside the uninstaller's scope.

## Copyright and upstream

The project uses the [MIT License](LICENSE). It preserves the upstream copyright notices and the [original upstream license](install-kit/UPSTREAM-LICENSE). The upstream repository is [cloudspannerecosystem/spannercg](https://github.com/cloudspannerecosystem/spannercg), derived from [CodeGraph](https://github.com/colbymchenry/codegraph).

The [patch baseline](https://github.com/cloudspannerecosystem/spannercg/commit/b4f30132ff1c80596efc96154861bfd3c344b17d) and [its license](https://github.com/cloudspannerecosystem/spannercg/blob/b4f30132ff1c80596efc96154861bfd3c344b17d/LICENSE) identify the source used to prepare the patch. At installation, the fetched commit’s LICENSE is compared byte for byte with the bundled copy. See the [current upstream LICENSE](https://github.com/cloudspannerecosystem/spannercg/blob/main/LICENSE). Dependencies retrieved during installation retain their own license terms.

## Updates

Existing installations do not update automatically. Install into a new directory, verify it, and switch the agent configuration to the new wrapper. If the upstream license changes or the patch fails to apply, review the changes and update the distribution notices or patch before retrying.

[日本語の README](README.jp.md)
