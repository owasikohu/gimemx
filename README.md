# gimemx

Google 日本語入力の macOS 版変換サーバーを Linux 上の Darling で動かせるか調べる実験です。Windows 版を使う [gimex](https://github.com/owasikohu/gimex) と同様に、まず変換サーバーを単独で起動し、その後 Linux 側の入力フロントエンドとの接続を検討します。

## 起動実験

Linux 側で Python 3 と、使用するマシンで動作する [Darling](https://github.com/darlinghq/darling) が必要です。Google 日本語入力のパッケージは [公式サイト](https://www.google.co.jp/ime/) から取得してください。

1. パッケージの展開先を指定し、変換サーバーを担当する launchd ジョブの実行ファイル、起動引数、ラベル、Mach サービスを調べます。CLI は XML とバイナリの plist を読めます。
   ```sh
   python3 gimemx.py inspect /path/to/extracted-payload
   ```
2. `python3 gimemx.py check` を実行し、ゲストの `uname -s` が `Darwin` を返すことを確認します。
3. 検証用の Darling 環境に公式パッケージを導入し、手順 1 で特定した plist のゲスト側パスとラベルを指定します。Darling の installer がパッケージを処理できるかは版によって確認が必要です。
   ```sh
   python3 gimemx.py start /absolute/guest/path/to/job.plist JOB_LABEL
   ```
   `launchctl list` の出力で PID と終了ステータスを確認します。オンデマンド起動のジョブは PID が空の場合があります。ジョブの登録だけでは変換の成功を確認できません。実験後は `darling shell /bin/launchctl unload` に同じ plist パスを渡すと登録を解除できます。

## 変換 IPC

gimex は Wine 内のクライアントから Windows の名前付きパイプに接続します。公開版 Mozc の [macOS 用 IPC 実装](https://github.com/google/mozc/blob/master/src/ipc/mach_ipc.cc) は launchd のサービスを検索し、Mach メッセージを送ります。公式版の IPC を確認できたら、Darling 内に macOS 用クライアントを置き、Linux 側と標準入出力で変換要求を中継する構成を検証します。現段階の CLI はジョブの調査と起動確認までを扱います。

## Docker で Linux の入力フローを試す

このデモの変換エンジンは Debian の Linux 版 Mozc です。Fcitx5、GTK の入力欄、noVNC の組み合わせを先に検証できます。macOS 版の変換サーバーとの接続は実験段階です。

```sh
docker compose up --build -d --wait
```

Docker を実行したマシンで `http://localhost:6080/vnc.html?autoconnect=true&resize=scale` を開きます。Mousepad の入力欄で `nihongo`、Space、Enter の順に入力して「日本語」を確定します。IME の切り替えは Ctrl+Space です。ポートを変える場合は `GIMEMX_PORT` を指定します。認証なしのデモなので、Compose はホストのループバックにのみ公開します。

起動中のコンテナで、実際の GTK 入力欄に送ったキーから「日本語」が確定されるか検証できます。実行中のデモのエディタにテスト用タブが開きます。

```sh
./tests/docker-ime.sh
docker compose down
```

### macOS 版を検証できた範囲

この Cloud 環境の rootless Docker では Darling の CLI パッケージを導入できましたが、`darling shell /usr/bin/uname -s` が `Cannot unshare UTS and IPC namespaces to create darling-init: Operation not permitted` で止まります。公式 DMG は取得できました。変換サーバーの起動と Mach IPC の確認には、まず Darling のゲストが起動できる Linux 環境が必要です。
