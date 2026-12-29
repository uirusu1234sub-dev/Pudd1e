# poth0le

道路の穴ぼこから、端末を掘り直す。

iPhone / iPad 向けの万能 MobileGestalt カスタマイズアプリです。プリセット40件（パック8種、常時表示の低更新モード、Dynamic Island、Liquid Glass 低電力、充電上限、Apple Intelligence 機能フラグなど）、CacheExtra の全キー編集、プロファイル、ファイルブラウザ、キャッシュ整理、画面更新の実測まで、すべて iPhone 上だけで完結します。UI は日本語で、設定アプリのようなグループ化リストを基調に、背景はシステムのまま余計な装飾を排したデザインです。Liquid Glass は iOS 26 の公式 API（タブバー・ツールバー・検索欄の自動採用、タブバー下部アクセサリの適用バー、`.glassEffect()` / `GlassEffectContainer`、`.glass` / `.glassProminent` ボタンスタイル、タブバー最小化・iPadサイドバー適応）による本物のシステム素材で、カスタムの疑似ガラスは使っていません。設定項目とタブのアイコンは、Apple の SF Symbols（iOS 27 のシステムシンボル）そのものを使用しています（アプリのアイコンパック画像や自作描画は使っていません）。シンボルは Liquid Glass の角丸四角の中に配置し、すべてのアイコンは同じ大きさで、中心が枠の中心に一致するよう計算しています。配置の寸法は sparrowcode/SettingsIconGenerator（MIT）の iOS 27.1 設定アプリ実測値（プレート28pt・グリフ約17.4pt）を参考にし、シンボル名は Nirma/SFSymbol（MIT、SF Symbols 27.3 収録）と Rspoon3/SFSymbols（MIT）で確認しました。ライト／ダークはシステムモードに自動で追従します。タブバーは純正の Liquid Glass タブバー（浮遊するガラスのカプセル、選択タブのガラスピル、スクロール時の最小化、下部アクセサリ）です。UIパターンは GonzaloFuentes28/LiquidGlassCheatsheet（MIT）と sk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に公式APIで実装しています。

## 名前の由来

**pothole** は道路の穴ぼこ。誰もが避けて通る、日常の嫌なものです。でも脱獄界では「穴」こそが入口です。hotd0g や worse_query のような exploit の穴を通れば、非脱獄でも端末の中を掘り直せます。**poth0le** は、その穴ぼこの o を 0 に置き換える脱獄界のノリ（unc0ver、hotd0g、checkra1n の系譜）で名付けました。避けるはずの穴に、あえて落ちてみるアプリです。

アイコンは、ユーザーが用意したライト版／ダーク版の画像を使い、その輪郭をトレースした道路の穴ぼこのシンボルです。iOS 26 の Icon Composer 形式（`AppIcon.icon`）で、背景・穴の内部・縁のガラスレイヤーを分離し、システムが Liquid Glass として描画します。通常（ライト）／ダーク／tinted（色合い）に対応します。

## 機能

