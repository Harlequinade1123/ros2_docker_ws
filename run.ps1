<#
.SYNOPSIS
    ROS2 Docker workspace - Windows PowerShell command runner

.DESCRIPTION
    Windows equivalent of the Linux Makefile.
    Designed for use with WSL2 + Docker Desktop.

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
    [double]$Rate   = 1.0,
    [string]$Iface  = "can0",
    [int]$Bitrate    = 1000000,
    [string]$Id     = "123",
    [string]$Data   = "11.22.33.44",
    [string]$Port   = "/dev/ttyUSB0",
    [int]$Baud      = 115200,
    [string]$JsDev  = "/dev/input/js0"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ComposeFile = "docker\docker-compose.windows.yml"

# ─── Helper functions ────────────────────────────────────────

function Invoke-Compose {
    param([string[]]$ComposeArgs)
    docker compose -f $ComposeFile @ComposeArgs
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

function Invoke-InRos {
    param([string]$Cmd)
    Invoke-Compose @("exec", "-u", "ros", "ros2", "bash", "-c", $Cmd)
}

function Test-VcXsrv {
    $proc = Get-Process -Name "vcxsrv" -ErrorAction SilentlyContinue
    if (-not $proc) {
        Write-Warning "VcXsrv is not running. Start VcXsrv before using GUI tools (RViz2/Gazebo)."
        Write-Warning "Setup guide: docs\windows-setup.md"
    }
}

function Test-UsbIpdJoystick {
    param([string]$Dev = "/dev/input/js0")
    $result = wsl -- test -e $Dev 2>$null
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Joystick device ($Dev) not found in WSL2."
        Write-Warning "Steps: 1) Run 'usbipd list' to find the device bus ID"
        Write-Warning "       2) Run 'usbipd attach --wsl --busid <ID>' to attach it"
        Write-Warning "       3) Re-run this command"
    }
}

# ─── Commands ───────────────────────────────────────────────

