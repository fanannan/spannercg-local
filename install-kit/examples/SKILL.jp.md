---
name: spannercg-local
description: ローカル SQLite のコードグラフを作成・更新し、Clojure・EDN を含む定義、参照、呼び出し経路と影響範囲を調べる。
---

# ローカル SpannerCG

ラッパー `__WRAPPER__` を使用する。MCP サーバー `spannercg-local` の登録は任意である。

## 索引の準備

カレントディレクトリとセッション文脈から対象リポジトリを特定する。複数の候補から判断できない場合は確認する。対応言語のソースを含む混在リポジトリも対象とする。

未索引の場合はラッパーで `index <絶対パス>` を実行する。既存の索引は `status <絶対パス>` で確認し、ソース変更があれば `sync <絶対パス>` を実行する。索引が不完全な場合、解析器の更新後、または `.clj-kondo` の設定・フック変更後は `index` で再構築する。構築中なら二重起動せずに監視する。索引が正常に完成していることを確認してから利用する。

## 探索

MCP の `spannercg_explore` が利用できる場合は、質問や関連するシンボルと対象の絶対パスを `projectPath` として渡す。MCP が未登録の場合は、ラッパーを使って同等の CLI コマンドを実行する。

```bash
"__WRAPPER__" explore "質問またはシンボル" --scope all -p /absolute/path/to/repo
```

質問に応じて探索範囲を指定する。

- `all` — EDN を含む全対応言語（既定）。
- `both` — Clojure 系ソースと EDN。
- `edn` — EDN のみ。
- `clj` — Clojure 系ソースのみ。

MCP が失敗した場合はローカル CLI を試す。索引やラッパーが失敗した場合は原因を伝え、通常の検索と読解を使用する。問い合わせはローカルに限定する。

## 対応範囲

拡張対象は `.clj`、`.cljs`、`.cljc`、`.cljn`、`.cljd`、`.edn`。TypeScript・JavaScript、Python、Go、Rust、Java、C/C++、C#、PHP、Ruby、Swift、Kotlin、Dart、Scala、Lua、R などSpannerCGが本来持つ言語対応も保持する。対応外のファイルは通常の検索を使用する。

ClojureNative・ClojureDart は clj-kondo の Clojure 互換モードを使う。固有の構文や `.cljc` の `:cljn`・`:cljd` 分岐は完全には対応していない。C/C++、Java、JavaScript、Dart との相互運用は自動接続されない。必要に応じて相互運用の記述、外部パッケージ、マクロ、動的呼び出しをソースで確認する。

EDN の完全修飾シンボルは参照候補となり、名前空間付きキーワードの同名出現を探索時に関連付ける。文字列参照や用途別スキーマの意味解析には対応していない。グラフに辺が存在しないことだけで依存の不存在を判断しない。重要な結論はソースで確認し、パスと行番号を示す。

信頼できないプロジェクトの解析前には、プロジェクト固有の解析フックを確認する。
