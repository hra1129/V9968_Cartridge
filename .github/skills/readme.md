# 概要
- ここには、LLMをMSX博士にするためのmdを集めて置いておく場所。
- 情報の正しさは保証しないので、開発に利用する場合は十分に裏を取ること。

## MSXtR での利用

- 取り込み元: [hra1129/msx_documents の for_LLM](https://github.com/hra1129/msx_documents/tree/691167a3897739a22e969eb6227e43b3408f89bc/for_LLM)
- VS Code の Copilot Chat では、たとえば `/msx-vdp-access` でスキルを指定できる。関連する開発作業では Copilot が自動で選ぶこともある。
- `SKILL.md` の先頭に Copilot 用のメタデータを追加し、スキル名のアンダースコアはハイフンに変更した。`skill.yaml` は配布元のメタ情報として残している。
- 各スキルに記載された `~/workspace/...` は配布元の作業環境のパスで、このリポジトリには含まれない。資料のリポジトリ相対パスは、取り込み元のリポジトリを起点にたどる。

# スキル一覧

「何をするコードを書くか」で分類したコーディングスキル集。各フォルダの SKILL.md が本体で、skill.yaml はスキルのメタ情報。素材は本リポジトリ内の各ドキュメントと MSX-Datapack 全3巻（OCR合本）。

| フォルダ | 内容 |
|---|---|
| [msx-memory-access](./msx-memory-access/SKILL.md) | スロット、メモリマッパー、メガROMバンク切替、ROMカートリッジ作成 |
| [msx-vdp-access](./msx-vdp-access/SKILL.md) | TMS9918／V9938／V9958 のレジスタ、VRAM、画面モード、スプライト、VDPコマンド、世代比較と使い分け |
| [msx-v9968](./msx-v9968/SKILL.md) | V9968 の拡張レジスタ、新スプライトモード、Geo3D、2台構成 |
| [msx-sound](./msx-sound/SKILL.md) | PSG（AY-3-8910）、SCC、OPLL（YM2413）のレジスタとドライバ設計 |
| [msx-y8960](./msx-y8960/SKILL.md) | Y8960 の構成、レジスタ、デジタルミキサーとステレオ定位 |
| [msx-disk-dos](./msx-disk-dos/SKILL.md) | MSX-DOS／DOS2 のファンクションコール、FCB、ハンドルAPI、ディスクドライバ構造 |
| [msx-bios-system](./msx-bios-system/SKILL.md) | BIOSコール、ワークエリア、フック、入力デバイス、turboR固有機能 |
| [msx-basic-devices](./msx-basic-devices/SKILL.md) | MSX-BASIC のデバイス拡張（DEVICEヘッダ、要求コード、チャンネルバッファ） |
| [msx-je](./msx-je/SKILL.md) | MSX-JE の制御API、かな漢字変換の状態遷移、辞書操作 |
