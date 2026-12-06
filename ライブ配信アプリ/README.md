# ライブ配信アプリ

ゲーム通話（`game-match`）の API / LiveKit / 認証を流用した、別クライアントのライブ配信 Flutter アプリです。

## パスについて

実体の Flutter プロジェクトは ASCII パス `live_app/` に置いています。

**理由:** リポジトリ直下の案内フォルダ名は依頼どおり `ライブ配信アプリ/` ですが、Flutter / Gradle / 一部ツールチェーンは非 ASCII パスで失敗しやすいため、ビルド・実行対象は `live_app/` に分離しました。

```
ライブ配信アプリ/
  README.md          ← このファイル
  live_app/          ← Flutter アプリ本体（pubspec / android / ios / lib）
```

## 起動

```bash
export PATH="/path/to/flutter/bin:$PATH"
cd ライブ配信アプリ/live_app
flutter pub get

# ローカル API
flutter run --dart-define=API_BASE=http://127.0.0.1:8787

# 本番 Worker（既定値と同じ）
flutter run --dart-define=API_BASE=https://game-match-api.0v09979.workers.dev
```

Android エミュレータからホストのローカル API へ: `API_BASE=http://10.0.2.2:8787`

## 画面（最小）

1. 年齢ゲート（18+）
2. ログイン / 登録（既存 `/auth/*`）
3. 配信一覧 + 「配信する」
4. 配信ルーム（カメラ・マイク・チャット / リアクション）
5. 視聴ルーム（映像・チャット / リアクション）

詳細は `/cursor/stores/.../docs/live-app.md`（プロジェクト docs）およびリポジトリ外メモを参照。API 追加分はルート `README.md` / `api/DEPLOY.md` にも記載。
