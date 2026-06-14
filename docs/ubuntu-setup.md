# Ubuntu / Linux セットアップガイド

ROS2 Docker 開発環境を Ubuntu / Linux で使用するための詳細セットアップガイドです。

## システム要件

- Ubuntu 20.04 LTS 以降（22.04 推奨）
- RAM: 8GB 以上（16GB 推奨）
- ストレージ: 30GB 以上の空き容量
- CPU: 仮想化サポート（通常のx86_64 PCで問題なし）

---

## 1. Docker のインストール

### 既存の古いバージョンを削除

```bash
sudo apt-get remove docker docker-engine docker.io containerd runc
```

### Docker 公式リポジトリを追加

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg lsb-release

sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
    sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
```

### Docker Engine をインストール

```bash
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
```

### sudo なしで Docker を使用できるようにする

```bash
sudo usermod -aG docker $USER
newgrp docker  # 再ログインと同等
```

### 動作確認

```bash
docker --version
docker compose version
docker run hello-world
```

---

## 2. リポジトリのセットアップ

```bash
git clone <repository-url> ros2_docker_ws
cd ros2_docker_ws
```

---

## 3. 初期セットアップ

### Docker イメージのビルド

```bash
make build
```

初回ビルドは 5〜15 分程度かかります（ROS2 パッケージのダウンロードを含む）。

### コンテナの起動

```bash
make up
```

### シェルで入る

```bash
make shell
```

コンテナ内では ROS2 Humble の環境が自動的にセットアップされています：

```bash
ros2 --version  # ros2 CLI の確認
ros2 topic list # トピック一覧（rosbridge 等が起動していれば表示される）
```

---

## 4. GUI アプリケーション（X11 フォワーディング）

RViz2 や Gazebo などの GUI ツールを使用するには X11 フォワーディングが必要です。

### X サーバーへのアクセス許可

```bash
xhost +local:docker
```

`make up` コマンドは自動的にこのコマンドを実行します。

### RViz2 の起動

```bash
make rviz2
```

### Gazebo の起動

```bash
make gazebo
```

### トラブルシューティング: GUI が表示されない

```bash
# DISPLAY 変数を確認
echo $DISPLAY

# X11 ソケットを確認
ls -la /tmp/.X11-unix/

# コンテナ内から確認
make shell
# コンテナ内:
echo $DISPLAY
xclock  # X11 テスト用のシンプルなアプリ
```

---

## 5. colcon ビルド

### パッケージのビルド

`ros2_ws/src/` にパッケージを配置した後：

```bash
# 依存パッケージのインストール
make rosdep-install

# 全パッケージをビルド
make colcon-build

# 特定パッケージのみビルド
make colcon-build-pkg PKG=my_package
```

ビルド後、`ros2_ws/install/` に成果物が生成されます。次回コンテナ起動時に自動でソースされます。

### ビルドのクリーン

```bash
make colcon-clean
```

---

## 6. rosbag2

### トピックの記録

```bash
# 全トピックを記録（~/bags/ 以下に保存）
make bag-record

# 特定トピックを記録
make bag-record TOPICS="/topic1 /topic2 /topic3"
```

記録されたバッグは `bags/` ディレクトリにディレクトリ形式（`<name>/`）で保存されます。  
中に `.db3`（SQLite3）または `.mcap` ファイルと `metadata.yaml` が含まれます。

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

### コンテナ内での直接操作

```bash
make shell
# コンテナ内:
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

### カーネルモジュールのロード

```bash
sudo modprobe can
sudo modprobe can_raw
sudo modprobe vcan       # 仮想 CAN（実機がない場合のテスト用）
```

永続化する場合（再起動後も有効）：

```bash
echo "can" | sudo tee -a /etc/modules
echo "can_raw" | sudo tee -a /etc/modules
```

### 物理 CAN インターフェースのセットアップ

```bash
# CAN インターフェースを有効化（USB-CAN アダプタ等）
make can-up IFACE=can0 BITRATE=500000

# CAN フレームのモニタリング
make can-dump IFACE=can0

# CAN フレームの送信
make can-send IFACE=can0 ID=123 DATA=11.22.33.44.55.66.77.88

# インターフェースを無効化
make can-down IFACE=can0
```

### 仮想 CAN インターフェースでのテスト

```bash
# ホスト側でテスト用仮想 CAN を作成
sudo ip link add dev vcan0 type vcan
sudo ip link set up vcan0

# コンテナ内でもアクセス可能（host ネットワークモード）
make can-dump IFACE=vcan0
```

### CAN インターフェースの状態確認

```bash
make can-status
```

---

## 8. シリアル通信

### デバイスの確認

USB シリアルデバイス（CH340, FTDI, Arduino 等）を接続後：

```bash
make serial-list
# /dev/ttyUSB0, /dev/ttyACM0 等が表示される
```

### シリアルモニター

```bash
make serial-monitor PORT=/dev/ttyUSB0 BAUD=115200
```

minicom 操作：
- `Ctrl+A` → `X`: 終了
- `Ctrl+A` → `W`: 折り返し切り替え

### udev ルールの設定（デバイスを固定名にする）

```bash
# デバイス属性を確認
udevadm info -a -n /dev/ttyUSB0 | grep -E "ATTRS{idVendor}|ATTRS{idProduct}|ATTRS{serial}"

# udev ルールを作成
sudo nano /etc/udev/rules.d/99-serial.rules
```

例（CH340 デバイスを `/dev/tty_robot` に固定）：

```
SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", SYMLINK+="tty_robot"
```

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

---

## 9. ジョイスティック

USB ジョイスティックを接続すると、`entrypoint.sh` が自動的に `/dev/input/js*` の権限を設定します。

```bash
# joy_node を起動
make joy

# 別ターミナルでトピックを確認
make shell-new
# コンテナ内:
ros2 topic echo /joy
```

---

## 10. GPU サポート（オプション）

NVIDIA GPU を持つ場合、Gazebo のレンダリングを GPU で高速化できます。

```bash
# nvidia-container-toolkit のインストール
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
    sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
    sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
    sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

`docker/docker-compose.yml` に以下を追加：

```yaml
services:
  ros2:
    deploy:
      resources:
        reservations:
          devices:
            - driver: nvidia
              count: 1
              capabilities: [gpu]
```

---

## よくある問題

### `make: docker: コマンドが見つかりません`

Docker がインストールされていないか、PATH が通っていません。Docker のインストールを確認してください。

### `permission denied while trying to connect to the Docker daemon`

```bash
sudo usermod -aG docker $USER
# ログアウト・再ログイン後に再試行
```

### RViz2 が起動しない（`cannot open display`）

```bash
xhost +local:docker
export DISPLAY=:0
make up  # コンテナを再起動
```

### colcon build が失敗する

```bash
# 依存関係のインストールを先に行う
make rosdep-install
make colcon-build
```

### `ROS_DOMAIN_ID` を変更したい

`docker/docker-compose.yml` の環境変数を編集するか、起動前に設定：

```bash
ROS_DOMAIN_ID=42 make up
```
