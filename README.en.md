[日本語](README.md) | **English**

# ROS2 Humble Docker Workspace

A ROS2 Humble development environment with RViz2 / Gazebo support.
Source code is managed on the host; **all execution runs inside a Docker container**.
Builds use `colcon build --symlink-install`, with full support for rosbag2 recording and playback.

---

## Supported Platforms

| OS | Tool | Setup Guide |
|---|---|---|
| Ubuntu / Linux | `make` | [docs/ubuntu-setup.en.md](docs/ubuntu-setup.en.md) |
| Windows (PowerShell) | `.\run.ps1` | [docs/windows-setup.en.md](docs/windows-setup.en.md) |

---

## Directory Structure

```
ros2_docker_ws/
├── ros2_ws/                       ← Host-managed workspace (tracked by Git)
│   └── src/                       ← Place packages here
├── bags/                          ← rosbag2 storage (synced with /home/ros/bags in container)
├── docker/
│   ├── Dockerfile                 ← ROS2 Humble image definition (shared across OSes)
│   ├── docker-compose.yml         ← Linux (host network, X11 Unix socket)
│   ├── docker-compose.windows.yml ← Windows (bridge network, VcXsrv TCP)
│   └── entrypoint.sh              ← Assigns joystick GIDs and sources setup.bash on startup
├── docs/
│   ├── ubuntu-setup.md / ubuntu-setup.en.md   ← Ubuntu guide (CAN, serial, GUI, etc.)
│   └── windows-setup.md / windows-setup.en.md ← Windows guide (usbipd, VcXsrv, etc.)
├── Makefile                       ← Command set for Ubuntu / Linux
├── run.ps1                        ← Command set for Windows PowerShell
├── .gitattributes                 ← Line ending settings (.sh/Makefile=LF, .ps1=CRLF)
└── .gitignore
```

---

## Quick Start

### Ubuntu / Linux

```bash
# 1. Build the image (first time only — takes a few minutes)
make build

# 2. Start the container
make up

# 3. Place packages in src/ and build
make rosdep-install   # install dependencies
make colcon-build     # build

# 4. Enter the container to work
make shell
```

### Windows (PowerShell)

```powershell
# 1. Build the image (first time only — takes a few minutes)
.\run.ps1 build

# 2. Start the container (after launching VcXsrv)
.\run.ps1 up

# 3. Place packages in src\ and build
.\run.ps1 rosdep-install   # install dependencies
.\run.ps1 colcon-build     # build

# 4. Enter the container to work
.\run.ps1 shell
```

> See the per-OS setup guide for detailed first-time setup instructions.

---

## colcon Build

This workspace uses `colcon build --symlink-install`.

### Commands

| Operation | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| Build all packages | `make colcon-build` | `.\run.ps1 colcon-build` |
| Build a specific package | `make colcon-build-pkg PKG=my_pkg` | `.\run.ps1 colcon-build-pkg -Pkg my_pkg` |
| Remove build artifacts | `make colcon-clean` | `.\run.ps1 colcon-clean` |
| Run tests | `make colcon-test` | `.\run.ps1 colcon-test` |
| Install dependencies | `make rosdep-install` | `.\run.ps1 rosdep-install` |

### Inside the container

```bash
# Build everything
colcon build --symlink-install

# Build a specific package
colcon build --symlink-install --packages-select my_pkg

# Remove build artifacts
rm -rf ~/ros2_ws/build ~/ros2_ws/install ~/ros2_ws/log
```

---

## Using rosbag2

The `bags/` directory is shared between host and container, so bag files recorded inside the container are immediately accessible from the host's `bags/` directory.

### Recording

| Operation | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| Record all topics | `make bag-record` | `.\run.ps1 bag-record` |
| Record specific topics | `make bag-record TOPICS="/t1 /t2"` | `.\run.ps1 bag-record -Topics "/t1 /t2"` |

### Playback

| Operation | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| Play at normal speed | `make bag-play BAG=my_bag` | `.\run.ps1 bag-play -Bag my_bag` |
| Play at custom rate | `make bag-play BAG=my_bag RATE=0.5` | `.\run.ps1 bag-play -Bag my_bag -Rate 0.5` |
| Show metadata | `make bag-info BAG=my_bag` | `.\run.ps1 bag-info -Bag my_bag` |
| List files | `make bag-list` | `.\run.ps1 bag-list` |

### Inside the container (common)

```bash
# Record in MCAP format (recommended: fast, compression-ready)
ros2 bag record -a --storage mcap -o my_bag

# Record with compression
ros2 bag record -a --compression-mode file --compression-format zstd -o my_bag

# Play specific topics only
ros2 bag play ~/bags/my_bag --topics /topic1 /topic2

# Convert bag format (db3 → mcap)
ros2 bag convert -i my_old_bag -o my_new_bag --storage-id mcap
```

---

## Command Reference

```bash
make help        # Ubuntu
.\run.ps1 help   # Windows
```

| Command | Ubuntu (make) | Windows (run.ps1) |
|---|---|---|
| Build image | `build` | `build` |
| Start container | `up` | `up` |
| Stop container | `down` | `down` |
| Enter container | `shell` | `shell` |
| New shell session | `shell-new` | `shell-new` |
| Build all packages | `colcon-build` | `colcon-build` |
| Build specific package | `colcon-build-pkg PKG=...` | `colcon-build-pkg -Pkg ...` |
| Remove build artifacts | `colcon-clean` | `colcon-clean` |
| Run tests | `colcon-test` | `colcon-test` |
| Install dependencies | `rosdep-install` | `rosdep-install` |
| Launch RViz2 | `rviz2` | `rviz2` |
| Launch Gazebo | `gazebo` | `gazebo` |
| Launch joystick | `joy` | `joy` |
| Record rosbag2 | `bag-record [TOPICS=...]` | `bag-record [-Topics ...]` |
| Play rosbag2 | `bag-play BAG=... [RATE=...]` | `bag-play -Bag ... [-Rate ...]` |
| Bag metadata | `bag-info BAG=...` | `bag-info -Bag ...` |
| List bags | `bag-list` | `bag-list` |
| Bring up CAN | `can-up [IFACE=...] [BITRATE=...]` | Not supported |
| Bring down CAN | `can-down [IFACE=...]` | Not supported |
| Dump CAN frames | `can-dump [IFACE=...]` | Not supported |
| CAN status | `can-status` | Not supported |
| Send CAN frame | `can-send [IFACE=...] [ID=...] [DATA=...]` | Not supported |
| List serial devices | `serial-list` | `serial-list` |
| Serial monitor | `serial-monitor [PORT=...] [BAUD=...]` | `serial-monitor [-Port ...] [-Baud ...]` |

---

## Platform-Specific Details

- **Ubuntu / Linux**: [docs/ubuntu-setup.en.md](docs/ubuntu-setup.en.md)
  GUI (X11), joystick, CAN, serial, GPU support

- **Windows**: [docs/windows-setup.en.md](docs/windows-setup.en.md)
  Docker Desktop, VcXsrv, usbipd-win, joystick, serial, troubleshooting
