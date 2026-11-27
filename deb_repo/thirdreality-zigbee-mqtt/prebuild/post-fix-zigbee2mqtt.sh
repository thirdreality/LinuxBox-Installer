#!/bin/bash
#
# Post-installation script for ThirdReality Zigbee2MQTT
# Purpose: Install dependencies, configure Mosquitto and Zigbee2MQTT
# Version: 1.1.0
#

# Exit on error, but allow commands with || true to continue
set -e

# Constants
DEFAULT_APT_CACHE="/var/cache/apt/archives"
THIRDREALITY_ARCHIVES="/usr/lib/thirdreality/archives_zigbee2mqtt"
THIRDREALITY_CONF="/lib/thirdreality/conf"
MOSQUITTO_DIR="/etc/mosquitto"
ZIGBEE2MQTT_DIR="/opt/zigbee2mqtt/data"
LOG_FILE="/var/log/thirdreality-zigbee-mqtt-install.log"

# Helper functions
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}


install_mosquitto_packages() {
    # If mosquitto is already installed (e.g. pre-baked into the system image),
    # do NOT force-install or upgrade the bundled version. We only (re)configure
    # the username/password and conf later in configure_mosquitto().
    if dpkg-query -W -f='${Status}' mosquitto 2>/dev/null | grep -q "install ok installed"; then
        log "mosquitto already installed (version $(dpkg-query -W -f='${Version}' mosquitto 2>/dev/null)), skipping package install; will only configure credentials/config"
        return 0
    fi

    local MOS_PACKAGES=("libdlt2_*.deb" "libmosquitto1_*.deb" "mosquitto-clients_*.deb" "mosquitto_*.deb")
    for pkg in "${MOS_PACKAGES[@]}"; do
        local pkg_files=(${DEFAULT_APT_CACHE}/${pkg})
        if [ ${#pkg_files[@]} -gt 0 ] && [ -f "${pkg_files[0]}" ]; then
            log "Installing $pkg ..."
            dpkg -i ${DEFAULT_APT_CACHE}/${pkg} 2>&1 | tee -a "$LOG_FILE" || true
        fi
    done
    apt-get install -f -y 2>&1 | tee -a "$LOG_FILE"
}

install_libsystemd_dev() {
    local pkg_file=$(ls $DEFAULT_APT_CACHE/libsystemd-dev_*.deb 2>/dev/null | head -n 1)
    if [ -n "$pkg_file" ]; then
        local new_ver=$(dpkg-deb -f "$pkg_file" Version)
        local cur_ver=$(dpkg-query -W -f='${Version}' libsystemd-dev 2>/dev/null)
        log "libsystemd-dev target version: $new_ver, installed version: $cur_ver"
        if [ -z "$cur_ver" ]; then
            dpkg -i "$pkg_file"
        elif dpkg --compare-versions "$cur_ver" lt "$new_ver"; then
            apt-get remove --purge -y libsystemd-dev
            dpkg -i "$pkg_file"
        else
            log "libsystemd-dev is up to date, skipping"
        fi
    fi
}

# Function to check and kill node processes
check_and_kill_node_processes() {
    log "Checking for running node processes..."
    local node_pids=$(pgrep -f node 2>/dev/null || true)
    if [ -n "$node_pids" ]; then
        log "WARNING: Found running node processes: $node_pids"
        log "Attempting to stop node processes..."
        pkill -f node 2>/dev/null || true
        sleep 2
        # Check again
        local remaining_pids=$(pgrep -f node 2>/dev/null || true)
        if [ -n "$remaining_pids" ]; then
            log "WARNING: Some node processes still running: $remaining_pids, forcing kill..."
            pkill -9 -f node 2>/dev/null || true
            sleep 1
        fi
        log "Node processes cleanup completed"
    else
        log "No running node processes found"
    fi
}

install_nodejs() {
    local pkg_file=$(ls $DEFAULT_APT_CACHE/nodejs_*.deb 2>/dev/null | head -n 1)
    if [ -n "$pkg_file" ]; then
        local new_ver=$(dpkg-deb -f "$pkg_file" Version)
        local cur_ver=$(dpkg-query -W -f='${Version}' nodejs 2>/dev/null)
        log "=== Starting nodejs installation/upgrade ==="
        log "nodejs target version: $new_ver, installed version: $cur_ver"

        # Version policy: standardize on the Node.js v24.x major line.
        # - Not installed          -> install bundled v24.x
        # - Installed major >= 24   -> keep as-is (do NOT force patch/minor upgrades)
        # - Installed major  < 24   -> upgrade to bundled v24.x (e.g. v22.x -> v24.x)
        local cur_major=$(echo "$cur_ver" | grep -oE '^[0-9]+')
        local new_major=$(echo "$new_ver" | grep -oE '^[0-9]+')
        
        # Check service status before upgrade
        if systemctl is-active --quiet zigbee2mqtt.service 2>/dev/null; then
            log "WARNING: zigbee2mqtt.service is currently active"
        else
            log "INFO: zigbee2mqtt.service is not active"
        fi
        
        if [ -z "$cur_ver" ]; then
            log "Installing nodejs (first time installation)"
            dpkg -i "$pkg_file" 2>&1 | tee -a "$LOG_FILE" || {
                log "ERROR: Failed to install nodejs package"
                return 1
            }
            log "nodejs installed successfully"
        elif [ -n "$cur_major" ] && [ "$cur_major" -ge "$new_major" ]; then
            log "nodejs already on v${cur_major}.x line (installed $cur_ver, target major v${new_major}.x), keeping existing version (no forced upgrade)"
        elif [ -n "$cur_major" ] && [ "$cur_major" -lt "$new_major" ]; then
            log "Upgrading nodejs from $cur_ver to $new_ver (installed major v${cur_major} < target v${new_major})"
            
            # Check and kill node processes before removal
            check_and_kill_node_processes
            
            # Verify services are stopped
            log "Verifying services are stopped before nodejs removal..."
            systemctl stop zigbee2mqtt.service > /dev/null 2>&1 || log "WARNING: Failed to stop zigbee2mqtt.service"
            sleep 1
            
            # Check again for node processes
            check_and_kill_node_processes
            
            # Remove nodejs and npm
            log "Removing old nodejs package..."
            apt-get remove --purge -y nodejs 2>&1 | tee -a "$LOG_FILE" || {
                log "ERROR: Failed to remove nodejs, checking for blocking processes..."
                # Check what's using nodejs files
                if command -v lsof >/dev/null 2>&1; then
                    log "Checking files in use by nodejs:"
                    lsof +D /usr/bin/node /usr/lib/nodejs 2>/dev/null | head -20 | tee -a "$LOG_FILE" || true
                fi
                log "Attempting force removal..."
                apt-get remove --purge -y nodejs 2>&1 | tee -a "$LOG_FILE" || true
            }
            
            log "Removing old npm package..."
            apt-get remove --purge -y npm 2>&1 | tee -a "$LOG_FILE" || {
                log "WARNING: Failed to remove npm (may not be installed)"
            }
            
            # Wait a moment for cleanup
            sleep 1
            
            # Install new version
            log "Installing new nodejs version..."
            dpkg -i "$pkg_file" 2>&1 | tee -a "$LOG_FILE" || {
                log "ERROR: Failed to install new nodejs package"
                apt-get install -f -y 2>&1 | tee -a "$LOG_FILE" || true
                return 1
            }
            
            # Verify installation
            local installed_ver=$(dpkg-query -W -f='${Version}' nodejs 2>/dev/null || echo "unknown")
            log "nodejs upgrade completed. Installed version: $installed_ver"
        else
            log "nodejs is up to date (version $cur_ver), skipping"
        fi
        log "=== nodejs installation/upgrade completed ==="
    else
        log "No nodejs package file found in cache, skipping installation"
    fi
}

verify_installation() {
    log "Verifying installation..."
    
    local missing_commands=()
    
    if ! command -v node &> /dev/null; then
        missing_commands+=("node")
    fi
    
    if ! command -v mosquitto &> /dev/null; then
        missing_commands+=("mosquitto")
    fi
    
    if ! command -v mosquitto_passwd &> /dev/null; then
        missing_commands+=("mosquitto_passwd")
    fi
    
    if [ ${#missing_commands[@]} -gt 0 ]; then
        log "ERROR: Missing commands after installation: ${missing_commands[*]}"
        return 1
    fi
    
    log "All required commands are available"
    
    # 记录版本信息
    log "Installed versions:"
    log "  Node.js: $(node --version)"
    log "  npm: $(npm --version)"
    log "  mosquitto: $(mosquitto -h 2>&1 | head -1)"
    
    return 0
}

configure_mosquitto() {
    if [ ! -f "/usr/bin/mosquitto_passwd" ]; then
        log "WARNING: mosquitto_passwd not found, skipping password setup"
        return
    fi

    if [ ! -d "$MOSQUITTO_DIR" ]; then
        log "Creating $MOSQUITTO_DIR directory"
        mkdir -p "$MOSQUITTO_DIR"
    fi

    if [ ! -f "$MOSQUITTO_DIR/passwd" ]; then
        log "Setting up mosquitto password"
        mosquitto_passwd -b -c "$MOSQUITTO_DIR/passwd" thirdreality thirdreality
    else
        log "mosquitto passwd file already exists, skipping creation"
    fi

    if [ ! -f "$MOSQUITTO_DIR/mosquitto.conf" ]; then
        if [ -f "$THIRDREALITY_CONF/mosquitto.conf.default" ]; then
            log "Installing mosquitto configuration"
            cp "$THIRDREALITY_CONF/mosquitto.conf.default" "$MOSQUITTO_DIR/mosquitto.conf"
        else
            log "WARNING: Default mosquitto configuration template not found"
        fi
    else
        log "mosquitto.conf already exists, skipping copy"
    fi
}

configure_zigbee2mqtt() {
    # BLZ is the default radio. The zigate template is kept only as a fallback
    # for older images that still ship it.
    local template="$THIRDREALITY_CONF/configuration_blz.yaml.default"
    if [ ! -f "$template" ]; then
        template="$THIRDREALITY_CONF/configuration_zigate.yaml.default"
    fi
    if [ ! -f "$template" ]; then
        log "WARNING: No zigbee2mqtt configuration template found in $THIRDREALITY_CONF"
        return
    fi

    if [ ! -d "$ZIGBEE2MQTT_DIR" ]; then
        log "Creating $ZIGBEE2MQTT_DIR directory"
        mkdir -p "$ZIGBEE2MQTT_DIR"
    fi

    if [ ! -f "$ZIGBEE2MQTT_DIR/configuration.yaml" ]; then
        log "Installing zigbee2mqtt configuration from $(basename "$template")"
        cp "$template" "$ZIGBEE2MQTT_DIR/configuration.yaml"
    else
        log "zigbee2mqtt configuration file already exists, skipping copy"
    fi

    # pnpm ships bin/pnpm.mjs (executable) and bin/pnpm.cjs (a thin wrapper that
    # is NOT executable). Linking /usr/bin/pnpm at the .cjs file makes every
    # later `pnpm` call fail with "Permission denied", so prefer the .mjs entry
    # point and only fall back to .cjs when it is actually executable.
    if [ -x "/usr/lib/node_modules/pnpm/bin/pnpm.mjs" ]; then
        ln -snf /usr/lib/node_modules/pnpm/bin/pnpm.mjs /usr/bin/pnpm
    elif [ -x "/usr/lib/node_modules/pnpm/bin/pnpm.cjs" ]; then
        ln -snf /usr/lib/node_modules/pnpm/bin/pnpm.cjs /usr/bin/pnpm
    fi
}

# Z2M >= 2.x requires advanced.enable_external_js to load data/external_converters/*.js
enable_external_js() {
    local config_file="$ZIGBEE2MQTT_DIR/configuration.yaml"

    if [ ! -f "$config_file" ]; then
        return 0
    fi

    if grep -qE '^[[:space:]]*enable_external_js[[:space:]]*:' "$config_file"; then
        log "enable_external_js already present in configuration.yaml"
        return 0
    fi

    if grep -qE '^advanced[[:space:]]*:' "$config_file"; then
        log "Adding advanced.enable_external_js to configuration.yaml"
        sed -i '/^advanced[[:space:]]*:/a\  enable_external_js: true' "$config_file"
    else
        log "Adding advanced section with enable_external_js to configuration.yaml"
        printf '\nadvanced:\n  enable_external_js: true\n' >> "$config_file"
    fi
}

# Z2M renames converters it failed to load to *.js.invalid, and those leftovers are
# inert (loadFiles only reads .js/.mjs/.cjs) but confusing, so drop ours after copying.
install_external_converters() {
    local converters_dir="$ZIGBEE2MQTT_DIR/external_converters"
    local pristine_dir="$THIRDREALITY_CONF/external_converters"

    if [ ! -d "$pristine_dir" ]; then
        log "WARNING: external_converters template not found at $pristine_dir, skipping"
        return 0
    fi

    mkdir -p "$converters_dir"

    local f name
    for f in "$pristine_dir"/*.js; do
        [ -e "$f" ] || continue
        name=${f##*/}
        log "Installing external converter $name"
        cp -f "$f" "$converters_dir/$name"
        rm -f "$converters_dir/$name.invalid"
    done
}

stop_services() {
    log "=== Stopping services for package installation ==="
    
    # Check initial status
    if systemctl is-active --quiet zigbee2mqtt.service 2>/dev/null; then
        log "zigbee2mqtt.service is currently active, stopping..."
        systemctl stop zigbee2mqtt.service 2>&1 | tee -a "$LOG_FILE" || log "WARNING: Failed to stop zigbee2mqtt.service"
        sleep 2
        if systemctl is-active --quiet zigbee2mqtt.service 2>/dev/null; then
            log "WARNING: zigbee2mqtt.service is still active after stop command"
        else
            log "zigbee2mqtt.service stopped successfully"
        fi
    else
        log "zigbee2mqtt.service is not active"
    fi
    
    # 仅当 mosquitto 尚未安装（下面 install_mosquitto_packages 将首次安装它、
    # 需要释放文件锁）时才停止。若 mosquitto 已安装（例如系统镜像预置），
    # 安装会被跳过，停它只会造成不必要的 MQTT 中断，故保持运行。
    if dpkg-query -W -f='${Status}' mosquitto 2>/dev/null | grep -q "install ok installed"; then
        log "mosquitto already installed; keeping it running (no package replacement needed)"
    elif systemctl is-active --quiet mosquitto.service 2>/dev/null; then
        log "mosquitto.service is currently active, stopping..."
        systemctl stop mosquitto.service 2>&1 | tee -a "$LOG_FILE" || log "WARNING: Failed to stop mosquitto.service"
        sleep 1
        if systemctl is-active --quiet mosquitto.service 2>/dev/null; then
            log "WARNING: mosquitto.service is still active after stop command"
        else
            log "mosquitto.service stopped successfully"
        fi
    else
        log "mosquitto.service is not active"
    fi
    
    log "=== Service stop completed ==="
}

# Function to check Home Assistant integration mode
check_ha_integration_mode() {
    local ha_config_file="/var/lib/homeassistant/homeassistant/.storage/core.config_entries"
    
    if [ ! -f "$ha_config_file" ]; then
        log "INFO: Home Assistant config file not found, defaulting to disable services"
        return 1  # Default to disable if config not found
    fi
    
    # Check if ZHA integration is enabled
    # Allow whitespace in JSON (HA stores keys with spaces after colon)
    if grep -Eq '"domain"[[:space:]]*:[[:space:]]*"zha"' "$ha_config_file"; then
        log "INFO: ZHA integration detected in Home Assistant config"
        return 1  # ZHA mode - disable zigbee2mqtt services
    fi
    
    # Check if MQTT integration is enabled
    if grep -Eq '"domain"[[:space:]]*:[[:space:]]*"mqtt"' "$ha_config_file"; then
        log "INFO: MQTT integration detected in Home Assistant config"
        return 0  # MQTT mode - enable zigbee2mqtt services
    fi
    
    log "INFO: No ZHA or MQTT integration found, defaulting to disable services"
    return 1  # Default to disable if neither found
}

# Function to check if thirdreality-hacore is installed
check_hacore_installed() {
    # Check if thirdreality-hacore package is installed
    if dpkg -l | grep -q "^ii.*thirdreality-hacore"; then
        log "INFO: thirdreality-hacore is installed"
        return 0  # hacore is installed
    else
        log "INFO: thirdreality-hacore is not installed - standalone mode"
        return 1  # hacore is not installed
    fi
}

# Function to disable services (ZHA mode)
disable_services() {
    log "Disabling zigbee2mqtt service for ZHA mode (keeping mosquitto running)"
    
    # Always enable and start mosquitto (needed for other services)
    systemctl enable mosquitto.service > /dev/null 2>&1 || log "WARNING: Failed to enable mosquitto.service"
    systemctl start mosquitto.service > /dev/null 2>&1 || log "WARNING: Failed to start mosquitto.service"
    
    # Disable and stop zigbee2mqtt only
    systemctl disable zigbee2mqtt.service > /dev/null 2>&1 || log "WARNING: Failed to disable zigbee2mqtt.service"
    systemctl stop zigbee2mqtt.service > /dev/null 2>&1 || log "WARNING: Failed to stop zigbee2mqtt.service"
    
    # Verify mosquitto is running
    if systemctl is-active --quiet mosquitto.service; then
        log "INFO: Mosquitto service is running (as required)"
    else
        log "WARNING: Mosquitto service may not be running properly"
    fi
}

# Function to enable and start services (MQTT mode)
enable_and_start_services() {
    log "Enabling and starting services for MQTT/Zigbee2MQTT mode"
    
    # Enable services
    systemctl enable mosquitto.service > /dev/null 2>&1 || log "WARNING: Failed to enable mosquitto.service"
    systemctl enable zigbee2mqtt.service > /dev/null 2>&1 || log "WARNING: Failed to enable zigbee2mqtt.service"
    
    # Start services
    systemctl start mosquitto.service > /dev/null 2>&1 || log "WARNING: Failed to start mosquitto.service"
    sleep 2  # Wait for mosquitto to start before starting zigbee2mqtt
    systemctl start zigbee2mqtt.service > /dev/null 2>&1 || log "WARNING: Failed to start zigbee2mqtt.service"
    
    # Check service status
    if systemctl is-active --quiet mosquitto.service; then
        log "INFO: Mosquitto service started successfully"
    else
        log "WARNING: Mosquitto service may not be running properly"
    fi
    
    if systemctl is-active --quiet zigbee2mqtt.service; then
        log "INFO: Zigbee2MQTT service started successfully"
    else
        log "WARNING: Zigbee2MQTT service may not be running properly"
    fi
}


# Main execution
if [ ! -d "$THIRDREALITY_ARCHIVES" ]; then
    log "ERROR: ThirdReality archives directory not found at $THIRDREALITY_ARCHIVES"
    exit 1
fi

# Clean apt cache
rm -rf ${DEFAULT_APT_CACHE}/*.deb

# Copy package files to apt cache
log "Copying package files to apt cache"
cp "$THIRDREALITY_ARCHIVES"/*.deb "$DEFAULT_APT_CACHE/" || log "WARNING: Failed to copy some package files"

# Stop services BEFORE installing nodejs to avoid file lock issues
log "Stopping services before package installation to prevent file lock issues"
stop_services

# Install packages in order
install_mosquitto_packages
install_libsystemd_dev
install_nodejs

# Clean up apt cache after installation
rm -rf ${DEFAULT_APT_CACHE}/*.deb

configure_mosquitto
configure_zigbee2mqtt
enable_external_js
install_external_converters


SKIP_AUTO_CONFIGRATION=false
if [ -d "/mnt/R3Backup" ] && [ ! -f "/mnt/R3Backup/.enable-backup" ] && [ -f "/mnt/R3Backup/.enable-restore" ]; then
	BACKUP_FILES=$(ls /mnt/R3Backup/setting_*.tar.gz 2>/dev/null | wc -l)
	if [ "$BACKUP_FILES" -gt 0 ]; then
		echo "[INFO] Found $BACKUP_FILES backup setting files in /mnt/R3Backup/ with .enable-restore flag, skipping channel change operation"
		SKIP_AUTO_CONFIGRATION=true
	fi
fi

if [ "$SKIP_AUTO_CONFIGRATION" = "false" ]; then
    # Determine service action based on thirdreality-hacore installation and Home
    # Assistant integration mode.
    #
    # The configuration file is generated in BOTH modes: it is harmless when z2m
    # stays disabled, and it means a later mode switch (done by the supervisor,
    # which also creates the HA MQTT config entry) finds a ready-to-run config.
    if ! check_hacore_installed; then
        # Standalone mode - enable and start services.
        # Start the local MQTT service to ensure zigbee2mqtt can start;
        # if connecting to the MQTT server fails, zigbee2mqtt will fail to start.
        enable_and_start_services
        log "Post-installation completed successfully - services enabled for standalone mode"
    else
        # hacore is installed. Zigbee is owned by Home Assistant (ZHA) by
        # default, so zigbee2mqtt stays disabled. The supervisor switches the
        # mode later (creating the HA MQTT config entry) and enables z2m then.
        if check_ha_integration_mode; then
            # MQTT integration already present - the user is on the z2m stack.
            enable_and_start_services
            log "Post-installation completed successfully - services enabled for MQTT mode"
        else
            # ZHA mode (or no integration yet) - keep z2m disabled.
            disable_services
            log "Post-installation completed successfully - services disabled for ZHA mode"
        fi
    fi
fi

exit 0

