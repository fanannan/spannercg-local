# SpannerCG Local

[English](README.md)

**Codex や Claude Code などのコーディングエージェントで、Clojure 系・EDN を含むコードベースをローカルのコードグラフから探索できます。Cloud サービスや MCP の登録は不要です。**

SpannerCG Local は [SpannerCG](https://github.com/cloudspannerecosystem/spannercg) を Linux 上でローカル利用するための独立した拡張キットです。SpannerCG の優れたコードグラフ機能を活かしながらも、本来の Google Cloud Spanner を使わず、SQLite でローカル完結するようにしました。リポジトリ内の定義と関係を索引化し、コーディングエージェントが関連ソースとともに呼び出し元・参照・変更の影響範囲を調査できます。

- **ファイルをまたぐ関係を探す。** 関数がどこから呼ばれ、何を呼び出し、変更するとどこに影響しそうかを、リポジトリ全体の検索を繰り返さずに調べられます。
- **Clojure と EDN を一緒に探索する。** EDN の設定に書かれたハンドラから Clojure の定義を探したり、定義を参照する EDN を逆に探したりできます。名前空間付きキーワードの出現箇所も探索できます。
- **索引と探索をローカルで完結させる。** 実行環境はネットワーク名前空間を分離し、SQLite を使用します。インストール時にはネットワークへのアクセスが必要です。
- **スキルでも MCP でも利用できる。** [スキル](install-kit/examples/SKILL.jp.md) を導入して CLI から使う方法（MCP 登録不要）と、[MCP サーバー](#mcp-登録任意) を登録してツールを直接呼び出す方法があります。どちらも同じコードグラフを利用します。

## 追加した機能

clj-kondo を利用して `.clj`、`.cljs`、`.cljc`、`.cljn`、`.cljd`、`.edn` を索引化し、双方向の参照探索と `all`、`both`、`edn`、`clj` の探索範囲指定を追加しました。SpannerCG 本来の解析器、グラフ処理、SQLite ストレージ、MCP サーバーも利用できます。方言固有の構文と相互運用に関する制約は[制約・注意事項](#制約注意事項)を参照してください。

インストーラーは上流ソースを取得し、[同梱の差分](install-kit/spannercg-local.patch)を検査・適用してビルドし、関連テストを実行します。上流本体の全ソースや依存物は同梱していません。

## インストール

### 必要なもの

- Linux、ユーザーおよびネットワーク名前空間が利用でき、PATH 上にある bubblewrap（`bwrap`）。
- Git、npm、Node.js 22.16.0 以上の 22.x 系、または Node.js 24 以上（`^22.16.0 || >=24`）。
- PATH 上の clj-kondo（バージョン 2025.02.20 で検証済み）。
- インストール時に GitHub と npm レジストリへアクセスできる環境、依存関係のビルドに必要なツール。

### インストールの実行

ルートの LICENSE を含めて本リポジトリ全体を clone またはダウンロードし、ルートディレクトリから、未作成の絶対パスを指定して実行します。

```bash
./install-kit/install.sh "$HOME/.local/share/spannercg-local"
```

インストーラーは PATH から clj-kondo と bubblewrap を検出して起動を確認し、bubblewrap のネットワーク分離を試したうえで、取得した上流コミットを `upstream-revision` に記録します。同梱の上流ライセンス原文と照合した後、`git apply --check` で差分を検査・適用し、依存導入、ビルド、Clojure と MCP の関連テストを実行します。失敗した場合は停止します。

既存のインストール先は上書きしません。途中で失敗した場合は原因を解消してアンインストーラーで途中の配置を片付けるか、別の未使用パスで再実行してください。Node.js、clj-kondo、bubblewrap の実行ファイルを移動した場合は、インストール先の `node-path`、`clj-kondo-path`、`bwrap-path` を新しい絶対パスに更新してください。

## 利用方法

ラッパーと対象リポジトリのパスを利用環境に合わせて指定します。

```bash
tool="$HOME/.local/share/spannercg-local/spannercg-local"
project=/absolute/path/to/repository

"$tool" index "$project"
"$tool" status "$project"
"$tool" explore handler --scope both -p "$project"
"$tool" query handler --json -p "$project"
"$tool" sync "$project"
```

ClojureおよびEDNについて、`explore` の探索対象を指定できます。

| モード | ファイル |
| --- | --- |
| `all`（既定） | EDN を含む全対応言語 |
| `both` | Clojure 系コードと EDN |
| `edn` | EDN のみ |
| `clj` | Clojure 系コードのみ |

MCP の `spannercg_explore` も同じ `scope` を受け取ります。関連するソース範囲とグラフ上の関係が取得できます。CLI の `query`、`callers`、`callees`、`impact`、`status` は JSON 出力にも対応します。

例えば、`app.clj` に `(ns app)` と `(defn handler [] :app/pool)` を別々の行に書き、`config.edn` に `{:handler app/handler :app/pool 10}` がある場合、`handler` の探索では次のような関係が取得できます。

```text
app/handler (config.edn:1) --references--> handler (app.clj:2)
:app/pool (app.clj:2) --same keyword occurrence--> config.edn:1
```

最初の行は参照候補、次の行は同じ名前空間付きキーワードの出現箇所を示します。

## Codex・Claude Code との連携

スキルは索引の準備・更新を行い、シェルから `explore` を実行できます。スキルなしで MCP のみを使う場合は、上記の `index` と `sync` で対象の索引を準備してから MCP ツールを呼び出してください。

### スキルとエージェント指示

[共通の指示例](install-kit/examples/AGENTS.jp.md) を Codex のグローバル `~/.codex/AGENTS.md` または Claude Code のグローバル `~/.claude/CLAUDE.md` に既存内容と矛盾しないよう追記します。これらはサンプルであり、インストーラーは既存の指示を自動変更しません。Codex 用は [install-kit/examples/SKILL.jp.md](install-kit/examples/SKILL.jp.md) を `~/.agents/skills/spannercg-local/SKILL.md`、Claude Code 用は `~/.claude/skills/spannercg-local/SKILL.md` にコピーし、各ファイルの `__WRAPPER__` を実際のラッパーの絶対パスに置き換えてください。既存の同名スキルを上書きする前に内容を確認してください。エージェントを再起動してスキルと指示を読み込ませます。MCP も登録した場合は利用可能なツールを確認します。

### MCP 登録（任意）

`USER` とインストール先は実際の環境に合わせて置き換えてください。Codex の `~/.codex/config.toml` に、実際の絶対パスへ変更した設定を追加します。既存の同名設定がある場合は重複させず内容を確認します。

```toml
[mcp_servers.spannercg-local]
command = "/home/USER/.local/share/spannercg-local/spannercg-local"
args = ["serve", "--mcp"]
```

Claude Code は、同じ絶対パスでユーザー設定に登録します。

```bash
claude mcp add --scope user spannercg-local -- /home/USER/.local/share/spannercg-local/spannercg-local serve --mcp
```

## 制約・注意事項

- 独立した拡張であり、実験的です。ClojureNative・ClojureDart は clj-kondo の Clojure 互換モードで解析します。方言固有の構文は十分に対応しておらず、`.cljc` の `:cljn`・`:cljd` 分岐や両方言から `.cljc` への参照は未対応です。
- C/C++、Java、JavaScript、Dart との相互運用の辺は自動接続されません。EDN の参照や共通キーワードは静的解析の候補であり、実行時の呼び出しを保証しません。文字列参照、用途別 EDN の意味解析、マクロや動的呼び出しにも制約があります。
- ラッパーは `bwrap --unshare-net` と `env -i` を用い、ネットワーク名前空間の分離、専用 HOME、更新チェック・デーモンの無効化を設定します。利用可能なローカル Unix ソケットやプロジェクト固有の解析フックまで隔離するものではありません。信頼できないプロジェクトの解析前にフックを確認してください。これらの制限はラッパーを経由した実行に適用されます。
- 索引は対象リポジトリごとに `.spannercg/` に保存されます。通常のソース変更には `sync` を使用し、clj-kondo の設定・フック変更時や解析器の更新時は `index` で再構築してください。
- インストーラーは上流のその時点のデフォルトブランチを取得します。上流の非互換な変更に対しては差分の修正が必要になる場合があります。

## アンインストール

エージェントを終了し、インストール先の絶対パスを指定します。

```bash
./install-kit/install.sh --uninstall "$HOME/.local/share/spannercg-local" --dry-run
./install-kit/install.sh --uninstall "$HOME/.local/share/spannercg-local"
```

新規インストール先に同梱される `uninstall.sh` も使用できます。

```bash
"$HOME/.local/share/spannercg-local/uninstall.sh" "$HOME/.local/share/spannercg-local"
```

削除対象が表示され、`yes` と入力した場合に実行します。非対話実行には `--yes` を指定します。インストール識別情報を確認し、無関係なファイルが存在する場合は停止します。新方式では途中で失敗したインストールも削除できます。以前の clone 方式で作成したインストールは、ラッパーと Git の取得元を照合して識別します。

削除対象は専用インストールディレクトリです。以下はアンインストーラーの対象外です。不要になった場合は利用者が手動で対処してください。

- **SQLite 索引** — 各索引化済みリポジトリ直下の `.spannercg/spannercg.db`（存在する場合は `-wal`、`-shm` も含む）。索引を今後使用しない場合は、他の SpannerCG 環境から使用されていないことを確認してから、該当するリポジトリの `.spannercg/` を手動で削除してください。
- **AGENTS.md / CLAUDE.md** — グローバルまたはプロジェクトの指示ファイルに手動で追記した SpannerCG 関連の記述を、不要になった場合に手動で削除してください。ほかの指示は保持してください。
- **MCP 登録・スキル** — Codex / Claude Code の該当する MCP 登録とスキルを手動で解除してください。
- **依存ツール** — Git、Node.js、npm、bubblewrap、clj-kondo は残ります。

配布キットと開発用ソースを併設した手動構築環境は対象外です。

## 著作権・上流との関係

[MIT ライセンス](LICENSE) を採用し、上流の著作権表示および[ライセンス原文](install-kit/UPSTREAM-LICENSE) を保持しています。上流は [cloudspannerecosystem/spannercg](https://github.com/cloudspannerecosystem/spannercg) であり、[CodeGraph](https://github.com/colbymchenry/codegraph) を起源としています。

[差分作成時のコミット](https://github.com/cloudspannerecosystem/spannercg/commit/b4f30132ff1c80596efc96154861bfd3c344b17d) と[そのライセンス](https://github.com/cloudspannerecosystem/spannercg/blob/b4f30132ff1c80596efc96154861bfd3c344b17d/LICENSE) を記録しています。インストール時は取得したコミットのライセンスを同梱原文とバイト単位で照合します。[現在の上流 LICENSE](https://github.com/cloudspannerecosystem/spannercg/blob/main/LICENSE) も参照してください。取得される依存物には、それぞれのライセンス条件が適用されます。

## 更新

既存のインストールは自動更新されません。新しいディレクトリへインストールして検証し、エージェント設定を新しいラッパーへ切り替えてください。上流ライセンスに変更があった場合や、差分が適用できない場合は、変更内容を確認し、ライセンス表示や差分を修正してから再実行します。

[English README](README.md)
