# Pudd1e

<p align="center"><img src="docs/icon-light.png" width="160" alt="Pudd1e"></p>

iPhone / iPad 向けの MobileGestalt カスタマイズアプリです。脱獄せずに機能フラグを切り替え、通常は表示されない設定や機能を試すことができます。設定の適用、バックアップ、復元はすべて端末上だけで完結します。

画面は日本語、英語、中国語（簡体字）、スペイン語に対応し、システム言語にも合わせられます。

[English](README.en.md)

Liquid Glass は iOS 26 の公式 API によるシステム素材を使い、ライト／ダークはシステム設定に自動で追従します。アイコンには SF Symbols を使用しています。

## 機能

| カテゴリ | 内容 |
| --- | --- |
| プリセット | 常時表示の低更新モード、Dynamic Island、ホームバー、Liquid Glass 低電力、充電上限、Apple Intelligence 機能フラグ、機種偽装など。目的別のパックも用意しています |
| キー編集 | CacheExtra の全キーを検索（日本語名対応）・編集・追加・削除できます。お気に入り登録、変更の差分確認、プロファイルの保存と JSON での書き出し・読み込みにも対応しています |
| バックアップ | 適用前の自動バックアップに加え、手動でバックアップを作成・書き出し・復元できます。書き込み後の検証と変更履歴も記録します |
| リスプリング | アプリ単体で SpringBoard を再起動できます。設定の適用・復元の直後に案内が表示され、ホームとツールからも実行できます |
| AIによるご案内 | やりたいことを自然な言葉で入力すると、該当するプリセット・キー・画面へ案内します。Pudd1e専用アシスタントとして案内します。既定は内蔵SLM（Qwen2.5-1.5B-Instruct、初回に約1.1GBをダウンロード後は通信なし・無料）で、個人のアカウントには接続しません |
| IPA導入 | IPA をファイル／URL から保管し、Bundle ID・バージョン・拡張機能・署名プロファイルを確認できます。AltStore／SideStore 形式のソースも読み込めます。インストールは共有シートや URL スキームで専用ツールへ引き渡します |
| App IDと署名 | 消費した App ID の記録と次に空く目安、このアプリの署名期限と再署名リマインド、プロファイル（.mobileprovision）の確認、ペアリングファイルの保管ができます |
| ツール | ファイルブラウザ（読み取り専用）、アプリ一覧とキャッシュ整理、デバイス情報、バッテリーと温度、画面更新の実測、リフレッシュレート情報、壁紙・アイコン画像メーカー、PosterBoard パックの保管と確認、デーモン一覧と無効化の選択書き出し、診断とログなど |

## 対応環境

- iOS / iPadOS 26.0 以降
- MobileGestalt の読み書きは iOS 27.3 以降の経路に対応しています。利用できる機能は端末と OS により異なります
- 署名には使用可能な App Group が最低1つ必要です
- LiveContainer で使う場合（iOS 27.3 以降）は、未使用の追加 App Group が最低1つ必要です。ない場合は単体でインストールしてください

## インストール

最新版の IPA は [Pudd1e-releases](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases) で公開しています。

1. IPA をダウンロードします
2. SideStore、AltStore、Feather、LiveContainer などで署名してインストールします。PC は不要です
3. 起動したら、まず「ツール」＞「バックアップ」で現在の状態を保存してください

Bundle ID は全バージョン共通で `com.poth0le.app` に固定し、アプリ拡張機能も含んでいないため、署名に必要な App ID はこの1つだけです。同じ Apple ID で署名して上書きインストールすれば、アップデートのたびに新しい App ID を消費せず、アプリ内のデータも引き継がれます。署名ツール側で Bundle ID を変更した場合や、別の Apple ID で署名した場合は、別の App ID として扱われます。

## 使い方

1. 「プリセット」または「キー編集」で変更したい項目を選びます。変更はすぐに書き込まれず、まず予約されます
2. 画面下の適用バーから適用します。適用前に自動でバックアップが作成されます
3. 適用後は案内からリスプリングしてください。反映されない場合は端末を再起動してください
4. 元に戻すときは、プリセットをオフにして適用するか、「ツール」＞「バックアップ」から復元してください

## アップデート

アプリは起動時（6時間に1回まで）と「情報」＞「ソフトウェアアップデート」で新しいバージョンを確認し、見つかればタブのバッジやホームの案内で知らせます。アップデート画面から IPA をダウンロードし、共有シートで署名ツールに渡して入れてください。iOS の仕様により、アプリ自身が IPA を直接インストールすることはできません。

## 注意点

- 機能フラグを切り替えても、対応するハードウェアがない機能は動作しません。機種偽装は Face ID やカメラなどに影響することがあります
- LTPO に対応していない液晶モデルでは、パネル自体のリフレッシュレートは下げられません。「常時表示の低更新モード」で減らせるのはロック画面の描画更新だけです。バックライトは点いたままのため、画面を消している状態より電池を使うことがあります
- Pudd1e 自体は Apple ID での署名、端末とのペアリング、直接インストール、再署名はできません。署名とインストールには AltLoad、SideStore、Feather、LiveContainer などの専用ツールが必要です
- デーモンの直接無効化と PosterBoard への直接適用はできません。ペアリングと専用転送を使う対応ツールへ、選択やパックを引き渡す形になります
- ゲストアプリをコンテナ内で実行する機能はありません
- 電池の最大容量やサイクル数は、脱獄していない環境では取得できません
- MobileGestalt の plist、ペアリングファイル、証明書には端末の識別子や秘密情報が含まれるため、外部に共有しないでください
- 自分が所有している端末でのみ使ってください。変更は自己責任です

## ビルド

[XcodeGen](https://github.com/yonaskolb/XcodeGen) でプロジェクトを生成してビルドします。

```sh
brew install xcodegen
xcodegen generate
open poth0le.xcodeproj
```

## クレジット

- 内蔵SLMのランタイム：llama.cpp（MIT License）、LlamaSwift（MIT License）
- 内蔵SLMのモデル：Qwen2.5-1.5B-Instruct（Qwenチーム、Apache License 2.0）。モデルファイルは初回利用時に公式配布元からダウンロードし、SHA-256で確認します

- MobileGestalt へのアクセス層：[GestaltX](https://github.com/huami1314/GestaltX)（huamidev、GPL-3.0）を参考に組み込んでいます
- hotd0g：[lostfnm](https://github.com/lostfnm/hotd0g)、worse_query：forcequitOS / Taj C
- キー対応表：MGKeys / Nugget
- リスプリング：NeoSpring（neonmodder123 の手法、skadz108 の Swift 実装、[rooootdev/neospring](https://github.com/rooootdev/neospring)）。[Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) および GestaltX の GPL-3.0 実装を適応しています
- UI パターン：[GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet)（MIT）、sk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に公式 API で実装
- 設定行コンポーネント：[rryam/ErabiKit](https://github.com/rryam/ErabiKit)（MIT）を適応
- アイコン寸法：sparrowcode/SettingsIconGenerator（MIT）の実測値を参考にし、シンボル名は Nirma/SFSymbol（MIT）と Rspoon3/SFSymbols（MIT）で確認
- 機能の比較調査：GestaltX、Erosion、WorkTweaks、Facet、ForceDuo、GoldenNugget Mobile、SideStore、AltLoad、Feather、LiveContainer を参照しました。各プロジェクトのライセンスとクレジットは各リポジトリをご確認ください

## ライセンス

[GNU GPL v3](LICENSE)

セキュリティ研究と教育目的に限ります。
