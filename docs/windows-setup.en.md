[日本語](windows-setup.md) | **English**

# Windows Setup Guide

Step-by-step instructions for running the ROS2 Humble Docker workspace on Windows.

---

## Table of Contents

1. [System Requirements](#1-system-requirements)
2. [Enable WSL2](#2-enable-wsl2)
3. [Install and Configure Git for Windows](#3-install-and-configure-git-for-windows)
4. [Install and Configure Docker Desktop](#4-install-and-configure-docker-desktop)
5. [Install and Configure VcXsrv (for GUI)](#5-install-and-configure-vcxsrv-for-gui)
6. [Clone the Repository](#6-clone-the-repository)
7. [Initial Setup](#7-initial-setup)
8. [Basic Usage](#8-basic-usage)
9. [USB Device Passthrough (usbipd-win)](#9-usb-device-passthrough-usbipd-win)
10. [Using a Joystick](#10-using-a-joystick)
11. [Serial Communication](#11-serial-communication)
12. [Troubleshooting](#12-troubleshooting)

> **CAN communication**: SocketCAN is a Linux kernel feature. The default WSL2 kernel does not include CAN modules, so **CAN communication is not supported on Windows**. Use the `make` commands in a Linux environment for CAN.

---

## Command Execution Location

This guide uses the following notation to indicate where each command should be run.

| Notation | Location |
|---|---|
| **PowerShell** | Windows PowerShell (normal privileges) |
| **PowerShell (Admin)** | Windows PowerShell (Run as Administrator) |
| **Inside container** | bash after entering via `.\run.ps1 shell` |

The first line of each code block indicates the execution location as a comment.

---

## 1. System Requirements

| Item | Requirement |
|---|---|
| OS | Windows 10 version 2004 or later (Build 19041+) or Windows 11 |
| RAM | 8 GB or more (16 GB recommended) |
| Storage | 40 GB free space or more |
| CPU | Virtualization-capable (Intel VT-x / AMD-V enabled in BIOS) |

> **Check virtualization**: Task Manager → Performance → CPU → confirm "Virtualization: Enabled".

---

## 2. Enable WSL2

WSL2 is required for Docker Desktop to function. Open an elevated PowerShell and run:

```powershell
# Location: PowerShell (Admin)

wsl --install
wsl --set-default-version 2
```

> Reboot if prompted after `wsl --install`.

---

## 3. Install and Configure Git for Windows

Download the latest version from the [official site](https://git-scm.com/download/win) and install.

Recommended options during installation:

| Setting | Recommended Value |
|---|---|
| PATH environment | **Git from the command line and also from 3rd-party software** |
| Line ending conversion | **Checkout as-is, commit as-is** |

### Initial Configuration

```powershell
# Location: PowerShell

# Disable line ending conversion (required to preserve LF in shell scripts)
git config --global core.autocrlf false
```

> **Important**: Without `core.autocrlf false`, `.sh` files will have CRLF line endings and fail to execute inside Docker containers.
> The repository's `.gitattributes` also enforces LF for `.sh` files, but setting the global option as well is recommended.

---

## 4. Install and Configure Docker Desktop

Download "Docker Desktop for Windows" from the [official site](https://www.docker.com/products/docker-desktop/) and install.

### Setup

1. Launch Docker Desktop after installation.
2. Settings → General → confirm **"Use the WSL 2 based engine"** is checked.
3. Settings → Resources → **WSL Integration** → enable your WSL2 distribution (usually Ubuntu).

### Verify

```powershell
# Location: PowerShell

docker version
docker compose version
```

---

## 5. Install and Configure VcXsrv (for GUI)

To use GUI tools such as RViz2 and Gazebo, you need to run an X server on the Windows side.

> **About WSLg**: Windows 11's WSLg works for apps launched directly from a WSL2 terminal, but **Docker containers started from PowerShell cannot access WSLg**. VcXsrv is required.

Download the latest version from [SourceForge](https://sourceforge.net/projects/vcxsrv/) and install.

### Launch Configuration

Open **XLaunch** from the Start menu and configure in the following order:

1. **Display settings**: `Multiple windows`, Display number: `0`
2. **Session type**: `Start no client`
3. **Extra settings**:
   - Check `Clipboard`
   - **Check `Disable access control`** ← important
4. Click **Finish** to launch.

> **Auto-start (optional)**: After configuring, click "Save configuration" to save `config.xlaunch`,
> then place it in the startup folder (`shell:startup`) to launch automatically at boot.

### Windows Firewall

If a firewall permission dialog appears on first launch, allow VcXsrv on **both "Private" and "Public" networks**.

---

## 6. Clone the Repository

```powershell
# Location: PowerShell

git clone <repository-url>
cd ros2_docker_ws
```

---

## 7. Initial Setup

### Set PowerShell Execution Policy

```powershell
# Location: PowerShell

Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### Build the Docker Image

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 build
```

This takes a few minutes the first time.

---

## 8. Basic Usage

All commands are run from the repository root as `.\run.ps1 <command>`.

### Starting and Stopping the Container

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 up        # start the container in the background
.\run.ps1 shell     # enter bash in the running container
.\run.ps1 down      # stop the container
```

### colcon Build

```powershell
# Location: PowerShell (run from the repository root directory)

# After placing packages in src/
.\run.ps1 rosdep-install              # install dependencies
.\run.ps1 colcon-build                # build all packages

# Build a specific package
.\run.ps1 colcon-build-pkg -Pkg my_package
```

### GUI Tools (RViz2 / Gazebo)

Make sure XLaunch is running before executing these.

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 rviz2    # Launch RViz2
.\run.ps1 gazebo   # Launch Gazebo
```

### Joystick

Complete the usbipd-win attach in [Section 10](#10-using-a-joystick) before using a joystick.

```powershell
# Location: PowerShell (run from the repository root directory)

# Default (/dev/input/js0)
.\run.ps1 joy

# Specify a device
.\run.ps1 joy -JsDev /dev/input/js1
```

### rosbag2

```powershell
# Location: PowerShell (run from the repository root directory)

# Record all topics
.\run.ps1 bag-record

# Record specific topics
.\run.ps1 bag-record -Topics "/topic1 /topic2"

# Play at normal speed
.\run.ps1 bag-play -Bag my_bag_dir

# Play at 0.5x speed
.\run.ps1 bag-play -Bag my_bag_dir -Rate 0.5

# Show metadata
.\run.ps1 bag-info -Bag my_bag_dir

# List files
.\run.ps1 bag-list
```

### DDS Communication

In Docker bridge network mode on Windows, UDP multicast (DDS default) is restricted.
This environment configures the following in `docker-compose.windows.yml`:

- `RMW_IMPLEMENTATION=rmw_fastrtps_cpp`
- UDP ports 7400–7500 exposed

Inter-node communication inside the container works without issues.

### Command Reference

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 help
```

---

## 9. USB Device Passthrough (usbipd-win)

On Windows, Docker containers cannot directly access USB devices. Use **usbipd-win** to pass them through to WSL2 and then into the container.

### 9-1. Install usbipd-win

```powershell
# Location: PowerShell (Admin)

winget install usbipd
```

Or download the latest installer from [GitHub](https://github.com/dorssel/usbipd-win).
Restart PowerShell after installation.

### 9-2. Check Docker Desktop WSL Integration

In Docker Desktop, go to Settings → Resources → **WSL Integration** and confirm that your WSL2 distribution (usually Ubuntu) is enabled.

### 9-3. Attach a USB Device (Required Each Session)

After connecting the USB device to your PC, run the following in an **elevated PowerShell**.

**Step 1: List connected USB devices**

```powershell
# Location: PowerShell (Admin)

usbipd list
```

**Step 2: Bind the device (first time only)**

```powershell
# Location: PowerShell (Admin)

usbipd bind --busid <BUSID>
```

**Step 3: Attach to WSL2**

```powershell
# Location: PowerShell (Admin)

usbipd attach --wsl --busid <BUSID>
```

### 9-4. Enable Device Configuration in docker-compose.windows.yml

Open `docker/docker-compose.windows.yml` and uncomment the serial device volume:

```yaml
volumes:
  # Uncomment after attaching serial device via usbipd-win:
  - /dev/ttyUSB0:/dev/ttyUSB0
  # - /dev/ttyACM0:/dev/ttyACM0
```

### 9-5. Restart the Container to Apply Changes

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 down
.\run.ps1 up
```

### 9-6. Detach the Device

```powershell
# Location: PowerShell (Admin)

usbipd detach --busid <BUSID>
```

> **Note**: After restarting the container or rebooting the PC, you must repeat Step 3 (`usbipd attach`). Step 2 (bind) does not need to be repeated.

---

## 10. Using a Joystick

Gamepads and joysticks can also be passed through to the container via usbipd-win.

### 10-1. Attach the Joystick via usbipd-win

Follow the same procedure as [Section 9-1 through 9-3](#9-usb-device-passthrough-usbipd-win) using the joystick's BUSID.

```powershell
# Location: PowerShell (Admin)

usbipd list
usbipd bind --busid <BUSID>    # first time only
usbipd attach --wsl --busid <BUSID>
```

### 10-2. Enable /dev/input in docker-compose.windows.yml

Uncomment the `/dev/input` line in `docker/docker-compose.windows.yml` (commented out by default).

```yaml
volumes:
  # Joystick via usbipd-win (uncomment after attaching device):
  - /dev/input:/dev/input
```

Then restart the container to apply the change.

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 down
.\run.ps1 up
```

### 10-3. Launch the joy Node

```powershell
# Location: PowerShell (run from the repository root directory)

# Default (/dev/input/js0)
.\run.ps1 joy

# Specify a device
.\run.ps1 joy -JsDev /dev/input/js1
```

When the command runs, `Test-UsbIpdJoystick` performs an automatic check and displays a warning with step-by-step instructions if the device is not found.

### 10-4. Verify the Topic

Open another PowerShell window, enter the container, and check the `/joy` topic.

```powershell
.\run.ps1 shell-new
```

```bash
# Inside container
ros2 topic echo /joy
```

---

## 11. Serial Communication

This section assumes that the USB passthrough in [Section 9](#9-usb-device-passthrough-usbipd-win) (`usbipd attach`) is already complete.

### Check the Device

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 serial-list
```

### Serial Monitor (minicom)

```powershell
# Location: PowerShell (run from the repository root directory)

.\run.ps1 serial-monitor -Port /dev/ttyUSB0 -Baud 115200
```

minicom controls:
- `Ctrl+A` → `Z`: help
- `Ctrl+A` → `X`: exit

### Common Devices and Drivers

| Device | Chip | Windows Driver |
|--------|------|----------------|
| Many cheap Arduino-compatible boards | CH340 | [CH341SER.EXE](http://www.wch-ic.com/downloads/CH341SER_EXE.html) |
| FTDI products | FT232 | Auto-installed (Windows Update) |
| Arduino Uno/Mega | ATmega16U2 | Auto-installed |
| Arduino Leonardo/Micro | ATmega32U4 (CDC) | Auto-installed |

---

## 12. Troubleshooting

### Docker Won't Start

- Check that Docker Desktop is running (Docker icon in the taskbar).
- Verify WSL2 is configured correctly:
  ```powershell
  # Location: PowerShell
  wsl --status
  ```

### GUI (RViz2/Gazebo) Does Not Display

1. Check that XLaunch is running (X icon in the taskbar).
2. Confirm "Disable access control" was checked when launching XLaunch.
3. Confirm VcXsrv is allowed through Windows Firewall.
4. Check DISPLAY inside the container:
   ```powershell
   .\run.ps1 shell
   ```
   ```bash
   # Inside container
   echo $DISPLAY   # → host.docker.internal:0.0
   ```

### `.\run.ps1` Gives a Script Execution Error

```powershell
# Location: PowerShell

Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### Shell Script `\r` Error Inside Container

```powershell
# Location: PowerShell

git config core.autocrlf
# Confirm it shows "false". If not:
git config --global core.autocrlf false
# Re-clone the repository
```

### `docker: Error response from daemon: Ports are not available`

Another application is using the port.

```powershell
# Location: PowerShell

netstat -ano | findstr :7400
```

### USB Device Not Recognized (usbipd-win)

```powershell
# Location: PowerShell (Admin)

usbipd list
usbipd detach --busid <BUSID>
usbipd attach --wsl --busid <BUSID>
```

### `ros2: command not found` Inside Container

ROS2 setup.bash is not sourced:

```bash
# Inside container

source /opt/ros/humble/setup.bash
echo $ROS_DISTRO   # should print "humble"
```

`.bashrc` includes this setup automatically. Verify that the shell was started interactively.
