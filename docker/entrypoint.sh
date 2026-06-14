#!/bin/bash
set -e

# Dynamically assign host joystick GIDs to the ros user
for JS in /dev/input/js*; do
    [ -c "$JS" ] || continue
    JS_GID=$(stat -c '%g' "$JS")
    if ! getent group "$JS_GID" > /dev/null 2>&1; then
        groupadd -g "$JS_GID" input_host
    fi
    usermod -aG "$JS_GID" ros
done

source /opt/ros/humble/setup.bash

if [ -f /home/ros/ros2_ws/install/setup.bash ]; then
    source /home/ros/ros2_ws/install/setup.bash
fi

exec gosu ros "$@"
