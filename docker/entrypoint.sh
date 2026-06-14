#!/bin/bash
set -e

# Dynamically assign host joystick GID to the ros user
if ls /dev/input/js* 1>/dev/null 2>&1; then
    HOST_GID=$(stat -c '%g' /dev/input/js0)
    if ! getent group "$HOST_GID" > /dev/null 2>&1; then
        groupadd -g "$HOST_GID" input_host 2>/dev/null || true
    fi
    usermod -aG "$HOST_GID" ros 2>/dev/null || true
fi

source /opt/ros/humble/setup.bash

if [ -f /home/ros/ros2_ws/install/setup.bash ]; then
    source /home/ros/ros2_ws/install/setup.bash
fi

exec gosu ros "$@"
