---
name: spannercg-local
description: Build and update a local SQLite code graph for investigations of definitions, references, call paths, and impact, including Clojure and EDN.
---

# Local SpannerCG

Use the `__WRAPPER__` wrapper. The `spannercg-local` MCP server is optional.

## Prepare the index

Identify the target repository from the current directory and session context. If several repositories are plausible and context cannot identify one, ask which to use. A mixed-language repository qualifies when it contains supported source files.

When a repository is unindexed, run `index <absolute-path>` through the wrapper. For an existing index, use `status <absolute-path>` and run `sync <absolute-path>` when source files have changed. Rebuild with `index` if the index is incomplete, the extractor has been upgraded, or the `.clj-kondo` configuration or hooks have changed. Monitor an index already being built instead of starting a second build. Confirm successful indexing before using it.

## Explore

If the `spannercg_explore` MCP tool is available, pass the question or relevant symbols and the absolute target path as `projectPath`. Otherwise run the equivalent CLI command through the wrapper:

```bash
"__WRAPPER__" explore "question or symbols" --scope all -p /absolute/path/to/repo
```

Choose the scope according to the question:

- `all`: All supported languages, including EDN (default).
- `both`: Clojure-family source and EDN.
- `edn`: EDN only.
- `clj`: Clojure-family source only.

If the MCP tool fails, try the local CLI. If the index or wrapper fails, report the cause and use ordinary search and source reading. Keep queries local.

## Coverage

The extension supports `.clj`, `.cljs`, `.cljc`, `.cljn`, `.cljd`, and `.edn`. It also retains upstream language support, including TypeScript/JavaScript, Python, Go, Rust, Java, C/C++, C#, PHP, Ruby, Swift, Kotlin, Dart, Scala, Lua, R, and others. Use ordinary search for unsupported files.

ClojureNative and ClojureDart use clj-kondo's Clojure-compatible mode. Their native syntax and `.cljc` `:cljn` and `:cljd` branches are not fully supported. Interop with C/C++, Java, JavaScript, and Dart is not automatically connected. Inspect interop forms, external packages, macros, and dynamic calls in source as needed.

EDN qualified symbols yield candidate references. Namespaced keyword occurrences are related during exploration, and string references and schema-specific semantics are unsupported. Absence of a graph edge is insufficient evidence that a dependency is absent. Verify consequential conclusions against source files and cite paths and line numbers.

Review project-supplied analysis hooks before analyzing untrusted projects.
