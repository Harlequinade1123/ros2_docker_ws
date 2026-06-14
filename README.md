# ROS2 Docker 開発環境

Docker-based ROS2 development environment with support for RViz2, Gazebo, rosbag2, CAN bus, and serial communication.

**ROS2 Humble Hawksbill** (Ubuntu 22.04 Jammy) ベースの Docker 開発環境です。  
ソースコードはホスト側で管理し、ビルド・実行はコンテナ内で行うワークフローを採用しています。

## サポート環境

| 環境 | 実行方法 |
|------|---------|
| Ubuntu / Linux | `make <コマンド>` |
| Windows (WSL2 + Docker Desktop) | `.\run.ps1 <コマンド>` |

## ディレクトリ構成

```
ros2_docker_ws/
├── ros2_ws/           # ROS2ワークスペース（ホスト側管理）
│   └── src/           # ROS2パッケージをここに配置
├── bags/              # rosbag2 保存ディレクトリ（ホスト↔コンテナ共有）
├── docker/
│   ├── Dockerfile
│   ├── docker-compose.yml           # Linux 用
│   ├── docker-compose.windows.yml   # Windows 用
│   └── entrypoint.sh
├── docs/
│   ├── ubuntu-setup.md   # Ubuntu/Linux 詳細セットアップガイド
│   └── windows-setup.md  # Windows 詳細セットアップガイド
├── Makefile              # Ubuntu/Linux 用コマンドランナー
└── run.ps1               # Windows 用コマンドランナー
```

## クイックスタート（Ubuntu/Linux）

```bash
# 1. Dockerイメージをビルド
make build

# 2. コンテナを起動
make up

# 3. コンテナにシェルで入る
make shell

# 4. パッケージをビルド（コンテナ外から実行可能）
make colcon-build
```

詳細は [docs/ubuntu-setup.md](docs/ubuntu-setup.md) を参照してください。

## クイックスタート（Windows）

```powershell
# 1. Dockerイメージをビルド
.\run.ps1 build

# 2. コンテナを起動（VcXsrv 起動後）
.\run.ps1 up

# 3. コンテナにシェルで入る
.\run.ps1 shell

# 4. パッケージをビルド（コンテナ外から実行可能）
.\run.ps1 colcon-build
```

詳細は [docs/windows-setup.md](docs/windows-setup.md) を参照してください。

## colcon ビルド

```bash
# 全パッケージをビルド
make colcon-build

# 特定パッケージのみビルド
make colcon-build-pkg PKG=my_package

# ビルド成果物を削除
make colcon-clean

# 依存パッケージのインストール
make rosdep-install
```

## rosbag2

```bash
# 全トピックを記録
make bag-record

# 特定トピックを記録
make bag-record TOPICS="/topic1 /topic2"

# バッグを再生（等倍速）
make bag-play BAG=my_bag_dir

# 2倍速で再生
make bag-play BAG=my_bag_dir RATE=2.0

# バッグ情報を表示
make bag-info BAG=my_bag_dir

# バッグファイル一覧
make bag-list
```

## コマンドリファレンス

### Docker

| コマンド | 説明 |
|---------|------|
| `make build` | Docker イメージをビルド |
| `make up` | コンテナをバックグラウンドで起動 |
| `make down` | コンテナを停止・削除 |
| `make shell` | 実行中コンテナにシェルで入る |
| `make shell-new` | 実行中コンテナに追加のシェルで入る |

### Colcon

| コマンド | 説明 |
|---------|------|
| `make colcon-build` | 全パッケージをビルド |
| `make colcon-build-pkg PKG=X` | パッケージ X のみビルド |
| `make colcon-clean` | ビルド成果物を削除 |
| `make colcon-test` | テストを実行 |
| `make rosdep-install` | 依存パッケージをインストール |

### ROS2

| コマンド | 説明 |
|---------|------|
| `make rviz2` | RViz2 を起動 |
| `make gazebo` | Gazebo を起動 |
| `make joy` | joy_node を起動（ジョイスティック） |

### rosbag2

| コマンド | 説明 |
|---------|------|
| `make bag-record [TOPICS=...]` | トピックを記録（デフォルト: `-a` 全て） |
| `make bag-play BAG=X [RATE=R]` | バッグを再生 |
| `make bag-info BAG=X` | バッグ情報を表示 |
| `make bag-list` | バッグファイル一覧 |

### CAN（Linux のみ）

| コマンド | 説明 |
|---------|------|
| `make can-up [IFACE=can0] [BITRATE=500000]` | CAN インターフェースを有効化 |
| `make can-down [IFACE=can0]` | CAN インターフェースを無効化 |
| `make can-dump [IFACE=can0]` | CAN フレームをダンプ |
| `make can-status` | CAN インターフェース状態を表示 |
| `make can-send [ID=123] [DATA=11.22.33.44]` | CAN フレームを送信 |

### シリアル通信

| コマンド | 説明 |
|---------|------|
| `make serial-list` | シリアルポート一覧 |
| `make serial-monitor [PORT=/dev/ttyUSB0] [BAUD=115200]` | シリアルモニターを開く |

## 環境変数

| 変数 | デフォルト | 説明 |
|------|-----------|------|
| `ROS_DOMAIN_ID` | `0` | ROS2 DDS ドメイン ID |
| `DISPLAY` | `:0` | X11 ディスプレイ（Linux） |

## ライセンス

[MIT License](LICENSE)
