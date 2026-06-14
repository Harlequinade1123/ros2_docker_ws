[日本語](ubuntu-setup.md) | **English**

# Ubuntu Setup Guide

Detailed instructions for running the ROS2 Humble Docker workspace on Ubuntu (Linux).

---

## Table of Contents

1. [System Requirements](#1-system-requirements)
2. [Installing Docker](#2-installing-docker)
3. [Initial Setup](#3-initial-setup)
4. [GUI Tools (RViz2 / Gazebo)](#4-gui-tools-rviz2--gazebo)
5. [colcon Build](#5-colcon-build)
6. [rosbag2](#6-rosbag2)
7. [CAN Communication](#7-can-communication)
8. [Serial Communication](#8-serial-communication)
9. [Joystick](#9-joystick)
10. [GPU Support (Optional)](#10-gpu-support-optional)

---

## 1. System Requirements

| Item | Requirement |
|---|---|
| OS | Ubuntu 20.04 / 22.04 recommended (other Linux distributions also work) |
| RAM | 8 GB or more (16 GB recommended when using RViz2/Gazebo) |
| Storage | 30 GB free space or more |
| Other | Docker 20.10+, docker compose v2+ |

---

## 2. Installing Docker

```bash
# Remove old versions (if any)
sudo apt remove docker docker-engine docker.io containerd runc

# Install required packages
sudo apt update
sudo apt install -y ca-certificates curl gnupg

# Add Docker's official GPG key
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# Add the repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker Engine and Compose
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Add the current user to the docker group (to use without sudo)
sudo usermod -aG docker $USER

# Apply changes (logout/login required)
newgrp docker
```

### Verify Installation

```bash
docker version
docker compose version
docker run hello-world
```

---

## 3. Initial Setup

```bash
# Clone the repository
git clone <repository-url>
cd ros2_docker_ws

# Build the image (takes a few minutes)
make build

# Start the container
make up
```

---

## 4. GUI Tools (RViz2 / Gazebo)

On a Linux host, X11 forwarding allows GUI applications running inside the container to be displayed on the host screen.

### How It Works

When you run `make up`, `xhost +local:docker` is run automatically to allow Docker containers to connect to the host X server. When you run `make down`, `xhost -local:docker` revokes the permission automatically.

### Launch

```bash
make rviz2    # Launch RViz2
make gazebo   # Launch Gazebo
```

### Launching Directly from Inside the Container

```bash
make shell

source /opt/ros/humble/setup.bash
rviz2
```

### Troubleshooting: Nothing Displays

```bash
# Check DISPLAY
echo $DISPLAY   # should show something like :0 or :1

# Check xhost settings
xhost

# Grant access manually
xhost +local:docker
```

---

## 5. colcon Build

### Building Packages

After placing packages in `ros2_ws/src/`:

```bash
# Install dependencies
make rosdep-install

# Build all packages
make colcon-build

# Build a specific package
make colcon-build-pkg PKG=my_package
```

Build artifacts are generated in `ros2_ws/install/` and sourced automatically on the next container startup.

### Cleaning Builds

```bash
make colcon-clean
```

### Working Directly Inside the Container

```bash
make shell

source /opt/ros/humble/setup.bash
colcon build --symlink-install
colcon build --symlink-install --packages-select my_pkg
```

---

## 6. rosbag2

### Recording Topics

```bash
# Record all topics (saved to the project's bags/ directory)
make bag-record

# Record specific topics
make bag-record TOPICS="/topic1 /topic2"
```

Recorded bags are saved as a directory (`<name>/`) inside `bags/`, containing `.db3` (SQLite3) or `.mcap` files and `metadata.yaml`.

### Playing Back a Bag

```bash
# Play at normal speed
make bag-play BAG=my_bag_2024_01_01

# Play at 2x speed
make bag-play BAG=my_bag_2024_01_01 RATE=2.0

# Play at 0.5x speed (slow)
make bag-play BAG=my_bag_2024_01_01 RATE=0.5
```

### Showing Bag Metadata

```bash
make bag-info BAG=my_bag_2024_01_01
```

### Working Directly Inside the Container

```bash
make shell
cd ~/bags

# Record in MCAP format (recommended: fast and compression-capable)
ros2 bag record -a --storage mcap -o my_bag

# Record with compression
ros2 bag record -a --compression-mode file --compression-format zstd -o my_bag_compressed

# Convert format (db3 → mcap)
ros2 bag convert -i my_old_bag -o my_new_bag --storage-id mcap
```

---

## 7. CAN Communication

Uses SocketCAN-based CAN interfaces (e.g., `can0`).
`network_mode: host` and `privileged: true` allow the container to directly access host CAN interfaces.

> **Not supported on Windows**: SocketCAN is a Linux kernel feature and cannot be used on Windows.

### Host Prerequisites

After connecting a USB-CAN adapter, load the kernel modules on the **host**.

```bash
# Load SocketCAN modules (after first run or reboot)
sudo modprobe can
sudo modprobe can_raw
sudo modprobe vcan   # virtual CAN (for testing without hardware)

# Persist across reboots
echo "can" | sudo tee -a /etc/modules
echo "can_raw" | sudo tee -a /etc/modules
```

### Bringing CAN Interfaces Up and Down

```bash
# Bring up can0 at 1 Mbps (default)
make can-up

# Other bitrate examples
make can-up IFACE=can0 BITRATE=500000    # 500 kbps
make can-up IFACE=can0 BITRATE=250000    # 250 kbps

# Bring down
make can-down IFACE=can0

# Show status (including error counters)
make can-status
```

### Sending and Receiving Frames

```bash
# Display all received frames (Ctrl+C to stop)
make can-dump IFACE=can0

# Send one frame (ID=0x123, data=0x11.0x22.0x33)
make can-send IFACE=can0 ID=123 DATA=11.22.33

# Direct operations inside the container
make shell
sudo candump can0                   # receive dump
sudo cansend can0 123#DEADBEEF      # send
```

### Testing with a Virtual CAN Interface

```bash
# Create a virtual CAN interface on the host
sudo ip link add dev vcan0 type vcan
sudo ip link set up vcan0

# Accessible from inside the container (host network mode)
make can-dump IFACE=vcan0
```

---

## 8. Serial Communication

`docker-compose.yml` shares the entire host `/dev` directory with the container via `/dev:/dev`.
No additional configuration is needed — USB serial devices connected to the host (`/dev/ttyUSB0`, `/dev/ttyACM0`, etc.) are directly accessible from inside the container.

> The container user `ros` belongs to the `dialout` group, so serial devices are accessible without `sudo`.

### Checking Connections

```bash
# List connected serial devices
make serial-list
# → /dev/ttyUSB0, /dev/ttyACM0, etc. will appear
```

### Serial Monitor (minicom)

```bash
make serial-monitor PORT=/dev/ttyUSB0 BAUD=115200
```

minicom controls:
- `Ctrl+A` → `Z`: help
- `Ctrl+A` → `X`: exit

### Fixing Device Names (udev Rules)

If the device name changes every time you plug into a different USB port, you can fix it using a udev rule.

```bash
# Find device attributes
udevadm info -a -n /dev/ttyUSB0 | grep -E "ATTRS{idVendor}|ATTRS{idProduct}|ATTRS{serial}"
```

Register it in `/etc/udev/rules.d/99-usb-serial.rules`:

```
SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="7523", SYMLINK+="tty_robot"
```

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

---

## 9. Joystick

`docker-compose.yml` shares the entire host `/dev` with the container, so a connected joystick is immediately visible inside the container as `/dev/input/js*`.
`entrypoint.sh` automatically assigns the device GID to the `ros` user at container startup — no additional permission setup is needed.

### Checking the Connection

```bash
# Check the device on the host
ls -l /dev/input/js*
# → /dev/input/js0, etc.

# Check from inside the container
make shell
ls -l /dev/input/js*
```

### Launching the joy Node

```bash
# Default (/dev/input/js0)
make joy

# Specify a different device
make joy JS_DEV=/dev/input/js1
```

Check the topic from another terminal:

```bash
make shell-new
# Inside container:
ros2 topic echo /joy
```

### When Multiple Joysticks Are Connected

If you are not sure which of `js0` or `js1` is the target device, check inside the container:

```bash
make shell
ls -l /dev/input/js*
```

---

## 10. GPU Support (Optional)

To use an NVIDIA GPU, uncomment the `deploy` section in `docker/docker-compose.yml`.

```yaml
deploy:
  resources:
    reservations:
      devices:
        - driver: nvidia
          count: 1
          capabilities: [gpu]
```

`nvidia-container-toolkit` must be installed beforehand.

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
