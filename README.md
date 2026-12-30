# Pudd1e

<p align="center"><img src="docs/icon-light.png" width="160" alt="Pudd1e"></p>

iPhone / iPad 向けの MobileGestalt カスタマイズアプリです。脱獄せずに機能フラグを切り替え、通常は表示されない設定や機能を試すことができます。設定の適用、バックアップ、復元はすべて端末上だけで完結します。

画面は日本語、英語、中国語（簡体字）、スペイン語に対応し、システム言語にも合わせられます。

[English](README.en.md)

IPA は2種類あります。現行版（iOS 26 以降）は Liquid Glass の公式 API によるシステム素材を使い、旧OS版（iOS 16〜25）はその OS のシステム素材で同じ画面・同じ項目の並びを表示します。ライト／ダークはどちらもシステム設定に自動で追従し、アイコンには SF Symbols を使用しています。

## 機能

| カテゴリ | 内容 |
| --- | --- |
| プリセット | 常時表示の低更新モード、Dynamic Island、ホームバー、Liquid Glass 低電力、充電上限、Apple Intelligence 機能フラグ、機種偽装など。目的別のパックも用意しています |
| キー編集 | CacheExtra の全キーを検索（日本語名対応）・編集・追加・削除できます。お気に入り登録、変更の差分確認、プロファイルの保存と JSON での書き出し・読み込みにも対応しています |
| バックアップ | 適用前の自動バックアップに加え、手動でバックアップを作成・書き出し・復元できます。書き込み後の検証と変更履歴も記録します |
| リスプリング | アプリ単体で SpringBoard を再起動できます。設定の適用・復元の直後に案内が表示され、ホームとツールからも実行できます |
| ツール | ファイルブラウザ（読み取り専用）、アプリ一覧とキャッシュ整理、バッテリーと温度、画面更新の実測、リフレッシュレート情報、壁紙、PosterBoard パックの保管と確認、デーモン無効化の選択書き出し、設定コード（青い粒子の配置で保存・読み込み、カメラ撮影にも対応）、Dynamic Island 常時表示（Live Activity）、フィードバック、診断とログなど |

## 対応環境

| IPA | 対応 OS | 備考 |
| --- | --- | --- |
| `Pudd1e-<バージョン>.ipa`（現行版） | iOS / iPadOS 26.0 以降 | Liquid Glass、タブバーの下部アクセサリ |
| `Pudd1e-<バージョン>-legacy.ipa`（旧OS版） | iOS / iPadOS 16.0〜25.x | 同じタブ・項目の並び。適用バーは画面下部に表示 |

- どちらの IPA も Bundle ID は `com.poth0le.app` で共通です。OS を上げて現行版に乗り換えても、同じ Apple ID で署名すれば App ID とアプリ内のデータは引き継がれます
- 使えない項目は消えずにグレーで表示され、理由が添えられます。たとえば Liquid Glass 低電力は iOS 26 以降、Apple Intelligence 系は iOS 18.1 以降、Dynamic Island 常時表示は iOS 16.2 以降で使えます。アクセス経路も、選択中の経路がその OS で使えない場合は関連する項目がグレーになります（「診断と設定」または設定画面で自動に戻せます）
- アクセス経路として選べるのは自動 / hotd0g / worse_query です。bad_query、SparseRestore、BookRestore、MacDirtyCow、KFD は対応 OS の目安とともにグレーで表示されますが、このアプリでは使えません。選んだ経路が使えない場合に、別の経路へ勝手に切り替えることはありません
- MobileGestalt の読み書きは iOS 27.3 以降の経路に対応しています。利用できる機能は端末と OS により異なります
- 署名には使用可能な App Group が最低1つ必要です
- LiveContainer で使う場合（iOS 27.3 以降）は、未使用の追加 App Group が最低1つ必要です。ない場合は単体でインストールしてください

## インストール

IPA は [Pudd1e-releases](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases) で公開しています。

1. 端末の OS に合う IPA をダウンロードします（iOS 26 以降は現行版、iOS 16〜25 は `-legacy` の旧OS版）
2. siboot、SideStore、AltStore などで署名してインストールします。PC は不要です
3. 起動したら、まず「バックアップ」タブで現在の状態を保存してください

Dynamic Island 常時表示のためのウィジェット拡張が入っています。拡張を残して入れるには、次のどちらかでインストールしてください。

- **siboot**：a-Shell で `siboot update` を実行して最新版にしてから、インストール画面で IPA を選んでインストールします。最新版は署名時に拡張の ID も本体に合わせて書き換えます。古い版では「does not match required prefix」というエラーで止まることがあります
- **SideStore / AltStore**：IPA を選んだあと、拡張の扱いを聞かれたら「Keep App Extensions (Use Main Profile)」を選びます。「Remove App Extensions」を選ぶと入りますが、Dynamic Island 常時表示は使えません

LiveContainer 内では拡張機能が動かないため、Dynamic Island 常時表示は表示されません。Bundle ID は全バージョン共通で `com.poth0le.app` に固定しています。同じ Apple ID で署名して上書きインストールすれば、アップデートのたびに新しい App ID を消費せず、アプリ内のデータも引き継がれます。署名ツール側で Bundle ID を変更した場合や、別の Apple ID で署名した場合は、別の App ID として扱われます。

## 使い方

1. 「プリセット」または「キー編集」で変更したい項目を選びます。変更はすぐに書き込まれず、まず予約されます
2. 画面下の適用バーから適用します。適用前に自動でバックアップが作成されます
3. 適用後は案内からリスプリングしてください。反映されない場合は端末を再起動してください
4. 元に戻すときは、プリセットをオフにして適用するか、「バックアップ」タブから復元してください

## アップデート

アプリは起動時（6時間に1回まで）と「情報」＞「ソフトウェアアップデート」で新しいバージョンを確認し、見つかればタブのバッジやホームの案内で知らせます。アップデート画面から IPA をダウンロードし、共有シートで署名ツールに渡して入れてください。ダウンロードされるのはインストール中の IPA と同じ種類（現行版／旧OS版）だけです。iOS の仕様により、アプリ自身が IPA を直接インストールすることはできません。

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
open Pudd1e.xcodeproj
```

## クレジット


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
