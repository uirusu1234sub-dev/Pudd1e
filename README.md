# poth0le

iPhone / iPad 向けの MobileGestalt カスタマイズアプリです。脱獄せずに、端末の機能フラグを切り替えて、通常は使えない表示や機能を試すことができます。導入から設定の適用、バックアップ、復元まで、すべて端末上だけで完結します。

画面は日本語で、設定アプリのようなグループ化リストを基調にしています。Liquid Glass は iOS 26 の公式 API によるシステム素材を使い、ライト／ダークはシステムの設定に自動で追従します。設定項目とタブのアイコンには SF Symbols を使用しています。

## 機能

| カテゴリ | 内容 |
| --- | --- |
| プリセット | 常時表示の低更新モード、Dynamic Island、ホームバー、Liquid Glass 低電力、充電上限、Apple Intelligence 機能フラグなど40件。目的別のパック8種も用意しています |
| キー編集 | CacheExtra の全キーを検索（日本語名対応）・編集・追加・削除できます。お気に入り登録も可能です |
| プロファイル | 変更の組み合わせを保存し、JSON で書き出し・読み込みできます。端末の識別子キーは自動で除外されます |
| バックアップ | 適用前の自動バックアップに加え、手動でバックアップを作成・書き出しできます。書き込み後の検証、復元、変更履歴、差分確認にも対応しています |
| リスプリング | アプリ単体で SpringBoard を再起動できます。設定の適用・復元の直後に案内が表示され、ホームとツールからも実行できます |
| AIによるご案内 | 「どんなことをしたい？」と自然な言葉で入力すると、該当するプリセット・キー・画面へ案内します。Apple Foundation Models（オンデバイス、通信なし）を使用し、任意で OpenAI 互換のリモートAIも接続できます |
| ツール | ファイルブラウザ（読み取り専用）、アプリ一覧とキャッシュ整理、デバイス情報、バッテリーと温度のライブ表示、画面更新の実測、壁紙・アイコン画像メーカー、デーモン一覧、診断とログなど |
| IPA導入 | IPAをファイル／URLから保管し、Bundle ID・バージョン・拡張機能・署名プロファイルを確認できます。AltStore／SideStore形式のソースも読み込めます。インストールは共有シートやURLスキームで専用ツールへ引き渡します |
| App IDと署名 | 消費したApp IDの記録と次に空く目安、このアプリの署名期限と再署名リマインド、.mobileprovisionの確認、ペアリングファイルの保管ができます |
| その他 | デーモン無効化の選択書き出し、PosterBoardパック（.tendies／.batter）の保管と確認、リフレッシュレート情報、機種偽装（ProductType・機種名・サブタイプ）に対応しています |

## 対応環境と導入

- iOS / iPadOS 26.0 以降
- PCは不要です。IPA を SideStore / LiveContainer などで入れるだけで使えます
- 署名には使用可能な App Group が最低1つ必要です
- LiveContainer で使う場合（iOS 27.3 以降）は、未使用の追加 App Group が最低1つ必要です。ない場合は単体でインストールしてください
- 設定を適用したら、アプリ内の案内からリスプリングしてください。反映されない場合は端末を再起動してください
- 元に戻すときは、プリセットをオフにして適用するか、バックアップから復元してください

## 注意点

- LTPO に対応していない液晶モデルでは、パネル自体のリフレッシュレートは下げられません。「常時表示の低更新モード」で減らせるのはロック画面の描画更新だけです。バックライトは点いたままのため、画面を消している状態より電池を使うことがあります
- 機能フラグを切り替えても、対応するハードウェアがない機能は動作しません
- 電池の最大容量やサイクル数は、脱獄していない環境では取得できません
- MobileGestalt の plist には端末の識別子が含まれるため、外部に共有しないでください
- poth0le自体はApple IDでの署名、端末とのペアリング、直接インストール、再署名はできません。署名とインストールにはAltLoad、SideStore、Feather、LiveContainerなどの専用ツールが必要です
- デーモンの直接無効化とPosterBoardへの直接適用はできません。ペアリングと専用転送を使う対応ツールへ、選択やパックを引き渡す形になります
- ゲストアプリをコンテナ内で実行する機能はありません
- パネル自体のリフレッシュレートはハードウェアで決まります。液晶モデルでは60Hz固定で、ソフトウェアでは変更できません
- ペアリングファイルや証明書は秘密情報です。外部に共有しないでください
- 自分が所有している端末でのみ使ってください。変更は自己責任です

## アップデート

アプリは起動時（6時間に1回まで）と「情報＞ソフトウェアアップデート」で新しいバージョンを確認し、見つかればタブのバッジやホームの案内で知らせます。アップデート画面から IPA をダウンロードし、共有シートで SideStore / LiveContainer などに渡して入れてください。iOS の仕様により、アプリ自身が IPA を直接インストールすることはできません。

Bundle ID は全バージョン共通で `com.poth0le.app` に固定しています。アプリ拡張機能も含んでいないため、署名に必要な App ID はこの1つだけです。同じ Apple ID で署名して上書きインストールすれば、アップデートのたびに新しい App ID を消費することはありません。アプリ内のデータもそのまま引き継がれます。署名ツール側で Bundle ID を変更した場合や、別の Apple ID で署名した場合は、別の App ID として扱われます。

最新版の IPA は [poth0le-releases](https://github.com/uirusu1234sub-dev/poth0le-releases/releases) で公開しています。

## ビルド

[XcodeGen](https://github.com/yonaskolb/XcodeGen) でプロジェクトを生成してビルドします。

```sh
brew install xcodegen
xcodegen generate
open poth0le.xcodeproj
```

## クレジットとライセンス

MobileGestalt へのアクセス層は [GestaltX](https://github.com/huami1314/GestaltX)（huamidev）の実装を参考に組み込んでいます。hotd0g は [lostfnm](https://github.com/lostfnm/hotd0g)、worse_query は forcequitOS / Taj C、キー対応表は MGKeys / Nugget を参照しました。リスプリングは NeoSpring（neonmodder123 の手法、skadz108 の Swift 実装、[rooootdev/neospring](https://github.com/rooootdev/neospring)）を使用し、[Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) および GestaltX の GPL-3.0 実装を適応しています。UI パターンは [GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet)（MIT）と sk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に公式 API で実装し、設定行コンポーネントは [rryam/ErabiKit](https://github.com/rryam/ErabiKit)（MIT）を適応しています。機能の比較調査では GestaltX、Erosion、WorkTweaks、Facet、ForceDuo、GoldenNugget Mobile、SideStore、AltLoad、Feather、LiveContainer を参照しました（各プロジェクトのライセンスとクレジットは各リポジトリをご確認ください）。アイコンの寸法は sparrowcode/SettingsIconGenerator（MIT）の実測値を参考にし、シンボル名は Nirma/SFSymbol（MIT）と Rspoon3/SFSymbols（MIT）で確認しました。

ライセンス：[GNU GPL v3](LICENSE)

セキュリティ研究と教育目的に限ります。
