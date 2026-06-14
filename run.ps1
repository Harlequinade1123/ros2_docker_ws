<#
.SYNOPSIS
    ROS2 Docker 開発環境 - Windows PowerShell コマンドランナー

.DESCRIPTION
    Ubuntu/Linux 環境の make コマンドに相当するWindows向けスクリプトです。
    WSL2 + Docker Desktop 環境での使用を想定しています。

.EXAMPLE
    .\run.ps1 build
    .\run.ps1 up
    .\run.ps1 shell
    .\run.ps1 colcon-build
    .\run.ps1 bag-record -Topics "-a"
    .\run.ps1 bag-play -Bag my_bag
    .\run.ps1 serial-list
    .\run.ps1 help
#>

param(
    [Parameter(Position=0)]
    [string]$Command = "help",

    [string]$Pkg    = "",
    [string]$Bag    = "",
    [string]$Topics = "-a",
    [string]$Rate   = "1.0",
    [string]$Iface  = "can0",
    [string]$Bitrate = "500000",
    [string]$Id     = "123",
    [string]$Data   = "11.22.33.44",
    [string]$Port   = "/dev/ttyUSB0",
    [string]$Baud   = "115200"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ComposeFile = "docker\docker-compose.windows.yml"

# ─── Helper functions ────────────────────────────────────────

function Invoke-Compose {
    param([string[]]$Args)
    docker compose -f $ComposeFile @Args
}

function Invoke-InRos {
    param([string]$Cmd)
    Invoke-Compose @("exec", "ros2", "bash", "-c", $Cmd)
}

function Test-VcXsrv {
    $proc = Get-Process -Name "vcxsrv" -ErrorAction SilentlyContinue
    if (-not $proc) {
        Write-Warning "VcXsrv が起動していません。GUI アプリケーションを表示するには VcXsrv を起動してください。"
        Write-Warning "参照: docs\windows-setup.md"
    }
}

function Test-UsbIpdJoystick {
    $result = wsl --exec ls /dev/input/js0 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "ジョイスティックデバイスが見つかりません。usbipd-win でデバイスをアタッチしてください。"
    }
}

# ─── Commands ───────────────────────────────────────────────

