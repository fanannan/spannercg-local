# SpannerCG によるローカルのコード調査

SpannerCG はソースコードの定義とその関係をローカルの SQLite に索引化するツールである。定義箇所、呼び出し元・呼び出し先、参照、変更時の影響範囲を、リポジトリ全体の検索を繰り返さずに調査できる。

対応言語を含むリポジトリのコード構造、指定ファイルやシンボルの内容、呼び出し経路、影響範囲などを調査する場合は、まず `spannercg-local` スキルを読み、その手順に従う。対象リポジトリを特定し、`.spannercg/` がなくても索引を作成し、ソース変更時には索引を更新する。その後、ラッパーの `explore` または任意登録のローカル MCP `spannercg_explore` で探索し、結果の確認や不足情報の調査には通常のソース読解を使う。複数言語の混在リポジトリも対象とする。

主な対応言語は Clojure 系（`.clj`、`.cljs`、`.cljc`、`.cljn`、`.cljd`）、EDN（`.edn`）、TypeScript、JavaScript、ArkTS、Python、Go、Rust、Java、C#、VB.NET、PHP、Ruby、C、C++、CUDA、Metal、Objective-C、Swift、Kotlin、Scala、Dart、Lua、Luau、R、Nix、Erlang、CFML、COBOL、Solidity、Terraform/OpenTofu、Svelte、Vue、Astro、Liquid、Pascal/Delphi。対応外のファイルは通常の検索と読解で調べる。

スキルやラッパーが利用できない場合や索引化に失敗した場合は、その原因を伝えて通常の検索と読解で調査する。重要な結論はソースを確認し、ファイルのパスと行番号を示す。
