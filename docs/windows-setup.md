**日本語** | [English](windows-setup.en.md)

# Windows セットアップガイド

ROS2 Humble Docker ワークスペースを Windows で動かすための手順書です．

---

## 目次

1. [システム要件](#1-システム要件)
2. [WSL2 の有効化](#2-wsl2-の有効化)
3. [Git for Windows のインストール・設定](#3-git-for-windows-のインストール設定)
4. [Docker Desktop のインストール・設定](#4-docker-desktop-のインストール設定)
5. [VcXsrv のインストール・設定（GUI 使用時）](#5-vcxsrv-のインストール設定gui-使用時)
6. [リポジトリのクローン](#6-リポジトリのクローン)
7. [初回セットアップ](#7-初回セットアップ)
8. [基本的な使い方](#8-基本的な使い方)
9. [USB デバイスのパススルー（usbipd-win）](#9-usb-デバイスのパススルーusbipd-win)
10. [ジョイスティックの使い方](#10-ジョイスティックの使い方)
11. [シリアル通信の設定](#11-シリアル通信の設定)
12. [トラブルシューティング](#12-トラブルシューティング)

> **CAN 通信について**: SocketCAN は Linux カーネルの機能であり，WSL2 のデフォルトカーネルには CAN モジュールが含まれていないため，**Windows 環境では CAN 通信は非対応**です．CAN を使用する場合は Linux 環境（`make` コマンド）を利用してください．

---

## コマンドの実行場所について

このガイドでは，コマンドを実行する場所を以下の表記で統一しています．

| 表記 | 実行場所 |
|---|---|
| **PowerShell** | Windows PowerShell（通常権限）|
| **PowerShell（管理者）** | Windows PowerShell（管理者として実行）|
| **コンテナ内** | `.\run.ps1 shell` でコンテナに入った後の bash |

各コードブロックの先頭行にコメントで実行場所を明記しています．

---

## 1. システム要件

| 項目 | 要件 |
|---|---|
| OS | Windows 10 バージョン 2004 以降（Build 19041+）または Windows 11 |
| RAM | 8 GB 以上（16 GB 推奨） |
| ストレージ | 空き 40 GB 以上 |
| CPU | 仮想化対応（Intel VT-x / AMD-V が BIOS で有効） |

> **仮想化の確認**: タスクマネージャー → パフォーマンス → CPU →「仮想化: 有効」になっていること．

---

## 2. WSL2 の有効化

Docker Desktop の動作に WSL2 が必要です．管理者権限の PowerShell を開いて実行します．

```powershell
# 実行場所: PowerShell（管理者）

wsl --install
wsl --set-default-version 2
```

> `wsl --install` 実行後に再起動を求められたら再起動してください．

---

## 3. Git for Windows のインストール・設定

[公式サイト](https://git-scm.com/download/win)から最新版をダウンロードしてインストールします．

インストール時の推奨オプション:

| 設定項目 | 推奨値 |
|---|---|
| PATH 環境 | **Git from the command line and also from 3rd-party software** |
| 改行コード変換 | **Checkout as-is, commit as-is** |

### Git の初期設定

```powershell
# 実行場所: PowerShell

# 改行コード変換を無効化（シェルスクリプトの LF を保持するために必須）
git config --global core.autocrlf false
```

> **重要**: `core.autocrlf false` を設定しないと `.sh` ファイルが CRLF になり，  
> Docker コンテナ内で実行エラーが発生します．

---

## 4. Docker Desktop のインストール・設定

[公式サイト](https://www.docker.com/products/docker-desktop/)から「Docker Desktop for Windows」をダウンロードしてインストールします．

### セットアップ

1. インストール後，Docker Desktop を起動
2. Settings → General → **「Use the WSL 2 based engine」** にチェックが入っていること
3. Settings → Resources → **WSL Integration** で Ubuntu を有効化

### 動作確認

```powershell
# 実行場所: PowerShell

docker version
docker compose version
```

---

## 5. VcXsrv のインストール・設定（GUI 使用時）

RViz2・Gazebo などの GUI を使うには，Windows 側で X サーバーを動かす必要があります．

[SourceForge](https://sourceforge.net/projects/vcxsrv/)から最新版をダウンロードしてインストールします．

### 起動設定

スタートメニューから **XLaunch** を開き，以下の順に設定します．

1. **Display settings**: `Multiple windows`，Display number: `0`
2. **Session type**: `Start no client`
3. **Extra settings**:
   - `Clipboard` にチェック
   - **`Disable access control` にチェック** ← 重要
4. **Finish** をクリックして起動

> **自動起動設定（任意）**: 設定後「Save configuration」で `config.xlaunch` を保存し，  
> スタートアップフォルダ（`shell:startup`）に配置すると起動時に自動で立ち上がります．

### Windows ファイアウォールの設定

VcXsrv 初回起動時にファイアウォールの許可ダイアログが出た場合，**「プライベートネットワーク」と「パブリックネットワーク」の両方を許可**してください．

---

## 6. リポジトリのクローン

```powershell
# 実行場所: PowerShell

git clone <リポジトリURL>
cd ros2_docker_ws
```

---

## 7. 初回セットアップ

### PowerShell の実行ポリシー設定

```powershell
# 実行場所: PowerShell

Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### Docker イメージのビルド

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 build
```

初回は数分かかります．

---

## 8. 基本的な使い方

すべてのコマンドはリポジトリのルートで `.\run.ps1 <コマンド>` の形式で実行します．

### コンテナの起動・停止

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 up        # コンテナをバックグラウンドで起動
.\run.ps1 shell     # 実行中コンテナの bash に入る
.\run.ps1 down      # コンテナを停止
```

### colcon ビルド

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

# src/ にパッケージを配置後
.\run.ps1 rosdep-install        # 依存パッケージをインストール
.\run.ps1 colcon-build          # ビルド

# 特定パッケージのみ
.\run.ps1 colcon-build-pkg -Pkg my_package
```

### GUI ツール（RViz2 / Gazebo）

XLaunch が起動している状態で実行します．

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 rviz2    # RViz2 を起動
.\run.ps1 gazebo   # Gazebo を起動
```

### ジョイスティック

ジョイスティックを使う場合は先に [セクション 10](#10-ジョイスティックの使い方) の usbipd-win アタッチを完了してください．

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 joy
```

### rosbag2

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

# 全トピックを録画
.\run.ps1 bag-record

# 特定トピックを録画
.\run.ps1 bag-record -Topics "/topic1 /topic2"

# 再生（通常速度）
.\run.ps1 bag-play -Bag my_bag_dir

# 0.5倍速で再生
.\run.ps1 bag-play -Bag my_bag_dir -Rate 0.5

# メタ情報確認
.\run.ps1 bag-info -Bag my_bag_dir

# 一覧表示
.\run.ps1 bag-list
```

### DDS 通信について

Windows の Docker ブリッジネットワーク環境では UDP マルチキャスト（DDS デフォルト）が制限されます．  
本環境では `docker-compose.windows.yml` の設定により以下を行っています:

- `RMW_IMPLEMENTATION=rmw_fastrtps_cpp` を設定
- UDP ポート 7400〜7500 を公開

コンテナ内の Node 間通信は問題なく動作します．

### コマンド一覧

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 help
```

---

## 9. USB デバイスのパススルー（usbipd-win）

Windows では Docker コンテナに USB デバイスを直接渡せないため，**usbipd-win** を使用して WSL2 経由でコンテナにパススルーします．

### 9-1. usbipd-win のインストール

```powershell
# 実行場所: PowerShell（管理者）

winget install usbipd
```

または [GitHub](https://github.com/dorssel/usbipd-win) から最新のインストーラーをダウンロードしてインストールします．  
インストール後，PowerShell を再起動してください．

### 9-2. Docker Desktop の WSL Integration 確認

Docker Desktop の Settings → Resources → **WSL Integration** で，使用する WSL2 ディストリビューション（通常は Ubuntu）が有効になっていることを確認します．

### 9-3. USB デバイスのアタッチ手順（毎回必要）

USB デバイスを PC に接続した後，**管理者権限の PowerShell** で以下を実行します．

**ステップ 1: 接続されている USB デバイスを確認**

```powershell
# 実行場所: PowerShell（管理者）

usbipd list
```

**ステップ 2: デバイスをバインド（初回のみ）**

```powershell
# 実行場所: PowerShell（管理者）

usbipd bind --busid <BUSID>
```

**ステップ 3: WSL2 にアタッチ**

```powershell
# 実行場所: PowerShell（管理者）

usbipd attach --wsl --busid <BUSID>
```

### 9-4. docker-compose.windows.yml のデバイス設定を有効化

`docker/docker-compose.windows.yml` を開き，シリアルデバイスのコメントを外します．

```yaml
volumes:
  # 以下のコメントを解除（デバイスに合わせて変更）:
  - /dev/ttyUSB0:/dev/ttyUSB0
  # - /dev/ttyACM0:/dev/ttyACM0
```

### 9-5. コンテナを再起動して反映

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 down
.\run.ps1 up
```

### 9-6. アタッチの解除

```powershell
# 実行場所: PowerShell（管理者）

usbipd detach --busid <BUSID>
```

> **注意**: コンテナを再起動した場合や PC を再起動した場合は，ステップ 3（`usbipd attach`）を再度実行する必要があります．バインド（ステップ 2）は再実行不要です．

---

## 10. ジョイスティックの使い方

ゲームパッドやジョイスティックも usbipd-win 経由でコンテナに渡せます．

### 10-1. usbipd-win でジョイスティックをアタッチ

[セクション 9-1〜9-3](#9-usb-デバイスのパススルーusbipd-win) と同じ手順で，ジョイスティックの BUSID を WSL2 にアタッチします．

```powershell
# 実行場所: PowerShell（管理者）

usbipd list
usbipd bind --busid <BUSID>    # 初回のみ
usbipd attach --wsl --busid <BUSID>
```

### 10-2. docker-compose.windows.yml の有効化

`docker/docker-compose.windows.yml` の `/dev/input` 行をアンコメントします（デフォルトはコメントアウト）．

```yaml
volumes:
  # Joystick via usbipd-win (uncomment after attaching device):
  - /dev/input:/dev/input
```

その後，コンテナを再起動して設定を反映させます．

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 down
.\run.ps1 up
```

### 10-3. joy ノードの起動

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 joy
```

コマンド実行時にジョイスティックデバイスの存在チェックが自動で行われ，デバイスが見つからない場合は警告を表示します．

### 10-4. トピックの確認

別の PowerShell ウィンドウを開いてコンテナに入り，`/joy` トピックを確認します．

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 shell-new
```

```bash
# 実行場所: コンテナ内

ros2 topic echo /joy
```

---

## 11. シリアル通信の設定

[セクション 9](#9-usb-デバイスのパススルーusbipd-win) の USB パススルー（`usbipd attach`）が完了していることが前提です．

### デバイスの確認

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 serial-list
```

### シリアルモニタ（minicom）

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 serial-monitor -Port /dev/ttyUSB0 -Baud 115200
```

minicom 操作:
- `Ctrl+A` → `Z`: ヘルプ
- `Ctrl+A` → `X`: 終了

### よく使われるデバイスとドライバー

| デバイス | チップ | Windows ドライバー |
|---------|-------|-------------------|
| 多くの安価な Arduino 互換 | CH340 | [CH341SER.EXE](http://www.wch-ic.com/downloads/CH341SER_EXE.html) |
| FTDI 製品 | FT232 | 自動インストール（Windows Update） |
| Arduino Uno/Mega | ATmega16U2 | 自動インストール |
| Arduino Leonardo/Micro | ATmega32U4 (CDC) | 自動インストール |

---

## 12. トラブルシューティング

### Docker が起動しない

- Docker Desktop が起動しているか確認（タスクバーの Docker アイコン）
- WSL2 が正しく設定されているか確認:

```powershell
# 実行場所: PowerShell

wsl --status
```

### GUI（RViz2/Gazebo）が表示されない

1. XLaunch が起動しているか確認（タスクバーに X のアイコン）
2. XLaunch 起動時の「Disable access control」が有効か確認
3. Windows ファイアウォールで VcXsrv が許可されているか確認
4. コンテナ内で DISPLAY を確認:

```powershell
# 実行場所: PowerShell（リポジトリのルートディレクトリで実行）

.\run.ps1 shell
```

```bash
# 実行場所: コンテナ内

echo $DISPLAY   # → host.docker.internal:0.0
```

### `.\run.ps1` がスクリプト実行エラーになる

```powershell
# 実行場所: PowerShell

Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### シェルスクリプトで `\r` エラーが発生する

```powershell
# 実行場所: PowerShell

git config core.autocrlf
# false であることを確認．false でない場合:
git config --global core.autocrlf false
# リポジトリを再クローン
```

### `docker: Error response from daemon: Ports are not available`

使用するポートが他のアプリケーションで占有されています．

```powershell
# 実行場所: PowerShell

netstat -ano | findstr :7400
```

### USB デバイスが認識されない（usbipd-win）

```powershell
# 実行場所: PowerShell（管理者）

usbipd list
usbipd detach --busid <BUSID>
usbipd attach --wsl --busid <BUSID>
```

### コンテナ内で `ros2 command not found`

ROS2 の setup.bash がソースされていません:

```bash
# 実行場所: コンテナ内

source /opt/ros/humble/setup.bash
echo $ROS_DISTRO   # humble が返れば OK
```

`.bashrc` に設定が含まれているはずです．対話シェルで起動しているか確認してください．
