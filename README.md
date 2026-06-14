**日本語** | [English](README.en.md)

# ROS2 Humble Docker ワークスペース

RViz2 / Gazebo 対応の ROS2 Humble 開発環境です．  
ソースコードはホストで管理し，**実行はすべて Docker コンテナ内**で行います．  
ビルドには `colcon build --symlink-install` を使用し，rosbag2 の録画・再生にも対応しています．

---

## 対応プラットフォーム

| OS | 実行ツール | セットアップガイド |
|---|---|---|
| Ubuntu / Linux | `make` | [docs/ubuntu-setup.md](docs/ubuntu-setup.md) |
| Windows (PowerShell) | `.\run.ps1` | [docs/windows-setup.md](docs/windows-setup.md) |

---

## ディレクトリ構成

```
ros2_docker_ws/
├── ros2_ws/                       ← ホスト管理ワークスペース (Git 管理対象)
│   └── src/                       ← ここにパッケージを置く
├── bags/                          ← rosbag2 の保存先（コンテナ /home/ros/bags と同期）
├── docker/
│   ├── Dockerfile                 ← ROS2 Humble イメージ定義（両 OS 共通）
│   ├── docker-compose.yml         ← Linux 用（host ネットワーク・X11 Unix ソケット）
│   ├── docker-compose.windows.yml ← Windows 用（bridge ネットワーク・VcXsrv TCP）
│   └── entrypoint.sh              ← 起動時にジョイスティック GID 付与・setup.bash を自動 source
├── docs/
│   ├── ubuntu-setup.md            ← Ubuntu 詳細ガイド（CAN・シリアル・GUI 等）
│   ├── ubuntu-setup.en.md         ← Ubuntu setup guide (English)
│   ├── windows-setup.md           ← Windows 詳細ガイド（usbipd・VcXsrv 等）
│   └── windows-setup.en.md        ← Windows setup guide (English)
├── Makefile                       ← Ubuntu / Linux 用コマンド集
├── run.ps1                        ← Windows PowerShell 用コマンド集
├── .gitattributes                 ← 改行コード設定（.sh/Makefile=LF，.ps1=CRLF）
└── .gitignore
```

---

## クイックスタート

### Ubuntu / Linux

```bash
# 1. イメージをビルド（初回のみ，数分かかります）
make build

# 2. コンテナを起動
make up

# 3. パッケージを src/ に配置してビルド
make rosdep-install   # 依存パッケージをインストール
make colcon-build     # ビルド

# 4. コンテナに入って作業
make shell
```

### Windows (PowerShell)

```powershell
# 1. イメージをビルド（初回のみ，数分かかります）
.\run.ps1 build

# 2. コンテナを起動（VcXsrv 起動後）
.\run.ps1 up

# 3. パッケージを src\ に配置してビルド
.\run.ps1 rosdep-install   # 依存パッケージをインストール
.\run.ps1 colcon-build     # ビルド

# 4. コンテナに入って作業
.\run.ps1 shell
```

> 初回セットアップの詳細は各 OS のガイドを参照してください．

---

## colcon ビルド

このワークスペースは `colcon build --symlink-install` を使用します．

### コマンド一覧

| 操作 | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| 全パッケージをビルド | `make colcon-build` | `.\run.ps1 colcon-build` |
| 特定パッケージのみビルド | `make colcon-build-pkg PKG=my_pkg` | `.\run.ps1 colcon-build-pkg -Pkg my_pkg` |
| ビルド成果物を削除 | `make colcon-clean` | `.\run.ps1 colcon-clean` |
| テストを実行 | `make colcon-test` | `.\run.ps1 colcon-test` |
| 依存パッケージのインストール | `make rosdep-install` | `.\run.ps1 rosdep-install` |

### コンテナ内での操作

```bash
# 全体ビルド
colcon build --symlink-install

# 特定パッケージのみ
colcon build --symlink-install --packages-select my_pkg

# ビルド成果物を削除
rm -rf ~/ros2_ws/build ~/ros2_ws/install ~/ros2_ws/log
```

