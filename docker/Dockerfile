FROM ros:humble-ros-base-jammy

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    # Build tools
    python3-colcon-common-extensions \
    python3-rosdep \
    python3-pip \
    build-essential \
    cmake \
    git \
    # GUI / RViz2 / rqt
    ros-humble-rviz2 \
    ros-humble-rqt \
    ros-humble-rqt-common-plugins \
    # Gazebo (classic, Humble-compatible)
    ros-humble-gazebo-ros-pkgs \
    gazebo \
    # rosbag2
    ros-humble-rosbag2 \
    ros-humble-rosbag2-storage-mcap \
    # Hardware: CAN / serial
    can-utils \
    iproute2 \
    libsocketcan-dev \
    libsocketcan2 \
    python3-serial \
    minicom \
    setserial \
    usbutils \
    # Graphics / X11
    libgl1-mesa-glx \
    libgl1-mesa-dri \
    x11-apps \
    mesa-utils \
    # ROS2 ecosystem
    ros-humble-urdf \
    ros-humble-xacro \
    ros-humble-robot-state-publisher \
    ros-humble-tf2-ros \
    ros-humble-tf2-tools \
    ros-humble-joint-state-publisher \
    ros-humble-joint-state-publisher-gui \
    ros-humble-ros2-control \
    ros-humble-ros2-controllers \
    ros-humble-actionlib-msgs \
    # Perception
    ros-humble-image-transport \
    ros-humble-cv-bridge \
    ros-humble-pcl-ros \
    ros-humble-laser-geometry \
    ros-humble-laser-filters \
    # Joystick
    ros-humble-joy \
    # Utilities
    ros-humble-angles \
    ros-humble-pluginlib \
    tmux \
    vim \
    bash-completion \
    htop \
    net-tools \
    wget \
    curl \
    jq \
    gosu \
    sudo \
    && rm -rf /var/lib/apt/lists/*

# Update rosdep database
RUN rosdep update

# Create ros user with necessary groups
RUN useradd -m -s /bin/bash ros \
    && echo "ros ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers \
    && usermod -aG dialout,plugdev ros

# Create workspace directories
RUN mkdir -p /home/ros/ros2_ws/src \
    && mkdir -p /home/ros/bags \
    && chown -R ros:ros /home/ros

# Configure bashrc
RUN echo "" >> /home/ros/.bashrc \
    && echo "source /opt/ros/humble/setup.bash" >> /home/ros/.bashrc \
    && echo "if [ -f ~/ros2_ws/install/setup.bash ]; then source ~/ros2_ws/install/setup.bash; fi" >> /home/ros/.bashrc \
    && echo "" >> /home/ros/.bashrc \
    && echo 'export ROS_DOMAIN_ID=${ROS_DOMAIN_ID:-0}' >> /home/ros/.bashrc \
    && echo "export RCUTILS_COLORIZED_OUTPUT=1" >> /home/ros/.bashrc \
    && echo "" >> /home/ros/.bashrc \
    && echo "# Aliases" >> /home/ros/.bashrc \
    && echo "alias bag='ros2 bag'" >> /home/ros/.bashrc \
    && echo "alias bag-record='ros2 bag record'" >> /home/ros/.bashrc \
    && echo "alias bag-play='ros2 bag play'" >> /home/ros/.bashrc \
    && echo "alias bag-info='ros2 bag info'" >> /home/ros/.bashrc \
    && echo "alias candump='sudo candump'" >> /home/ros/.bashrc \
    && echo "alias cansend='sudo cansend'" >> /home/ros/.bashrc

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

WORKDIR /home/ros/ros2_ws

ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