| カテゴリ | 内容 |
| --- | --- |
| パック | 省電力、Proモデル向け、Apple Intelligence、高輝度ディスプレイ、iPhone SE向け、島＋ホームバー、カメラ機能、実験用 |
| 常時表示 | AOD低更新モード（SE向け）、常時表示、フリップブック、件数1/3/5、AOD Vibrancy、高輝度AOD |
| ディスプレイ | Dynamic Island、ホームバー（サブタイプ2436/2556/2736）、Liquid Glass 低電力、視差効果停止、HDR写真、PWMフラグ |
| デバイス | 起動・終了音、充電上限、タップウェイク、アクションボタン、カメラコントロール、衝突SOS、ステージマネージャ、iPadアプリ互換 |
| インテリジェンス | Apple Intelligence機能フラグ、生成モデルシステム、Siri AIモード、地域コード |
| 上級者向け | Apple内部機能、InternalBuild、Security Research Device |
| キー編集 | CacheExtra 全キーの検索（日本語名対応）・編集・追加・削除、お気に入り |
| プロファイル | 変更の組み合わせを保存・共有（識別子キーは除外）・JSON読み込み |
| 安全策 | 適用前の自動バックアップ、書き込み後検証、バックアップ一覧・作成、復元、書き出し、変更履歴、変更の差分確認 |
| リスプリング | アプリ単体で SpringBoard を再起動できます。適用・復元の直後に案内が表示され、ホームとツールからも実行できます。反映されない場合は端末を再起動してください |
| AIによるご案内 | 「どんなことをしたい？」と自然な言葉で入力すると、AIが意図を理解して該当プリセット・キー・画面へ案内。Apple Foundation Models（オンデバイスLLM、通信なし・キー不要）を使用。任意で自分のリモートAI（OpenAI互換エンドポイント）も接続可能（キーはKeychain保存、埋め込みなし）。AIが使えない場合はキーワード検索に切り替わり、その旨を表示 |
| ツール | ファイルブラウザ（Library/Media/Containers、読み取り専用）、アプリ一覧とキャッシュ整理、デバイス情報、バッテリーと温度ライブ表示、画面更新の実測（FPS計測）、状態チェック、外観のアクセントカラー、.tendies/.batter中身確認、壁紙・アイコン画像メーカー、デーモン一覧、アクセス経路切り替えと診断、ログ |

## 正直な限界（重要）

- iPhone SE 3 の液晶パネルは **60Hz 固定で LTPO がありません。パネル自体のリフレッシュレートは下げられません。**「AOD低更新モード」で減らせるのはロック画面の描画更新だけです。バックライトは点いたままなので、画面オフより電池を使うことがあります。
- **デーモンの無効化**は blobswap＋ペアリング（minimuxer）経由の別経路が必要で、このアプリではできません。thermalmonitord（発熱保護）も止められません。
- **PosterBoard への壁紙直接インストール**は iOS 27.3 では未対応です（worse_query が塞がれており、hotd0g 単独の確実な手順を確認できていないため）。中身確認と画像作りはできます。
- 電池の最大容量・サイクル数は非脱獄では取得できません。

## 対応と導入

**PCは不要です。** 導入から適用、バックアップ、復元まで、すべて iPhone 上だけで完結します。IPA を siboot / SideInstaller / SideStore / LiveContainer で入れるだけで使えます。

- iOS / iPadOS 26.0 以降（本物の Liquid Glass を使うため。27.3 以降は hotd0g 経由、27.2 以前は worse_query 経由。ツール＞診断と設定で切り替え可能）
- 署名には使用可能な **App Group が最低1つ** 必要です。IPA にはエンタイトルメント入りの ad-hoc 署名がされているため、再署名時に App Group を登録できます。
- **LiveContainer**（iOS 27.3 以降）：未使用の追加 App Group が最低1つ必要です。ない場合は単体インストールしてください。
- 適用後はアプリ内の案内から **リスプリング** してください。反映されない場合は端末を再起動してください。元に戻すときはプリセットをオフにして適用するか、バックアップから復元してください。

## 未検証点

- SE 3 / iOS 27.3 実機での AOD 表示・電池持ち、フリップブック件数1の受け付け可否は未検証です。
- ファイルブラウザ／キャッシュ整理の到達範囲は署名と OS により変わります。

## クレジットとライセンス

