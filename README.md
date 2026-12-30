# Pudd1e

<p align="center"><img src="docs/icon-light.png" width="160" alt="Pudd1e"></p>

iPhone / iPad 向けの MobileGestalt カスタマイズアプリです。脱獄せずに機能フラグを切り替え、通常は表示されない設定や機能を試すことができます。設定の適用、バックアップ、復元はすべて端末上だけで完結します。

最初の公開バージョンは **27** で、2027年1月1日の公開を予定しています。

画面は日本語、英語、中国語（簡体字）、スペイン語に対応し、システム言語にも合わせられます。ライト／ダークはシステム設定に自動で追従し、アイコンには SF Symbols を使用しています。アプリアイコンはライト／ダークとも背景が透過しています。

[English](README.en.md)

## 機能

| カテゴリ | 内容 |
| --- | --- |
| プリセット | 常時表示、Dynamic Island、Dynamic Island を常に描画、ホームバー、Liquid Glass 低電力、充電上限、Apple Intelligence 機能フラグ、機種偽装など。目的別のパックは一階層下にまとめています |
| キー編集 | プリセットの一番下から開けます。CacheExtra の全キーを検索（日本語名対応）・編集・追加・削除できます。値の種類は文字列・数値・ブール値から選んで変更できます。お気に入り登録にも対応しています |
| 個別設定 | ツールの「管理」から開けます。Gestalt の全項目を1つずつ切り替えられます。ブール値はトグル、文字列と数値は入力して編集できます。地域コードなどの排他的な項目は選択式です |
| 変更の確認 | 適用前に、どこを何から何に変えるか一覧で確認できます。各変更は個別に取り消せます |
| バックアップ | 設定を変更する前に自動でバックアップを作成します。手動でバックアップを作成・書き出し・復元することもできます。書き込み後の検証と変更履歴も記録します |
| リスプリング | アプリ単体で SpringBoard を再起動できます。設定の適用・復元の直後に案内が表示され、ホームとツールからも実行できます |
| ツール | ファイルブラウザ（読み取り専用）、アプリ一覧とキャッシュ整理、壁紙と PosterBoard（内容の確認、作成、保管、引き渡し）、デーモン無効化の選択書き出し、プロファイルと設定コード（1つの項目に統一。名前を付けて保存、JSON、文字列、青い粒子の写真のどれでも同じ設定を共有でき、画像・ファイル・文字列のどれを読み込んでもプロファイルか設定コードかを自動で判別して復元、カメラ撮影にも対応）、フィードバック、診断とログなど |
| 情報 | バージョン、ライセンス、対応 OS、製作者（プラネット・マンティス）を表示します |

Dynamic Island を常に描画する設定は、何も表示されていないときもDynamic Island自体を描画し続けるためのものです。反映にはリスプリングが必要です。

## 対応環境

- iOS / iPadOS **26.0 以降**
- IPA は `Pudd1e-<バージョン>.ipa` の1種類です
- Bundle ID は `com.poth0le.app` で、全バージョン共通です。同じ Apple ID で署名して上書きインストールすれば、App ID とアプリ内のデータは引き継がれます
- アクセス経路として選べるのは自動 / hotd0g / worse_query です。迷ったら自動のままにしてください
- MobileGestalt の読み書きは iOS 27.3 以降の経路に対応しています。利用できる機能は端末と OS により異なります
- 署名には使用可能な App Group が最低1つ必要です
- LiveContainer で使う場合（iOS 27.3 以降）は、未使用の追加 App Group が最低1つ必要です。ない場合は単体でインストールしてください

## インストール

IPA は [Pudd1e-releases](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases) で公開します。最初の公開バージョン 27 は 2027年1月1日の公開を予定しています。

1. IPA をダウンロードします
2. siboot、SideStore、AltStore などで署名してインストールします。PC は不要です
3. 起動したら、まず「バックアップ」タブで現在の状態を保存してください

アプリ拡張は入っていないため、App ID は1つで足ります。署名ツール側で Bundle ID を変更した場合や、別の Apple ID で署名した場合は、別の App ID として扱われます。

## 使い方

1. 「プリセット」、プリセットの一番下にある「キー編集」、またはツールの「管理」にある「個別設定」で変更したい項目を選びます。変更はすぐに書き込まれず、まず予約されます
2. 画面下の件数をタップすると、変更前と変更後の一覧を確認できます
3. 画面下の適用バーから適用します。変更前に自動でバックアップが作成されます
4. 適用後は案内からリスプリングしてください。反映されない場合は端末を再起動してください
5. 元に戻すときは、プリセットをオフにして適用するか、「バックアップ」タブから復元してください

個別設定は、設定画面で「危険なGestaltキーの編集を有効化」をオンにするまで編集できません。

## バージョン番号

最初の公開バージョンは 27 です。それ以降は公開日に合わせて `27.<月>.<その月の何回目の公開か>` と付けます。たとえば 2027年2月の3回目の公開は `27.2.3` です。試作品にはその後に `Beta 1`、`Beta 2` のように付けます（例：`27 Beta 2`、`27.2.3 Beta 4`）。

## アップデート

アプリは起動時（6時間に1回まで）と「情報」＞「ソフトウェアアップデート」で新しいバージョンを確認し、見つかればタブのバッジやホームの案内で知らせます。アップデート画面から IPA をダウンロードし、共有シートで署名ツールに渡して入れてください。iOS の仕様により、アプリ自身が IPA を直接インストールすることはできません。

## フィードバック

アプリ内の「フィードバック」から匿名で送信できます。入力して送信するだけで完結し、ウェブページは開きません。端末の識別子や MobileGestalt の内容は送信されません。

## 注意点

- 機能フラグを切り替えても、対応するハードウェアがない機能は動作しません。機種偽装は Face ID やカメラなどに影響することがあります
- LTPO に対応していない液晶モデルでは、パネル自体の更新頻度は下げられません。常時表示ではバックライトが点いたままのため、画面を消している状態より電池を使うことがあります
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
open Pudd1e.xcodeproj
```

## クレジット

- 製作者：プラネット・マンティス
- MobileGestalt へのアクセス層：[GestaltX](https://github.com/huami1314/GestaltX)（huamidev、GPL-3.0）を参考に組み込んでいます
- hotd0g：[lostfnm](https://github.com/lostfnm/hotd0g)、worse_query：forcequitOS / Taj C
- キー対応表：MGKeys / Nugget
- Dynamic Island を常に描画する設定のキー：Samae および Nugget（GPL-3.0）のカタログを参照しました
- リスプリング：NeoSpring（neonmodder123 の手法、skadz108 の Swift 実装、[rooootdev/neospring](https://github.com/rooootdev/neospring)）。[Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) および GestaltX の GPL-3.0 実装を適応しています
- UI パターン：[GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet)（MIT）、sk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に公式 API で実装
- 設定行コンポーネント：[rryam/ErabiKit](https://github.com/rryam/ErabiKit)（MIT）を適応
- アイコン寸法：sparrowcode/SettingsIconGenerator（MIT）の実測値を参考にし、シンボル名は Nirma/SFSymbol（MIT）と Rspoon3/SFSymbols（MIT）で確認
- 機能の比較調査：GestaltX、Erosion、WorkTweaks、Facet、ForceDuo、GoldenNugget Mobile、SideStore、AltLoad、Feather、LiveContainer を参照しました。各プロジェクトのライセンスとクレジットは各リポジトリをご確認ください

## ライセンス

[GNU GPL v3](LICENSE)

セキュリティ研究と教育目的に限ります。
