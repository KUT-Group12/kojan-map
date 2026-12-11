# GitHub Actions Workflows

このディレクトリには、kojan-mapプロジェクトのCI/CDワークフローが含まれています。

## ワークフロー一覧

### 1. Lint (`lint.yml`)

**トリガー**: `main`または`develop`ブランチへのpush/PR

**ジョブ:**
- **backend-lint**: Go言語のコード品質チェック
  - golangci-lint
  - go vet
  - go fmt
- **frontend-lint**: TypeScriptのコード品質チェック
  - ESLint
  - Prettier

### 2. Test (`test.yml`)

**トリガー**: `main`または`develop`ブランチへのpush/PR

**ジョブ:**
- **backend-test**: Goのユニットテスト
  - `go test -v ./...`
  - カバレッジレポート生成
- **frontend-test**: TypeScriptのユニットテスト
  - `npm run test:run`

### 3. Deploy (`deploy.yml`)

**トリガー**: `main` への push または手動実行

1. Lint と Test を実行する
2. 検査したコミットを Render にデプロイし、起動を確認する
3. React と Pages Function を Cloudflare Pages に配信する
4. 公開ページと API の応答を確認する

配信先の登録、無料枠の設定、GitHub の認証情報は
[無料枠でのデモ公開](../../deploy/README.md) を参照してください。初期構築と
再同期は `bash deploy/demo/apply.sh` で実行し、GitHub Environment、Render Free
サービス、Secrets の登録から本番 workflow の完了確認まで自動化します。

### 4. Slack Notify (`slack-notify.yml`)

**トリガー**: 他のワークフローから呼び出し可能

**機能**: ビルド/デプロイ結果をSlackに通知

---

## ローカルでの事前確認

デプロイ前に必ずローカルで以下を実行してください：

```bash
# Backend
cd backend
gofmt -s -w .
go vet ./...
go test ./...

# Frontend
cd frontend
npm run lint
npm run format:check
npm run test:run
```

---

## トラブルシューティング

### デプロイが失敗する場合

- Lint や Test のログに失敗がある場合は、該当箇所を修正して検査を再実行します。
- Render が起動しない場合は、デプロイ ID から起動ログを開き、環境変数と TiDB の接続状況を確認します。
- Cloudflare への配信が失敗した場合は、Pages プロジェクト名、アカウント ID、API トークンの権限、公開 URL を確認します。
- 配信後に問題が見つかった場合は、Render と Cloudflare の配信履歴から同じリリースの組にロールバックします。

Cloudflare と Render の API トークン、転送用の秘密は GitHub Secrets に登録します。Pages の Production 環境変数と Secret は配信時に Cloudflare API 経由で同期します。