UI とアプリ本体は新規実装です。MobileGestalt へのアクセス層は [GestaltX](https://github.com/huami1314/GestaltX)（huamidev）の実装を参考に組み込んでいます。hotd0g は [lostfnm](https://github.com/lostfnm/hotd0g)、worse_query は forcequitOS / Taj C、キー対応表は MGKeys / Nugget を参照しました。Liquid Glass の設定項目とタブのアイコンは、Apple の SF Symbols（iOS 27 のシステムシンボル）そのものを使用しています（アプリのアイコンパック画像や自作描画は使っていません）。シンボルは Liquid Glass の角丸四角の中に配置し、すべてのアイコンは同じ大きさで、中心が枠の中心に一致するよう計算しています。配置の寸法は sparrowcode/SettingsIconGenerator（MIT）の iOS 27.1 設定アプリ実測値（プレート28pt・グリフ約17.4pt）を参考にし、シンボル名は Nirma/SFSymbol（MIT、SF Symbols 27.3 収録）と Rspoon3/SFSymbols（MIT）で確認しました。ライト／ダークはシステムモードに自動で追従します。タブバーは純正の Liquid Glass タブバー（浮遊するガラスのカプセル、選択タブのガラスピル、スクロール時の最小化、下部アクセサリ）です。UIパターンは [GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet)（MIT）と sk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に公式APIで実装し、設定行コンポーネントは [rryam/ErabiKit](https://github.com/rryam/ErabiKit)（MIT）を適応しています。リスプリングは NeoSpring（neonmodder123 の手法、skadz108 の Swift 実装、[rooootdev/neospring](https://github.com/rooootdev/neospring)）を使用し、[Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) および GestaltX の GPL-3.0 実装を適応しています。

ライセンス：[GNU GPL v3](LICENSE)

セキュリティ研究と教育目的に限ります。自分が所有している端末でのみ使ってください。MobileGestalt の plist には端末の識別子が含まれるため、外部に共有しないでください。変更は自己責任です。

## アップデート

毎週、新しいバージョンを公開します。アプリは起動時（6時間に1回まで）と「情報＞ソフトウェアアップデート」で公開先を確認し、新バージョンがあればタブのバッジ・ホームの案内・アップデート画面（設定＞一般＞ソフトウェアアップデート風）で知らせます。画面からIPAをダウンロードし、共有シートで SideStore / LiveContainer などに渡して入れてください（iOSの仕様で、アプリ自身はIPAを直接インストールできません）。

Bundle ID は全バージョン共通で `com.poth0le.app` に固定しています。アプリ拡張機能（ウィジェットなど）も含んでいないため、署名に必要な App ID はこの1つだけです。同じ Apple ID で署名して上書きインストールすれば、アップデートのたびに新しい App ID を消費することはありません。アプリ内のデータ（バックアップやプロファイルなど）もそのまま引き継がれます。なお、署名ツール側で Bundle ID を変更した場合や、別の Apple ID で署名した場合は、別の App ID として扱われます。

公開先は認証なしで読める公開URLです。既定は公開リポジトリ `uirusu1234sub-dev/poth0le-releases` の `update.json` で、アプリ内で変更もできます。形式は次の通りです（GitHub Releases の latest API URL も可）。

```json
{
  "version": "2.7.0",
  "build": 7,
  "notes": "変更点",
  "ipaURL": "https://…/poth0le-2.7.0.ipa",
  "releasedAt": "2027-01-05"
}
```


### GitHub候補の選定

- 採用: Apple SF Symbols（iOS 27システムシンボルそのもの）、sparrowcode/SettingsIconGenerator（MIT、iOS 27.1設定アイコンの実測寸法を参考に適応）、Nirma/SFSymbol（MIT、SF Symbols 27.3のシンボル名確認）、Rspoon3/SFSymbols（MIT、同確認）、rryam/ErabiKit（MIT、設定行）、GonzaloFuentes28/LiquidGlassCheatsheet（MIT、公式APIパターン）、sk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT、公式APIパターン）。
- 配置の参考のみ（コード・アセット不使用）: zhrispineda/Settings-iOS（ライセンス未提示・private API使用のため流用不可）、dambertmunoz/dm-swift-swiftui-liquid-glass（公式APIのラッパー例として参考）。
- 不採用: SysAdminDoc/iOSIconPack（アプリのアイコンパック画像のため。設定アイコンはSF Symbolsそのものを使う方針に変更）、rguillen-dev/LiquidGlass（iOS 17/18向け疑似フォールバックとネイティブGlassEffectContainerの無効化があるため、公式API優先の原則に反する）、Saivion/SwiftPieces（MIT＋Commons Clauseで再配布制限がありGPL配布と両立しない）。
