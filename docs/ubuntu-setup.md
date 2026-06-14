**日本語** | [English](ubuntu-setup.en.md)

# Ubuntu セットアップガイド

ROS2 Humble Docker ワークスペースを Ubuntu (Linux) で動かすための詳細手順書です．

---

## 目次

1. [システム要件](#1-システム要件)
2. [Docker のインストール](#2-docker-のインストール)
3. [初回セットアップ](#3-初回セットアップ)
4. [GUI ツール（RViz2 / Gazebo）](#4-gui-ツールrviz2--gazebo)
5. [colcon ビルド](#5-colcon-ビルド)
6. [rosbag2](#6-rosbag2)
7. [CAN 通信](#7-can-通信)
8. [シリアル通信](#8-シリアル通信)
9. [ジョイスティック](#9-ジョイスティック)
10. [GPU サポート（任意）](#10-gpu-サポート任意)

---

## 1. システム要件

| 項目 | 要件 |
|---|---|
| OS | Ubuntu 20.04 / 22.04 推奨（他の Linux ディストリビューションでも動作可） |
| RAM | 8 GB 以上（RViz2/Gazebo 使用時は 16 GB 推奨） |
| ストレージ | 空き 30 GB 以上 |
| その他 | Docker 20.10 以上，docker compose v2 以上 |

---

## 2. Docker のインストール

```bash
# 古いバージョンを削除（あれば）
sudo apt remove docker docker-engine docker.io containerd runc

# 必要パッケージをインストール
sudo apt update
sudo apt install -y ca-certificates curl gnupg

# Docker の公式 GPG キーを追加
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# リポジトリを追加
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Docker Engine・Compose をインストール
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 現在のユーザーを docker グループに追加（sudo なしで使えるようにする）
sudo usermod -aG docker $USER

# 変更を反映（ログアウト・ログインが必要）
newgrp docker
```

### 動作確認

```bash
docker version
docker compose version
docker run hello-world
```

---

## 3. 初回セットアップ

```bash
# リポジトリのクローン
git clone <リポジトリURL>
cd ros2_docker_ws

# イメージをビルド（数分かかります）
make build

# コンテナを起動
make up
```

---

## 4. GUI ツール（RViz2 / Gazebo）

Linux ホストでは X11 転送によりコンテナ内の GUI アプリをホストの画面に表示できます．

### 仕組み

`make up` 実行時に `xhost +local:docker` が自動実行され，Docker コンテナからホストの X サーバーへの接続が許可されます．`make down` 実行時には `xhost -local:docker` で権限が自動的に取り消されます．

### 起動

```bash
make rviz2    # RViz2 を起動
make gazebo   # Gazebo を起動
```

### コンテナ内から直接起動する場合

```bash
make shell

source /opt/ros/humble/setup.bash
rviz2
```

### 表示されない場合のトラブルシューティング

```bash
# DISPLAY の確認
echo $DISPLAY   # → :0 や :1 などが表示されること

# xhost の設定確認
xhost

# 手動で許可する場合
xhost +local:docker
```

---

## 5. colcon ビルド

### パッケージのビルド

`ros2_ws/src/` にパッケージを配置した後:

```bash
# 依存パッケージのインストール
make rosdep-install

# 全パッケージをビルド
make colcon-build

# 特定パッケージのみビルド
make colcon-build-pkg PKG=my_package
```

ビルド後，`ros2_ws/install/` に成果物が生成されます．次回コンテナ起動時に自動でソースされます．

### ビルドのクリーン

```bash
make colcon-clean
```

### コンテナ内での操作

```bash
make shell

source /opt/ros/humble/setup.bash
colcon build --symlink-install
colcon build --symlink-install --packages-select my_pkg
```

---

## 6. rosbag2

### トピックの記録

```bash
# 全トピックを記録（プロジェクトの bags/ ディレクトリに保存）
make bag-record

# 特定トピックを記録
make bag-record TOPICS="/topic1 /topic2"
```

記録されたバッグは `bags/` ディレクトリにディレクトリ形式（`<name>/`）で保存されます．  
中に `.db3`（SQLite3）または `.mcap` ファイルと `metadata.yaml` が含まれます．

### バッグの再生

```bash
# 等倍速で再生
make bag-play BAG=my_bag_2024_01_01

# 2倍速で再生
make bag-play BAG=my_bag_2024_01_01 RATE=2.0

# 0.5倍速（スロー）で再生
make bag-play BAG=my_bag_2024_01_01 RATE=0.5
```

### バッグ情報の表示

```bash
make bag-info BAG=my_bag_2024_01_01
```

### コンテナ内での操作

```bash
make shell
cd ~/bags

# MCAP 形式で記録（推奨：高速・圧縮対応）
ros2 bag record -a --storage mcap -o my_bag

# 圧縮しながら記録
ros2 bag record -a --compression-mode file --compression-format zstd -o my_bag_compressed

# バッグ変換（db3 → mcap）
ros2 bag convert -i my_old_bag -o my_new_bag --storage-id mcap
```

---

## 7. CAN 通信

SocketCAN ベースの CAN インターフェース（`can0` など）を使用します．  
`network_mode: host` と `privileged: true` により，ホストの CAN インターフェースをコンテナ内から直接操作できます．

> **Windows では非対応**: SocketCAN は Linux カーネルの機能のため，Windows 環境では使用できません．

### ホスト側の事前準備

USB-CAN アダプタを接続後，**ホスト側**でカーネルモジュールをロードします．

```bash
# SocketCAN モジュールの読み込み（初回 or 再起動後）
sudo modprobe can
sudo modprobe can_raw
sudo modprobe vcan   # 仮想 CAN（実機がない場合のテスト用）

# 永続化する場合（再起動後も有効）
echo "can" | sudo tee -a /etc/modules
echo "can_raw" | sudo tee -a /etc/modules
```

### CAN インターフェースの起動・停止

```bash
# can0 を 1Mbps で起動（デフォルト）
make can-up

# ビットレートを指定する場合
make can-up IFACE=can0 BITRATE=500000    # 500kbps
make can-up IFACE=can0 BITRATE=250000    # 250kbps

# 停止
make can-down IFACE=can0

# 状態確認（エラーカウント等も表示）
make can-status
```

### フレームの送受信確認

```bash
# 受信フレームをすべて表示（Ctrl+C で停止）
make can-dump IFACE=can0

# フレームを1回送信（ID=0x123，データ=0x11.0x22.0x33）
make can-send IFACE=can0 ID=123 DATA=11.22.33

# コンテナ内で直接操作する場合
make shell
sudo candump can0                   # 受信ダンプ
sudo cansend can0 123#DEADBEEF      # 送信
```

### 仮想 CAN インターフェースでのテスト

```bash
# ホスト側でテスト用仮想 CAN を作成
sudo ip link add dev vcan0 type vcan
sudo ip link set up vcan0

# コンテナ内でもアクセス可能（host ネットワークモード）
make can-dump IFACE=vcan0
```

---

## 8. シリアル通信

`docker-compose.yml` では `/dev:/dev` でホストの全デバイスをコンテナに共有しています．  
追加の設定は不要で，ホストに接続した USB シリアルデバイス（`/dev/ttyUSB0`，`/dev/ttyACM0` 等）はそのままコンテナ内から使用できます．

> コンテナ内ユーザー `ros` は `dialout` グループに所属しているため，`sudo` なしでシリアルデバイスにアクセスできます．

### デバイスの確認

```bash
# 接続中のシリアルデバイス一覧
make serial-list
# → /dev/ttyUSB0, /dev/ttyACM0 等が表示される
```

### シリアルモニタ（minicom）

```bash
make serial-monitor PORT=/dev/ttyUSB0 BAUD=115200
```

minicom 操作:
- `Ctrl+A` → `Z`: ヘルプ
- `Ctrl+A` → `X`: 終了

### デバイス名の固定（udev ルール）

USB ポートを差し替えるたびにデバイス名が変わる場合は，udev ルールで固定できます．

```bash
# デバイス属性を確認
udevadm info -a -n /dev/ttyUSB0 | grep -E "ATTRS{idVendor}|ATTRS{idProduct}|ATTRS{serial}"
```

`/etc/udev/rules.d/99-usb-serial.rules` に登録します．

```
SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", SYMLINK+="tty_robot"
```

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

---

## 9. ジョイスティック

`docker-compose.yml` では `/dev:/dev` でホストの全デバイスを共有しているため，ジョイスティックを接続するだけでコンテナ内から `/dev/input/js*` として認識されます．  
コンテナ起動時に `entrypoint.sh` がデバイスの GID を `ros` ユーザへ自動付与するため，追加の権限設定は不要です．

### 接続確認

```bash
# ホスト側でデバイスを確認
ls -l /dev/input/js*
# → /dev/input/js0 等が表示されること

# コンテナ内でも同様に確認
make shell
ls -l /dev/input/js*
```

### joy ノードの起動

```bash
# デフォルト（/dev/input/js0）
make joy

# デバイスを指定する場合
make joy JS_DEV=/dev/input/js1
```

別ターミナルでトピックを確認します．

```bash
make shell-new
# コンテナ内:
ros2 topic echo /joy
```

### 複数のジョイスティックが接続されている場合

`js0`，`js1` のどちらが目的のデバイスかわからない場合はコンテナ内で確認できます．

```bash
make shell
ls -l /dev/input/js*
```

---

## 10. GPU サポート（任意）

NVIDIA GPU を使う場合は `docker/docker-compose.yml` の `deploy` セクションをアンコメントしてください．

```yaml
deploy:
  resources:
    reservations:
      devices:
        - driver: nvidia
          count: 1
          capabilities: [gpu]
```

事前に `nvidia-container-toolkit` のインストールが必要です．

```bash
distribution=$(. /etc/os-release; echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
    sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
    sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
    sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt update && sudo apt install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```
