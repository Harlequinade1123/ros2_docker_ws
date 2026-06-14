#!/bin/bash
set -e

# Dynamically assign host joystick GID to the ros user
if ls /dev/input/js* 1>/dev/null 2>&1; then
    FIRST_JS=$(ls /dev/input/js* | head -n1)
    HOST_GID=$(stat -c '%g' "$FIRST_JS")
    if ! getent group "$HOST_GID" > /dev/null 2>&1; then
        groupadd -g "$HOST_GID" input_host
    fi
    usermod -aG "$HOST_GID" ros
fi

source /opt/ros/humble/setup.bash

if [ -f /home/ros/ros2_ws/install/setup.bash ]; then
    source /home/ros/ros2_ws/install/setup.bash
fi

exec gosu ros "$@"