switch ($Command) {

    # Docker
    "build" {
        Write-Host "Building Docker image..." -ForegroundColor Cyan
        Invoke-Compose @("build")
    }

    "up" {
        Test-VcXsrv
        New-Item -ItemType Directory -Force -Path "bags", "ros2_ws\src" | Out-Null
        Write-Host "Starting container..." -ForegroundColor Cyan
        Invoke-Compose @("up", "-d")
    }

    "down" {
        Write-Host "Stopping container..." -ForegroundColor Cyan
        Invoke-Compose @("down")
    }

    "shell" {
        Invoke-Compose @("exec", "-u", "ros", "ros2", "bash")
    }

    "shell-new" {
        docker exec -it -u ros ros2_dev bash
    }

    # Colcon
    "colcon-build" {
        Write-Host "Building all packages..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && colcon build --symlink-install"
    }

    "colcon-build-pkg" {
        if (-not $Pkg) { Write-Error "Usage: .\run.ps1 colcon-build-pkg -Pkg <package_name>"; exit 1 }
        Write-Host "Building package '$Pkg'..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && colcon build --symlink-install --packages-select $Pkg"
    }

    "colcon-clean" {
        Write-Host "Removing build artifacts..." -ForegroundColor Yellow
        Invoke-InRos "rm -rf /home/ros/ros2_ws/build /home/ros/ros2_ws/install /home/ros/ros2_ws/log"
    }

    "colcon-test" {
        Write-Host "Running tests..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && colcon test"
    }

    # ROS
    "rosdep-install" {
        Write-Host "Installing ROS package dependencies..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && rosdep install --from-paths src --ignore-src -r -y"
    }

    "rviz2" {
        Test-VcXsrv
        Write-Host "Launching RViz2..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && rviz2"
    }

    "gazebo" {
        Test-VcXsrv
        Write-Host "Launching Gazebo..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && gazebo --verbose"
    }

    # rosbag2
    "bag-record" {
        Write-Host "Recording topics: $Topics" -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && cd /home/ros/bags && ros2 bag record $Topics"
    }

    "bag-play" {
        if (-not $Bag) { Write-Error "Usage: .\run.ps1 bag-play -Bag <filename> [-Rate <speed>]"; exit 1 }
        Write-Host "Playing bag: $Bag (rate=$Rate)" -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && ros2 bag play /home/ros/bags/$Bag --rate $Rate"
    }

    "bag-info" {
        if (-not $Bag) { Write-Error "Usage: .\run.ps1 bag-info -Bag <filename>"; exit 1 }
        Invoke-InRos "source /opt/ros/humble/setup.bash && ros2 bag info /home/ros/bags/$Bag"
    }

    "bag-list" {
        Invoke-InRos "ls -lh /home/ros/bags/"
    }

    # CAN (Linux/WSL2 only)
    "can-up" {
        Write-Warning "CAN is not supported on Windows. Use 'make can-up' in a Linux environment."
    }

    "can-down" {
        Write-Warning "CAN is not supported on Windows. Use 'make can-down' in a Linux environment."
    }

    "can-dump" {
        Write-Warning "CAN is not supported on Windows. Use 'make can-dump' in a Linux environment."
    }

    "can-status" {
        Write-Warning "CAN is not supported on Windows. Use 'make can-status' in a Linux environment."
    }

    "can-send" {
        Write-Warning "CAN is not supported on Windows. Use 'make can-send' in a Linux environment."
    }

    # Serial
    "serial-list" {
        Write-Host "Listing serial ports..." -ForegroundColor Cyan
        Invoke-InRos "ls -la /dev/ttyUSB* /dev/ttyACM* /dev/ttyS* || echo '(no serial devices found — attach via usbipd-win)'"
    }

    "serial-monitor" {
        Write-Host "Opening serial monitor: $Port @ $Baud bps" -ForegroundColor Cyan
        Invoke-InRos "minicom -D $Port -b $Baud"
    }

    # Joystick
    "joy" {
        Test-UsbIpdJoystick -Dev $JsDev
        Write-Host "Launching joy_node..." -ForegroundColor Cyan
        Invoke-InRos "source /opt/ros/humble/setup.bash && ros2 run joy joy_node --ros-args -p device:=$JsDev"
    }

    # Help
    { $_ -in "help", "-h", "--help", "" } {
        Write-Host ""
        Write-Host "ROS2 Humble Docker - Windows command runner (run.ps1)" -ForegroundColor White
        Write-Host ""
        Write-Host "Usage: .\run.ps1 <command> [options]" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "--- Docker ---" -ForegroundColor Cyan
        Write-Host "  build                    Build the Docker image"
        Write-Host "  up                       Start the container in the background"
        Write-Host "  down                     Stop and remove the container"
        Write-Host "  shell                    Open a bash shell in the running container"
        Write-Host "  shell-new                Open an additional bash shell"
        Write-Host ""
        Write-Host "--- Colcon ---" -ForegroundColor Cyan
        Write-Host "  colcon-build             Build all packages"
        Write-Host "  colcon-build-pkg -Pkg X  Build package X only"
        Write-Host "  colcon-clean             Remove build artifacts"
        Write-Host "  colcon-test              Run tests"
        Write-Host ""
        Write-Host "--- ROS ---" -ForegroundColor Cyan
        Write-Host "  rosdep-install           Install dependencies"
        Write-Host "  rviz2                    Launch RViz2 (requires VcXsrv)"
        Write-Host "  gazebo                   Launch Gazebo (requires VcXsrv)"
        Write-Host ""
        Write-Host "--- rosbag2 ---" -ForegroundColor Cyan
        Write-Host "  bag-record [-Topics X]   Record topics (default: -a all)"
        Write-Host "  bag-play -Bag X [-Rate R] Play a bag file"
        Write-Host "  bag-info -Bag X          Show bag metadata"
        Write-Host "  bag-list                 List bag files"
        Write-Host ""
        Write-Host "--- Serial ---" -ForegroundColor Cyan
        Write-Host "  serial-list              List serial ports"
        Write-Host "  serial-monitor [-Port X] [-Baud B]  Open serial monitor"
        Write-Host ""
        Write-Host "--- CAN (Linux only) ---" -ForegroundColor Cyan
        Write-Host "  can-up / can-down / can-dump / can-status / can-send"
        Write-Host "  Note: SocketCAN is not supported on Windows"
        Write-Host ""
        Write-Host "--- Joystick ---" -ForegroundColor Cyan
        Write-Host "  joy [-JsDev /dev/input/js0]  Launch joy_node (attach via usbipd-win first)"
        Write-Host ""
        Write-Host "Setup guide: docs\windows-setup.md" -ForegroundColor Gray
        Write-Host ""
    }

    default {
        Write-Error "Unknown command: '$Command'`nRun '.\run.ps1 help' to see available commands."
        exit 1
    }
}
