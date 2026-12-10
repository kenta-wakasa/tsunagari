# つながり手帳

SwiftUIで作った、iPhone向けのローカル保存型の人脈・関係性メモアプリです。

## できること

- 名前、会社、肩書き、電話、メール、場所の記録
- 顔写真と名刺画像の端末内保存
- 名刺撮影画像の端末内OCRによる自動入力
- 自由なタグ付け
- エピソード・メモの記録
- 検索、タグ絞り込み、関係性の可視化
- JSONバックアップ／復元
- iPhoneの連絡先への直接登録（Contacts API）

## ローカル保存について

人物データと画像はアプリのApplication Support配下にJSONとして保存され、外部サーバーへ送信されません。iCloud同期も行いません。

プロフィールの「iPhoneの連絡先に追加」から、Contacts API経由で端末の連絡先に登録できます。初回のみiOSの連絡先アクセス許可が必要です。

## 起動

1. `TsunagariTecho.xcodeproj`をXcodeで開く
2. Signing & Capabilitiesで自分の開発チームを選択
3. iPhoneを接続して実機を選択
4. Run（⌘R）

## TestFlight自動アップロード

`scripts/upload_testflight.sh`でArchive、IPA書き出し、App Store ConnectへのUploadまで自動実行できます。AppleのAPIキーは環境変数で渡し、リポジトリには保存しません。

```bash
export DEVELOPMENT_TEAM="あなたのTeam ID"
export ASC_KEY_ID="App Store Connect API Key ID"
export ASC_ISSUER_ID="Issuer ID"
export ASC_KEY_PATH="/安全な場所/AuthKey_XXXXXX.p8"
zsh scripts/upload_testflight.sh
```

## GitHub Actions

`.github/workflows/testflight.yml` uploads automatically on pushes to `main` and can also be run from the Actions tab. Add these GitHub Actions secrets:

- `DEVELOPMENT_TEAM`: Apple Developer Team ID
- `BUILD_CERTIFICATE_BASE64`: base64 of the Apple Distribution `.p12`
- `P12_PASSWORD`: password used when exporting the `.p12`
- `KEYCHAIN_PASSWORD`: a temporary password for the CI keychain
- `PROVISIONING_PROFILE_BASE64`: base64 of the App Store distribution provisioning profile
- `PROVISIONING_PROFILE_NAME`: the provisioning profile name
- `ASC_KEY_ID`: App Store Connect API key ID
- `ASC_ISSUER_ID`: App Store Connect issuer ID
- `ASC_KEY_BASE64`: base64 of the App Store Connect `.p8` key

The workflow sets `ITSAppUsesNonExemptEncryption` to `false` for export compliance. Certificates, profiles, API keys, and passwords are never committed to the repository.

今回作成したAPIキーの設定例は `scripts/testflight.env.example` にあります。`.p8`秘密鍵はApp Store Connectから一度だけダウンロードできるため、Macの安全な場所に保存してください。

`index.html` / `app.js` / `styles.css` は先に作成したブラウザ試作版として残しています。iPhoneアプリとして使う場合は、`TsunagariTecho.xcodeproj`を使用してください。
