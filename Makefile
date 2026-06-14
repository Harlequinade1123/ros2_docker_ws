COMPOSE_FILE := docker/docker-compose.yml
COMPOSE      := docker compose -f $(COMPOSE_FILE)
EXEC         := $(COMPOSE) exec -u ros ros2 bash -c

# Defaults
JS_DEV  ?= /dev/input/js0
IFACE   ?= can0
BITRATE ?= 1000000
ID      ?= 123
DATA    ?= 11.22.33.44
PORT    ?= /dev/ttyUSB0
BAUD    ?= 115200
TOPICS  ?= -a
RATE    ?= 1.0

# ─────────────────────────────────────────────────────────────
.DEFAULT_GOAL := help

.PHONY: help build up down shell shell-new \
        colcon-build colcon-build-pkg colcon-clean colcon-test \
        rosdep-install rviz2 gazebo joy \
        bag-record bag-play bag-info bag-list \
        can-up can-down can-dump can-status can-send \
        serial-list serial-monitor

# ─── Docker ──────────────────────────────────────────────────

build: ## Build the Docker image
	$(COMPOSE) build

up: ## Start the container in the background
	mkdir -p bags ros2_ws/src
	xhost +local:docker
	$(COMPOSE) up -d

down: ## Stop and remove the container
	$(COMPOSE) down
	xhost -local:docker

shell: ## Open a bash shell in the running container
	$(COMPOSE) exec -u ros ros2 bash

shell-new: ## Open an additional bash shell in the running container
	docker exec -it -u ros ros2_dev bash

# ─── Colcon ──────────────────────────────────────────────────

colcon-build: ## Build all packages  (make colcon-build)
	$(EXEC) "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && colcon build --symlink-install"

colcon-build-pkg: ## Build a specific package  (make colcon-build-pkg PKG=my_pkg)
ifndef PKG
	$(error PKG is not set. Usage: make colcon-build-pkg PKG=my_package)
endif
	$(EXEC) "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && colcon build --symlink-install --packages-select $(PKG)"

colcon-clean: ## Remove build/install/log directories
	$(EXEC) "rm -rf /home/ros/ros2_ws/build /home/ros/ros2_ws/install /home/ros/ros2_ws/log"

colcon-test: ## Run tests for all packages
	$(EXEC) "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && colcon test"

# ─── ROS ─────────────────────────────────────────────────────

rosdep-install: ## Install package dependencies declared in package.xml files
	$(EXEC) "source /opt/ros/humble/setup.bash && cd /home/ros/ros2_ws && rosdep install --from-paths src --ignore-src -r -y"

rviz2: ## Launch RViz2
	$(EXEC) "source /opt/ros/humble/setup.bash && rviz2"

gazebo: ## Launch Gazebo
	$(EXEC) "source /opt/ros/humble/setup.bash && gazebo --verbose"

joy: ## Launch joy_node (joystick)  (JS_DEV=/dev/input/js0)
	$(EXEC) "source /opt/ros/humble/setup.bash && ros2 run joy joy_node --ros-args -p device:=$(JS_DEV)"

# ─── rosbag2 ─────────────────────────────────────────────────

bag-record: ## Record topics to /home/ros/bags  (make bag-record TOPICS="-a" or TOPICS="/topic1 /topic2")
	$(EXEC) "source /opt/ros/humble/setup.bash && cd /home/ros/bags && ros2 bag record $(TOPICS)"

bag-play: ## Play a bag file  (make bag-play BAG=my_bag RATE=1.0)
ifndef BAG
	$(error BAG is not set. Usage: make bag-play BAG=my_bag)
endif
	$(EXEC) "source /opt/ros/humble/setup.bash && ros2 bag play /home/ros/bags/$(BAG) --rate $(RATE)"

bag-info: ## Show metadata of a bag file  (make bag-info BAG=my_bag)
ifndef BAG
	$(error BAG is not set. Usage: make bag-info BAG=my_bag)
endif
	$(EXEC) "source /opt/ros/humble/setup.bash && ros2 bag info /home/ros/bags/$(BAG)"

bag-list: ## List bag files in /home/ros/bags
	$(EXEC) "ls -lh /home/ros/bags/"

# ─── CAN ─────────────────────────────────────────────────────

can-up: ## Bring up a CAN interface  (make can-up IFACE=can0 BITRATE=1000000)
	$(EXEC) "sudo ip link set $(IFACE) type can bitrate $(BITRATE) && sudo ip link set $(IFACE) up && echo 'CAN interface $(IFACE) is up at $(BITRATE) bps'"

can-down: ## Bring down a CAN interface  (make can-down IFACE=can0)
	$(EXEC) "sudo ip link set $(IFACE) down && echo 'CAN interface $(IFACE) is down'"

can-dump: ## Dump CAN frames  (make can-dump IFACE=can0)
	$(EXEC) "sudo candump $(IFACE)"

can-status: ## Show CAN interface status
	$(EXEC) "ip -details -statistics link show $(IFACE)"

can-send: ## Send a CAN frame  (make can-send IFACE=can0 ID=123 DATA=11.22.33.44)
	$(EXEC) "sudo cansend $(IFACE) $(ID)#$(DATA)"

# ─── Serial ──────────────────────────────────────────────────

serial-list: ## List available serial ports
	$(EXEC) "ls -la /dev/ttyUSB* /dev/ttyACM* /dev/ttyS* || echo 'No serial devices found'"

serial-monitor: ## Open serial monitor  (make serial-monitor PORT=/dev/ttyUSB0 BAUD=115200)
	$(EXEC) "minicom -D $(PORT) -b $(BAUD)"

# ─── Help ────────────────────────────────────────────────────

help: ## Show this help
	@echo ""
	@echo "\033[1mROS2 Humble Docker Development Environment\033[0m"
	@echo ""
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2}'
	@echo ""
