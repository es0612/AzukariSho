# あずかり証

「お年玉、預かっておくね」のあとに。預かった1件ごとに預かり証を出し、使う前に子どもへ見せて、はんこをもらう iPhone アプリ。

- 誰の何を: 子どものお年玉を預かったまま、いくら預かって何に使ったかを説明できなくなる親のために
- 画面: あずかり証 → 使う前に → 新しく預かる
- 通信なし。親の iPhone を子どもに手渡して使い、データは端末の中だけに置く
- 記録だけのアプリで、実際のお金は動かさない

くわしくは [docs/concept.md](docs/concept.md)、触れる試作は [docs/prototype.html](docs/prototype.html)（ブラウザで開く）。

## 開発

- `app/AzukariSho.xcodeproj` を Xcode で開く。iOS 17 以上、SwiftUI / SwiftData / Swift Testing
- プロジェクトの元は `app/project.yml`（XcodeGen）。変えて push すると、`xcodeproj` ワークフローがプロジェクトを作り直し、テストを流してコミットする
- 作業は Issue ごとに進める