---

## rosbag2 の使い方

`bags/` ディレクトリがホストとコンテナ間で共有されているため，  
コンテナ内で録画した bag ファイルはホストの `bags/` からそのまま参照できます．

### 録画（record）

| 操作 | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| 全トピックを録画 | `make bag-record` | `.\run.ps1 bag-record` |
| 指定トピックを録画 | `make bag-record TOPICS="/t1 /t2"` | `.\run.ps1 bag-record -Topics "/t1 /t2"` |

### 再生（play）

| 操作 | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| 通常速度で再生 | `make bag-play BAG=my_bag` | `.\run.ps1 bag-play -Bag my_bag` |
| 倍速指定で再生 | `make bag-play BAG=my_bag RATE=0.5` | `.\run.ps1 bag-play -Bag my_bag -Rate 0.5` |
| メタ情報の確認 | `make bag-info BAG=my_bag` | `.\run.ps1 bag-info -Bag my_bag` |
| ファイル一覧 | `make bag-list` | `.\run.ps1 bag-list` |

### コンテナ内での操作（共通）

```bash
# MCAP 形式で記録（推奨：高速・圧縮対応）
ros2 bag record -a --storage mcap -o my_bag

# 圧縮しながら記録
ros2 bag record -a --compression-mode file --compression-format zstd -o my_bag

# 特定トピックのみ再生
ros2 bag play ~/bags/my_bag --topics /topic1 /topic2

# バッグ変換（db3 → mcap）
ros2 bag convert -i my_old_bag -o my_new_bag --storage-id mcap
```

---

## コマンド一覧

```bash
make help        # Ubuntu
.\run.ps1 help   # Windows
```

| コマンド | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| イメージをビルド | `build` | `build` |
| コンテナ起動 | `up` | `up` |
| コンテナ停止 | `down` | `down` |
| コンテナに入る | `shell` | `shell` |
| 新規シェルセッション | `shell-new` | `shell-new` |
| 全パッケージをビルド | `colcon-build` | `colcon-build` |
| 特定パッケージビルド | `colcon-build-pkg PKG=...` | `colcon-build-pkg -Pkg ...` |
| ビルド成果物削除 | `colcon-clean` | `colcon-clean` |
| テスト実行 | `colcon-test` | `colcon-test` |
| 依存パッケージインストール | `rosdep-install` | `rosdep-install` |
| RViz2 起動 | `rviz2` | `rviz2` |
| Gazebo 起動 | `gazebo` | `gazebo` |
| ジョイスティック起動 | `joy` | `joy` |
| rosbag2 録画 | `bag-record [TOPICS=...]` | `bag-record [-Topics ...]` |
| rosbag2 再生 | `bag-play BAG=... [RATE=...]` | `bag-play -Bag ... [-Rate ...]` |
| bag メタ情報 | `bag-info BAG=...` | `bag-info -Bag ...` |
| bag 一覧 | `bag-list` | `bag-list` |
| CAN 起動 | `can-up [IFACE=...] [BITRATE=...]` | 非対応 |
| CAN 停止 | `can-down [IFACE=...]` | 非対応 |
| CAN ダンプ | `can-dump [IFACE=...]` | 非対応 |
| CAN 状態確認 | `can-status` | 非対応 |
| CAN 送信 | `can-send [IFACE=...] [ID=...] [DATA=...]` | 非対応 |
| シリアル一覧 | `serial-list` | `serial-list` |
| シリアルモニタ | `serial-monitor [PORT=...] [BAUD=...]` | `serial-monitor [-Port ...] [-Baud ...]` |

---

## プラットフォーム別の詳細

- **Ubuntu / Linux**: [docs/ubuntu-setup.md](docs/ubuntu-setup.md)  
  GUI (X11)・ジョイスティック・CAN 通信・シリアル通信・GPU サポート

- **Windows**: [docs/windows-setup.md](docs/windows-setup.md)  
  Docker Desktop・VcXsrv・usbipd-win・ジョイスティック・シリアル通信・トラブルシューティング
