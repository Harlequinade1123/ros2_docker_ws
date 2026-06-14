# Windows セットアップガイド

ROS2 Docker 開発環境を Windows (WSL2 + Docker Desktop) で使用するための詳細セットアップガイドです。

## システム要件

- Windows 10 Build 19041 以降、または Windows 11
- RAM: 8GB 以上（16GB 推奨）
- ストレージ: 40GB 以上の空き容量
- BIOS で仮想化 (Intel VT-x / AMD-V) が有効になっていること

---

## 1. WSL2 の有効化

### PowerShell を管理者権限で起動し、WSL2 を有効化

```powershell
wsl --install
```

再起動後、Ubuntu がインストールされます。Ubuntu の初回起動でユーザー名とパスワードを設定してください。

### WSL バージョンの確認

```powershell
wsl --list --verbose
# VERSION が 2 になっていることを確認
```

### バージョンが 1 の場合

```powershell
wsl --set-version Ubuntu 2
wsl --set-default-version 2
```

---

## 2. Git for Windows のインストール

[Git for Windows](https://gitforwindows.org/) をインストールしてください。

**重要**: インストール時に以下を設定してください：

- `core.autocrlf` = `false`（またはインストール後に設定）

```powershell
git config --global core.autocrlf false
```

この設定を行わないと、シェルスクリプト（`.sh` ファイル）の改行コードが CRLF になり、コンテナ内で実行エラーが発生します。

---

## 3. Docker Desktop のインストール

1. [Docker Desktop for Windows](https://docs.docker.com/desktop/install/windows-install/) をダウンロードしてインストール
2. インストール後、Docker Desktop を起動
3. **Settings → Resources → WSL Integration** で使用する WSL ディストリビューション（Ubuntu）を有効にする
4. **Apply & Restart** をクリック

### 動作確認

PowerShell で：

```powershell
docker --version
docker compose version
docker run hello-world
```

---

## 4. VcXsrv（X サーバー）のインストール

RViz2 や Gazebo などの GUI アプリケーションを Windows で表示するために X サーバーが必要です。

1. [VcXsrv](https://sourceforge.net/projects/vcxsrv/) をダウンロードしてインストール
2. **XLaunch** を起動（スタートメニューから検索）
3. 以下の設定で起動する：
   - Display settings: **Multiple windows**
   - Display number: **0**
   - Start no client: **チェック**
   - Extra settings:
     - **Disable access control** にチェック ← 重要
     - **Native opengl** のチェックを外す（Gazebo の場合）
4. **Save configuration** で設定を保存し、スタートアップに登録する

### ファイアウォールの設定

VcXsrv の初回起動時に Windows ファイアウォールのダイアログが表示されます。  
**プライベートネットワーク** と **パブリックネットワーク** の両方にチェックを入れて許可してください。

---

## 5. リポジトリのクローン

PowerShell で：

```powershell
git clone <repository-url> ros2_docker_ws
cd ros2_docker_ws
```

---

## 6. 初期セットアップ

### Docker イメージのビルド

```powershell
.\run.ps1 build
```

初回ビルドは 5〜20 分程度かかります。

### コンテナの起動

VcXsrv を起動してから：

```powershell
.\run.ps1 up
```

### シェルで入る

```powershell
.\run.ps1 shell
```

---

## 7. 基本的な使い方

### コンテナのライフサイクル

```powershell
.\run.ps1 up       # 起動
.\run.ps1 shell    # シェルで入る
.\run.ps1 down     # 停止
```

### colcon ビルド

```powershell
# 依存パッケージのインストール
.\run.ps1 rosdep-install

# 全パッケージをビルド
.\run.ps1 colcon-build

# 特定パッケージのみビルド
.\run.ps1 colcon-build-pkg -Pkg my_package

# ビルド成果物を削除
.\run.ps1 colcon-clean
```

### GUI アプリケーション

VcXsrv が起動している状態で：

```powershell
.\run.ps1 rviz2    # RViz2
.\run.ps1 gazebo   # Gazebo
```

### rosbag2

```powershell
# 全トピックを記録
.\run.ps1 bag-record

# 特定トピックを記録
.\run.ps1 bag-record -Topics "/topic1 /topic2"

# バッグを再生
.\run.ps1 bag-play -Bag my_bag_dir

# 2倍速で再生
.\run.ps1 bag-play -Bag my_bag_dir -Rate 2.0

# バッグ情報
.\run.ps1 bag-info -Bag my_bag_dir

# バッグ一覧
.\run.ps1 bag-list
```

---

## 8. usbipd-win による USB デバイスのパススルー

Windows の USB デバイス（シリアル、ジョイスティックなど）を WSL2/Docker に渡すには **usbipd-win** が必要です。

### usbipd-win のインストール

[usbipd-win リリースページ](https://github.com/dorssel/usbipd-win/releases) から最新の `.msi` をダウンロードしてインストールしてください。

インストール後、PowerShell を**再起動**してください。

---

## 9. ジョイスティック（usbipd-win）

### デバイスのバインドとアタッチ

```powershell
# 接続中の USB デバイスを一覧表示
usbipd list
# BUSID と説明で対象デバイスを確認（例: 2-3  Xbox Controller）

# 初回のみ：デバイスをバインド（管理者権限で実行）
usbipd bind --busid 2-3

# WSL2 にアタッチ（毎回必要）
usbipd attach --wsl --busid 2-3
```

### 動作確認

```powershell
# WSL2 でデバイスを確認
wsl ls /dev/input/js*
# /dev/input/js0 等が表示されれば成功
```

### コンテナ内での確認

```powershell
.\run.ps1 up

# joy_node を起動
.\run.ps1 joy

# 別 PowerShell ウィンドウでトピックを確認
.\run.ps1 shell-new
# コンテナ内:
ros2 topic echo /joy
```

### デバイスのデタッチ（作業終了後）

```powershell
usbipd detach --busid 2-3
```

---

## 10. シリアル通信（usbipd-win）

### デバイスのアタッチ

USB シリアルデバイス（CH340, FTDI, Arduino 等）をアタッチします：

```powershell
usbipd list
# シリアルデバイスの BUSID を確認（例: 3-1  USB Serial Device (COM3)）

usbipd bind --busid 3-1    # 初回のみ、管理者権限
usbipd attach --wsl --busid 3-1
```

### docker-compose.windows.yml の設定

`docker/docker-compose.windows.yml` でシリアルデバイスのマウントを有効にします：

```yaml
volumes:
  # 以下のコメントを解除（デバイスに合わせて変更）:
  - /dev/ttyUSB0:/dev/ttyUSB0
  # - /dev/ttyACM0:/dev/ttyACM0
```

コンテナを再起動：

```powershell
.\run.ps1 down
.\run.ps1 up
```

### シリアル通信の確認

```powershell
.\run.ps1 serial-list
.\run.ps1 serial-monitor -Port /dev/ttyUSB0 -Baud 115200
```

### よく使われるデバイスとドライバー

| デバイス | チップ | Windows ドライバー |
|---------|-------|-------------------|
| 多くの安価な Arduino 互換 | CH340 | [CH341SER.EXE](http://www.wch-ic.com/downloads/CH341SER_EXE.html) |
| FTDI 製品 | FT232 | 自動インストール（Windows Update） |
| Arduino Uno/Mega | ATmega16U2 | 自動インストール |
| Arduino Leonardo/Micro | ATmega32U4 (CDC) | 自動インストール |

---

## 11. CAN 通信について

Windows および Docker ブリッジネットワークでは **SocketCAN はサポートされていません**。

CAN 通信を使用する場合は Ubuntu/Linux 環境を使用してください（[ubuntu-setup.md](ubuntu-setup.md) 参照）。

Windows 環境での代替手段：
- USB-CAN アダプタのベンダー製 Windows ドライバを使用
- WSL2 で usbipd-win を使いデバイスを渡し、Linux 側で SocketCAN を使用（カーネルモジュールのサポートが必要）

---

## 12. DDS 通信について

ROS2 は DDS（Data Distribution Service）を使って Node 間通信を行います。  
Windows の Docker ブリッジネットワーク環境では UDP マルチキャスト（DDS デフォルト）が制限されます。

本環境では `docker-compose.windows.yml` の設定により以下を行っています：

- `RMW_IMPLEMENTATION=rmw_fastrtps_cpp` を設定
- UDP ポート 7400〜7500 を公開

コンテナ内の Node 間通信は問題なく動作します。  
ホストとコンテナ間の通信が必要な場合は、FastDDS の unicast 設定（`FASTRTPS_DEFAULT_PROFILES_FILE`）を検討してください。

---

## トラブルシューティング

### Docker が起動しない

1. Docker Desktop が起動しているか確認
2. WSL2 バックエンドが有効か確認: Docker Desktop → Settings → General → "Use WSL 2 based engine" にチェック
3. WSL2 が動作しているか: `wsl --status`

### GUI が表示されない（RViz2, Gazebo）

1. VcXsrv が起動しているか確認（タスクトレイのアイコン）
2. "Disable access control" が有効か確認（XLaunch の設定）
3. ファイアウォールが VcXsrv のポートを許可しているか確認
4. `docker/docker-compose.windows.yml` の `DISPLAY` 設定を確認：
   ```yaml
   - DISPLAY=host.docker.internal:0.0
   ```

### スクリプトが実行できない（`.\run.ps1 : このシステムではスクリプトの実行が無効になっています`）

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### シェルスクリプトで `\r` エラーが発生する

```powershell
# git の改行設定を確認
git config core.autocrlf
# false であることを確認

# false でない場合
git config --global core.autocrlf false

# リポジトリを再クローン
git clone <repository-url> ros2_docker_ws_new
```

### `docker: Error response from daemon: Ports are not available`

使用するポートが他のアプリケーションで占有されています。

```powershell
# ポートを使用しているプロセスを確認
netstat -ano | findstr :7400
```

### usbipd でデバイスが認識されない

1. usbipd-win が最新版か確認
2. 管理者権限で PowerShell を起動して `usbipd bind` を実行
3. デバイスのドライバーが正しくインストールされているか確認（デバイスマネージャー）
4. WSL2 が起動しているか確認: `wsl --status`

### `wsl: コマンドが見つかりません`

WSL2 がインストールされていません。PowerShell を**管理者権限**で起動し：

```powershell
wsl --install
```

実行後、再起動してください。

### コンテナ内で `ros2 command not found`

ROS2 の setup.bash がソースされていません：

```bash
source /opt/ros/humble/setup.bash
# または
echo $ROS_DISTRO  # humble が返れば OK
```

`.bashrc` に設定が含まれているはずです。対話シェルで起動しているか確認してください。
