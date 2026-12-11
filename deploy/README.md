# 無料枠デプロイの IaC

Render と GitHub の環境設定は Terraform で管理し、Cloudflare Pages の
設定はデプロイ時に Cloudflare API で同期します。ダッシュボードでの
Render サービス作成、GitHub Environment の作成、環境変数・Secrets の
登録は不要です。

## 初期構築・再同期

```bash
bash deploy/demo/apply.sh
```

このスクリプトは、除外済みの `.envrc` を読み込み、認証情報の値を表示せずに
検査します。その後 Terraform の plan を表示して apply の承認を求め、
Render Free サービスと GitHub `demo` Environment を作成・同期します。
GitHub Secrets は Terraform state に残さず `gh` から登録し、本番デプロイ
workflow を実行して完了まで待ちます。workflow は検査済みのコミットを
Render に配信し、Cloudflare Pages の Production/Preview 設定を同期して
フロントエンドを配信、公開 API を検査します。

### ローカルに必要な値

既存の `.envrc` にある TiDB 接続値、`CLOUDFLARE_ACCOUNT_ID`、
`API_ORIGIN_KEY` はそのまま使います。以下は `.envrc` に必要です。

| 名前 | 内容 |
| --- | --- |
| `CLOUDFLARE_API_TOKEN` | 有効な Cloudflare Pages Edit API token |
| `GOOGLE_CLIENT_ID` | Google OAuth Web client ID。未設定なら、Pages Production 設定から取得を試みる |
| `RENDER_API_KEY` | Render API key |
| `RENDER_OWNER_ID` | 任意。API key が Render workspace を1つだけ参照できる場合は自動検出 |

現在のローカル設定では Cloudflare token は無効（API が 401/403）、Google
client ID と Render API key は未登録です。対話端末でスクリプトを実行すると、
Cloudflare token、Google client ID、Render API key を必要な場合だけ尋ねます。
token/key の入力は画面に表示されず、GitHub Secrets に直接登録します。
Render owner ID は API key から自動検出し、複数候補などの場合だけ尋ねます。
非対話実行では不足項目名だけを表示します。秘密値をチャットや Git に貼る必要は
ありません。

`gh auth login` は済んでおり、Terraform 実行前に GitHub CLI から認証 token を
取得します。Terraform apply は変更内容を表示して確認を求めます。

## 管理対象

- `deploy/demo/`: Render Free Go サービス、サービス環境変数、GitHub `demo`
  Environment、`main` ブランチだけを許可するデプロイポリシー、Actions 変数。
- `deploy/demo/apply.sh`: Cloudflare/Render/API の Secrets を GitHub Environment
  に登録し、デプロイを起動して結果を待機。
- `deploy/cloudflare-pages-deploy.sh`: Pages プロジェクトの作成と Production/
  Preview の Function 変数・Secret 同期。Pages の Secret は Terraform state に
  保存せず、毎回 Cloudflare API で反映します。
- `deploy/tidb/`: 既存 TiDB Cloud の別 Terraform stack。今回のセットアップでは
  DB やテーブルを作り直しません。

Terraform state には Render と DB の実行時設定・秘密値が含まれます。state は
ローカルに限定し、Git 除外と restrictive なファイル権限で保護します。
`deploy/demo/*.tfstate*` や plan ファイルを commit・共有しないでください。

## Google OAuth

公開ページは以下です。

- サービス概要: `https://kojan-map.pages.dev/about.html`
- プライバシーポリシー: `https://kojan-map.pages.dev/privacy.html`

Google client ID は Terraform から Render と GitHub に設定し、Pages には
デプロイ時に反映します。一方、Google Auth Platform の同意画面 Branding、
サポート連絡先、テストユーザー、Google 側の審査・確認は、この構成から
公式にサポートされた API で変更できないため Google 側の設定として残ります。

## 無料枠上限時

Render は `free` plan、TiDB は既存の Terraform 設定で月額支出上限 $0 のままです。
上限を確認した場合は、`TF_VAR_hosting_quota_exhausted=render` または
`TF_VAR_hosting_quota_exhausted=tidb` を設定して `bash deploy/demo/apply.sh` を
実行してください。Terraform が GitHub 変数を更新し、デプロイ時に同じ値を
Pages に同期します。復旧後はその環境変数を unset して再実行します。
