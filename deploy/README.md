# 無料枠でのデモ公開

Cloudflare Pages Free が React を配信し、Pages Functions が同じ公開 URL の `/api/*` を Render Free の Go API に転送します。データベースは TiDB Cloud Starter です。TiDB の支出上限は Terraform で 0 ドルに固定し、Render は支払い方法を登録していないワークスペースを使います。いずれのサービスも有料プランへの切り替えは不要です。

## 初回セットアップ

1. TiDB Cloud の管理用 API キーをシェル環境の `TIDBCLOUD_PUBLIC_KEY` と `TIDBCLOUD_PRIVATE_KEY` に読み込みます。`terraform -chdir=deploy/tidb init`、`terraform -chdir=deploy/tidb plan` でリソースと支出上限を確認し、`terraform -chdir=deploy/tidb apply` で作成します。Terraform の状態ファイルは安全な場所に保管します。
2. TiDB Cloud の接続情報で初期パスワードを設定し、認証付きの TLS 接続で新規 DB を初期化します。管理ログインと別に、`kojanmap` だけに読み書き権限を持つアプリ用ユーザーを作成します。

   ```bash
   mysql --host "$TIDB_HOST" --port "$TIDB_PORT" --user "$TIDB_ADMIN_USER" \
     --password --ssl-mode=VERIFY_IDENTITY --ssl-ca="$SYSTEM_CA_BUNDLE" \
     < deploy/tidb/schema.sql
   ```

   SQL に含まれる初期データはジャンルのみです。旧環境のデータ移行は不要です。
3. Cloudflare Pages プロジェクトを CLI で作成します。事前に Wrangler にログインするか、Pages の編集権限を持つ `CLOUDFLARE_API_TOKEN` とアカウント ID を環境変数に設定してください。

   ```bash
   cd frontend
   npx wrangler pages project create kojan-map --production-branch main
   ```

   公開 URL `https://kojan-map.pages.dev` を Google OAuth のウェブクライアントに承認済みの JavaScript 生成元として追加します。Google Auth Platform の Branding にはホームページ `https://kojan-map.pages.dev/about.html`、プライバシーポリシー `https://kojan-map.pages.dev/privacy.html` を登録します。プロジェクトは Git 連携ではなく、GitHub Actions から Wrangler で配信します。
4. `main` への最初の push 後、GitHub Actions が Pages プロジェクトを作成し、Production の環境変数と Secret を API で登録して配信します。Preview 配信を使う場合は Pages の Preview にも同じ設定を追加してください。

| 種別 | 名前 | 内容 |
| --- | --- | --- |
| 変数 | `API_ORIGIN` | Render サービスの HTTPS URL（例: `https://kojan-map-api.onrender.com`） |
| 変数 | `QUOTA_EXHAUSTED` | 無料枠上限時のみ `render` または `tidb` |
| 変数 | `VITE_GOOGLE_CLIENT_ID` | GitHub `demo` 環境に設定した Google OAuth クライアント ID |
| Secret | `API_ORIGIN_KEY` | Render 側に登録する転送用のランダムな秘密 |

5. Render の無料ワークスペースにリポジトリを接続します。Render CLI で `render blueprints validate render.yaml` を実行し、リポジトリの `render.yaml` が対象であることを確認して `render ea blueprints create` と `render ea blueprints approve` を使います。Render の `sync: false` 項目に TiDB のアプリ用認証情報、Google クライアント ID、公開 URL、Pages と同じ転送用の秘密を設定します。公開 URL は `FRONTEND_URL` と `ALLOWED_ORIGINS` の両方に使います。
6. GitHub の `demo` 環境に下記の値を登録します。トークンは GitHub Secrets に保存します。

| 種別 | 名前 | 内容 |
| --- | --- | --- |
| 変数 | `CLOUDFLARE_ACCOUNT_ID` | Pages プロジェクトを所有するアカウント ID |
| 変数 | `PUBLIC_URL` | `https://kojan-map.pages.dev` |
| 変数 | `RENDER_SERVICE_ID` | Render サービス ID |
| 変数 | `RENDER_API_ORIGIN` | Render サービスの HTTPS URL |
| 変数 | `GOOGLE_CLIENT_ID` | Render に設定したものと同じ Google ウェブクライアント ID |
| 変数 | `HOSTING_QUOTA_EXHAUSTED` | 通常は未設定。無料枠上限時のみ `render` または `tidb` |
| Secret | `CLOUDFLARE_API_TOKEN` | Pages プロジェクトの読み書き権限を持つトークン |
| Secret | `RENDER_API_KEY` | 対象サービスのデプロイを起動・確認できる API キー |
| Secret | `API_ORIGIN_KEY` | Render の転送用 Secret と同じ値 |

`main` に反映後、GitHub Actions は既存の Lint と Test を実行します。成功時だけ、検査したコミットの Go API を Render に配信し、Render の状態が `live` になった後で React と Pages Function を Cloudflare Pages に配信します。最後に、公開ページと TiDB からジャンルを取得する API を HTTPS で検査します。初回は公開 URL から実アカウントでログインし、投稿や画像を確認します。

## 無料枠の上限

- Cloudflare が API に HTTP 429 を返した場合、ブラウザに、ログインやデータ取得など実行できなかった操作を表示します。
- Render または TiDB の上限到達を配信先で確認した場合は、GitHub `demo` 環境の `HOSTING_QUOTA_EXHAUSTED` と Pages Production の `QUOTA_EXHAUSTED` をどちらも `render` または `tidb` に設定して、`main` のデプロイを手動実行します。静的ページの配信を続け、API が対象サービスへ転送される前に無料枠の案内を返します。利用再開後は GitHub 変数を削除し、Pages 変数を削除または空にして再配信します。
- Render の休止からの復帰や、原因を判別できない上流障害には、一時的にサービスに接続できない旨を表示します。

Cloudflare Pages の環境変数と Secret は、GitHub Actions が Cloudflare API を通じて Production に登録します。Cloudflare と Render の API トークン、および `API_ORIGIN_KEY` は GitHub Secrets に登録します。