switch ($Command) {

    # Docker
    "build" {
        Write-Host "Docker イメージをビルドします..." -ForegroundColor Cyan
        Invoke-Compose @("build")
    }

    "up" {
        Test-VcXsrv
        Write-Host "コンテナを起動します..." -ForegroundColor Cyan
        Invoke-Compose @("up", "-d")
    }

    "down" {
        Write-Host "コンテナを停止します..." -ForegroundColor Cyan
        Invoke-Compose @("down")
    }

    "shell" {
        Invoke-Compose @("exec", "ros2", "bash")
    }

    "shell-new" {
        docker exec -it ros2_dev bash
    }

    # Colcon
    "colcon-build" {
        Write-Host "全パッケージをビルドします..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd ~/ros2_ws && colcon build --symlink-install"
    }

    "colcon-build-pkg" {
        if (-not $Pkg) { Write-Error "-Pkg パラメータが必要です。例: .\run.ps1 colcon-build-pkg -Pkg my_package"; exit 1 }
        Write-Host "パッケージ '$Pkg' をビルドします..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd ~/ros2_ws && colcon build --symlink-install --packages-select $Pkg"
    }

    "colcon-clean" {
        Write-Host "ビルド成果物を削除します..." -ForegroundColor Yellow
        Invoke-InRos "rm -rf ~/ros2_ws/build ~/ros2_ws/install ~/ros2_ws/log"
    }

    "colcon-test" {
        Write-Host "テストを実行します..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd ~/ros2_ws && colcon test"
    }

    # ROS
    "rosdep-install" {
        Write-Host "ROS パッケージ依存関係をインストールします..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd ~/ros2_ws && rosdep install --from-paths src --ignore-src -r -y"
    }

    "rviz2" {
        Test-VcXsrv
        Write-Host "RViz2 を起動します..." -ForegroundColor Cyan
        Invoke-InRos "rviz2"
    }

    "gazebo" {
        Test-VcXsrv
        Write-Host "Gazebo を起動します..." -ForegroundColor Cyan
        Invoke-InRos "gazebo --verbose"
    }

    # rosbag2
    "bag-record" {
        Write-Host "トピックを記録します: $Topics" -ForegroundColor Cyan
        Invoke-InRos "cd ~/bags && ros2 bag record $Topics"
    }

    "bag-play" {
        if (-not $Bag) { Write-Error "-Bag パラメータが必要です。例: .\run.ps1 bag-play -Bag my_bag"; exit 1 }
        Write-Host "バッグを再生します: $Bag (rate=$Rate)" -ForegroundColor Cyan
        Invoke-InRos "ros2 bag play ~/bags/$Bag --rate $Rate"
    }

    "bag-info" {
        if (-not $Bag) { Write-Error "-Bag パラメータが必要です。例: .\run.ps1 bag-info -Bag my_bag"; exit 1 }
        Invoke-InRos "ros2 bag info ~/bags/$Bag"
    }

    "bag-list" {
        Invoke-InRos "ls -lh ~/bags/"
    }

    # CAN (Linux/WSL2 のみサポート)
    "can-up" {
        Write-Warning "CAN インターフェースの操作は Windows (Docker ブリッジネットワーク) ではサポートされていません。"
        Write-Warning "Ubuntu/Linux 環境で 'make can-up' を使用してください。"
    }

    "can-down" {
        Write-Warning "CAN インターフェースの操作は Windows ではサポートされていません。"
    }

    "can-dump" {
        Write-Warning "CAN インターフェースの操作は Windows ではサポートされていません。"
    }

    "can-status" {
        Write-Warning "CAN インターフェースの操作は Windows ではサポートされていません。"
    }

    "can-send" {
        Write-Warning "CAN インターフェースの操作は Windows ではサポートされていません。"
    }

    # Serial
    "serial-list" {
        Write-Host "シリアルポートを一覧表示します..." -ForegroundColor Cyan
        Invoke-InRos "ls -la /dev/ttyUSB* /dev/ttyACM* 2>/dev/null || echo 'シリアルデバイスが見つかりません (usbipd-win でアタッチしてください)'"
    }

    "serial-monitor" {
        Write-Host "シリアルモニターを開きます: $Port @ $Baud bps" -ForegroundColor Cyan
        Invoke-InRos "minicom -D $Port -b $Baud"
    }

    # Joystick
    "joy" {
        Test-UsbIpdJoystick
        Write-Host "ジョイスティックノードを起動します..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && ros2 run joy joy_node"
    }

    # Help
    { $_ -in "help", "-h", "--help", "" } {
        Write-Host ""
        Write-Host "ROS2 Docker 開発環境 - Windows PowerShell コマンドランナー" -ForegroundColor White
        Write-Host ""
        Write-Host "使い方: .\run.ps1 <コマンド> [オプション]" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "--- Docker ---" -ForegroundColor Cyan
        Write-Host "  build                    Docker イメージをビルド"
        Write-Host "  up                       コンテナをバックグラウンドで起動"
        Write-Host "  down                     コンテナを停止・削除"
        Write-Host "  shell                    実行中コンテナにシェルで入る"
        Write-Host "  shell-new                実行中コンテナに追加のシェルで入る"
        Write-Host ""
        Write-Host "--- Colcon ---" -ForegroundColor Cyan
        Write-Host "  colcon-build             全パッケージをビルド"
        Write-Host "  colcon-build-pkg -Pkg X  パッケージ X のみビルド"
        Write-Host "  colcon-clean             ビルド成果物を削除"
        Write-Host "  colcon-test              テストを実行"
        Write-Host ""
        Write-Host "--- ROS ---" -ForegroundColor Cyan
        Write-Host "  rosdep-install           依存パッケージをインストール"
        Write-Host "  rviz2                    RViz2 を起動 (要 VcXsrv)"
        Write-Host "  gazebo                   Gazebo を起動 (要 VcXsrv)"
        Write-Host ""
        Write-Host "--- rosbag2 ---" -ForegroundColor Cyan
        Write-Host "  bag-record [-Topics X]   トピックを記録 (デフォルト: -a 全て)"
        Write-Host "  bag-play -Bag X [-Rate R] バッグを再生"
        Write-Host "  bag-info -Bag X          バッグ情報を表示"
        Write-Host "  bag-list                 バッグファイル一覧"
        Write-Host ""
        Write-Host "--- Serial ---" -ForegroundColor Cyan
        Write-Host "  serial-list              シリアルポート一覧"
        Write-Host "  serial-monitor [-Port X] [-Baud B]  シリアルモニター"
        Write-Host ""
        Write-Host "--- CAN (Linux のみ) ---" -ForegroundColor Cyan
        Write-Host "  can-up / can-down / can-dump / can-status / can-send"
        Write-Host "  ※ Windows では SocketCAN はサポートされません"
        Write-Host ""
        Write-Host "--- ジョイスティック ---" -ForegroundColor Cyan
        Write-Host "  joy                      joy_node を起動 (usbipd-win でアタッチ後)"
        Write-Host ""
        Write-Host "詳細: docs\windows-setup.md" -ForegroundColor Gray
        Write-Host ""
    }

    default {
        Write-Error "不明なコマンド: $Command`n'.\run.ps1 help' でコマンド一覧を確認してください。"
        exit 1
    }
}
