# 無料枠デプロイ

初期構築・再同期はリポジトリのルートで次を実行します。

```bash
bash deploy/demo/apply.sh
```

`.envrc` にある TiDB 接続値、Cloudflare Account ID、Pages-to-Render共有鍵、
および GitHub CLI の認証を使用します。足りない認証情報があれば、コマンドが
取得先URL、必要な権限、入力方法をその場で案内します。秘密値は入力中に表示せず、
チャットや Git に貼る必要はありません。非対話実行時は不足項目名だけを表示します。

Terraform は Render Free サービスと GitHub `demo` Environment・変数を管理します。
GitHub Secrets は state に保存せず、GitHub CLI から設定します。Cloudflare Pages
Production/Preview の Function 環境設定は、デプロイ時にCloudflare APIへ同期します。
既存 TiDB のDB・テーブルは作成し直しません。

TiDB の初期構築には `deploy/tidb/schema.sql` を使用します。旧版で初期化済みの
`kojanmap` に `session` があり、`sessions` がまだない場合は、DB 管理者が次を
一度実行します。セッションデータはテーブル名の変更後も保持されます。

```sql
RENAME TABLE kojanmap.`session` TO kojanmap.`sessions`;
```

Terraform state には DB/Render の実行時設定や秘密値が含まれます。state と plan は
ローカルに限定し、コミット・共有しないでください。

Google Auth Platform の同意画面 Branding、サポート連絡先、公開ステータスなどは
Google 側の設定です。サービス概要とプライバシーポリシーは以下で公開しています。

- https://kojan-map.pages.dev/about.html
- https://kojan-map.pages.dev/privacy.html
