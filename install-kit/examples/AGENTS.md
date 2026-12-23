# Local code investigation with SpannerCG

SpannerCG creates a local SQLite graph of source definitions and their relationships. It helps find source locations, callers, callees, references, and the potential impact of changes without repeatedly scanning the entire repository.

For code navigation, architecture questions, investigations of a named file or symbol, or impact analysis in a supported repository, first load the `spannercg-local` skill and follow its workflow. Identify the target repository, prepare the index even when `.spannercg/` does not exist, synchronize it when source files have changed, and use the wrapper’s `explore` command or the optional MCP tool `spannercg_explore` for the investigation. Use ordinary source reading to verify the graph results and fill gaps. This applies to mixed-language repositories as well.

Supported source languages include Clojure-family files (`.clj`, `.cljs`, `.cljc`, `.cljn`, `.cljd`) and EDN (`.edn`), TypeScript, JavaScript, ArkTS, Python, Go, Rust, Java, C#, VB.NET, PHP, Ruby, C, C++, CUDA, Metal, Objective-C, Swift, Kotlin, Scala, Dart, Lua, Luau, R, Nix, Erlang, CFML, COBOL, Solidity, Terraform/OpenTofu, Svelte, Vue, Astro, Liquid, and Pascal/Delphi. Use ordinary search and reading for unsupported files.

If the skill or wrapper is unavailable or indexing fails, report the cause and use ordinary search and source reading. For consequential conclusions, verify the relevant source and provide file paths and line numbers.
