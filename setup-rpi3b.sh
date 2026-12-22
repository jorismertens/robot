#!/usr/bin/env bash
#
# setup-rpi3b.sh - installs all software required on the robot car's Raspberry Pi 3B.
# Assumes Raspberry Pi OS (64-bit Lite, Bookworm or newer) is already installed and online.
# See robot-car-hardware-wiring-software.md, section 5.1.
#
# Usage:   sudo ./setup-rpi3b.sh [--with-voice] [--no-reboot-prompt]
#   --with-voice        also install the optional offline speech recognition (Vosk)
#   --no-reboot-prompt  do not ask about rebooting at the end
#
# Safe to run more than once.

set -euo pipefail

# ---------------------------------------------------------------- settings
ROBOT_USER="robot"                 # dedicated non-root service account
ROBOT_HOME="/opt/robot"
VENV_DIR="${ROBOT_HOME}/venv"
APP_DIR="${ROBOT_HOME}/app"
ENV_DIR="/etc/robot"
ENV_FILE="${ENV_DIR}/robot.env"
LOCK_FILE="${ROBOT_HOME}/requirements.lock"
SERVICE_FILE="/etc/systemd/system/robot.service"

WITH_VOICE=0
ASK_REBOOT=1
for arg in "$@"; do
  case "$arg" in
    --with-voice) WITH_VOICE=1 ;;
    --no-reboot-prompt) ASK_REBOOT=0 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

log()  { printf '\n==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- pre-flight
[[ $EUID -eq 0 ]] || die "Run as root: sudo $0"

if [[ -r /proc/device-tree/model ]]; then
  MODEL="$(tr -d '\0' < /proc/device-tree/model)"
  [[ "$MODEL" == *"Raspberry Pi 3 Model B"* ]] || warn "Detected '${MODEL}', this script targets a Raspberry Pi 3 Model B."
else
  warn "Cannot read the Pi model; continuing."
fi

[[ "$(uname -m)" == "aarch64" ]] || warn "Not a 64-bit OS ($(uname -m)). 64-bit Raspberry Pi OS Lite is recommended."

command -v apt-get >/dev/null || die "apt-get not found. Raspberry Pi OS (Debian) is required."

# Boot config location differs between Bookworm (/boot/firmware) and older releases.
if [[ -f /boot/firmware/config.txt ]]; then
  BOOT_CONFIG="/boot/firmware/config.txt"
else
  BOOT_CONFIG="/boot/config.txt"
fi

# Network check over HTTPS (certificate validation stays on).
curl --silent --show-error --fail --max-time 15 --head https://pypi.org >/dev/null \
  || die "No HTTPS access to pypi.org. Check Wi-Fi/network and the system clock."

export DEBIAN_FRONTEND=noninteractive

# ---------------------------------------------------------------- OS packages
log "Updating the OS package index and upgrading installed packages"
apt-get update
apt-get -y upgrade

log "Installing OS packages"
# python3-picamera2, python3-opencv, python3-numpy, python3-lgpio come from the OS
# because they are built for the Pi (the pip wheels are large and slow to build on a 3B).
APT_PACKAGES=(
  python3 python3-venv python3-pip
  python3-picamera2 python3-opencv python3-numpy
  python3-gpiozero python3-lgpio
  i2c-tools
  git ca-certificates curl
)
# rpicam-apps (Bookworm) replaces libcamera-apps (Bullseye); install whichever exists.
if apt-cache show rpicam-apps-lite >/dev/null 2>&1; then
  APT_PACKAGES+=(rpicam-apps-lite)
elif apt-cache show libcamera-apps-lite >/dev/null 2>&1; then
  APT_PACKAGES+=(libcamera-apps-lite)
fi
if [[ $WITH_VOICE -eq 1 ]]; then
  APT_PACKAGES+=(libportaudio2 alsa-utils)
fi
apt-get install -y --no-install-recommends "${APT_PACKAGES[@]}"

# ---------------------------------------------------------------- Pi interfaces
log "Configuring interfaces: enable I2C and camera; keep SPI, serial console and VNC disabled"
if command -v raspi-config >/dev/null; then
  raspi-config nonint do_i2c 0                     # 0 = enable
  raspi-config nonint do_spi 1 || true             # 1 = disable (GPIO 7/8/11 are used by the ultrasonic sensors)
  raspi-config nonint do_serial_cons 1 || true     # disable the serial login console
  raspi-config nonint do_vnc 1 || true             # no VNC server on the car
else
  warn "raspi-config not found; enabling I2C directly in ${BOOT_CONFIG}"
  grep -q '^dtparam=i2c_arm=on' "$BOOT_CONFIG" || echo 'dtparam=i2c_arm=on' >> "$BOOT_CONFIG"
fi

# Make sure the libcamera stack auto-detects the CSI camera (Camera Module v2 / v3).
if grep -q '^camera_auto_detect=' "$BOOT_CONFIG"; then
  sed -i 's/^camera_auto_detect=.*/camera_auto_detect=1/' "$BOOT_CONFIG"
else
  echo 'camera_auto_detect=1' >> "$BOOT_CONFIG"
fi
# The legacy camera stack must be off, or picamera2 cannot open the camera.
sed -i '/^start_x=1/d;/^gpu_mem=.*camera/d' "$BOOT_CONFIG"

# i2c-dev must load at boot so /dev/i2c-1 exists.
echo i2c-dev > /etc/modules-load.d/robot-i2c.conf

# ---------------------------------------------------------------- service account
log "Creating the unprivileged service account '${ROBOT_USER}'"
if ! id "$ROBOT_USER" >/dev/null 2>&1; then
  useradd --system --create-home --home-dir "$ROBOT_HOME" --shell /usr/sbin/nologin "$ROBOT_USER"
fi
for grp in gpio i2c video audio; do
  getent group "$grp" >/dev/null && usermod -aG "$grp" "$ROBOT_USER"
done
install -d -o "$ROBOT_USER" -g "$ROBOT_USER" -m 0750 "$ROBOT_HOME" "$APP_DIR"

# ---------------------------------------------------------------- Python environment
log "Creating the Python virtual environment (with access to the OS-provided picamera2/OpenCV)"
if [[ ! -x "${VENV_DIR}/bin/python" ]]; then
  sudo -u "$ROBOT_USER" python3 -m venv --system-site-packages "$VENV_DIR"
fi

PIP_PACKAGES=(
  pip
  gpiozero                          # GPIO (lgpio backend is installed via apt)
  adafruit-circuitpython-servokit   # PCA9685 servo driver
  "paho-mqtt"                       # MQTT client with TLS support
  requests                          # HTTPS calls to IBM APIs
  boto3                             # S3 API for IBM Cloud Object Storage
  pytest                            # tests that run without hardware
)
if [[ $WITH_VOICE -eq 1 ]]; then
  PIP_PACKAGES+=(vosk sounddevice)
fi

log "Installing Python packages (latest stable versions)"
sudo -u "$ROBOT_USER" "${VENV_DIR}/bin/python" -m pip install --no-cache-dir --upgrade "${PIP_PACKAGES[@]}"

log "Writing the dependency lock file ${LOCK_FILE}"
sudo -u "$ROBOT_USER" "${VENV_DIR}/bin/python" -m pip freeze --exclude-editable > "$LOCK_FILE"

# ---------------------------------------------------------------- configuration and secrets
log "Preparing the secrets file ${ENV_FILE} (no secrets are written by this script)"
install -d -o root -g "$ROBOT_USER" -m 0750 "$ENV_DIR"
if [[ ! -f "$ENV_FILE" ]]; then
  cat > "$ENV_FILE" <<'EOF'
# Robot configuration. Readable by root and the 'robot' group only. Never commit this file.
# Fill in the values, then: sudo systemctl restart robot
MQTT_HOST=
MQTT_PORT=8883
MQTT_USERNAME=
MQTT_PASSWORD=
WATSONX_URL=
WATSONX_PROJECT_ID=
WATSONX_API_KEY=
COS_ENDPOINT=
COS_BUCKET_SNAPSHOTS=
COS_BUCKET_TELEMETRY=
COS_ACCESS_KEY_ID=
COS_SECRET_ACCESS_KEY=
EOF
fi
chown root:"$ROBOT_USER" "$ENV_FILE"
chmod 0640 "$ENV_FILE"

# ---------------------------------------------------------------- systemd unit
log "Installing the systemd unit (installed but NOT enabled until the robot application is deployed)"
cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=Robot car controller
After=network-online.target
Wants=network-online.target
ConditionPathExists=${APP_DIR}/main.py

[Service]
Type=simple
User=${ROBOT_USER}
Group=${ROBOT_USER}
SupplementaryGroups=gpio i2c video audio
WorkingDirectory=${APP_DIR}
EnvironmentFile=${ENV_FILE}
ExecStart=${VENV_DIR}/bin/python ${APP_DIR}/main.py
Restart=on-failure
RestartSec=3
# Hardening
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
ReadWritePaths=${APP_DIR}
ProtectKernelTunables=true
ProtectControlGroups=true

[Install]
WantedBy=multi-user.target
EOF
chmod 0644 "$SERVICE_FILE"
systemctl daemon-reload

# ---------------------------------------------------------------- verification
log "Verifying the installation"
FAIL=0
check() {  # check <description> <command...>
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then printf '  [ok]   %s\n' "$desc"; else printf '  [FAIL] %s\n' "$desc"; FAIL=1; fi
}
PY="${VENV_DIR}/bin/python"
check "picamera2 imports"           "$PY" -c "import picamera2"
check "OpenCV imports (cv2)"        "$PY" -c "import cv2, numpy"
check "OpenCV ArUco available"      "$PY" -c "import cv2; cv2.aruco"
check "gpiozero imports"            "$PY" -c "import gpiozero"
check "lgpio imports"               "$PY" -c "import lgpio"
check "ServoKit imports"            "$PY" -c "from adafruit_servokit import ServoKit"
check "paho-mqtt imports"           "$PY" -c "import paho.mqtt.client"
check "requests imports"            "$PY" -c "import requests"
check "boto3 imports"               "$PY" -c "import boto3"
[[ $WITH_VOICE -eq 1 ]] && check "Vosk imports" "$PY" -c "import vosk"
check "i2cdetect installed"         command -v i2cdetect

echo
echo "Installed versions:"
"$PY" -m pip list 2>/dev/null | grep -Ei '^(gpiozero|adafruit-circuitpython-servokit|paho-mqtt|requests|boto3|pytest|vosk) ' || true

[[ $FAIL -eq 0 ]] || die "Some checks failed. Review the output above."

cat <<EOF

Installation complete.

Next steps:
  1. Reboot so the I2C/camera settings and group memberships take effect.
  2. Test the camera:        rpicam-hello --list-cameras
  3. Test the servo driver:  i2cdetect -y 1        (PCA9685 should appear at 0x40)
  4. Fill in ${ENV_FILE} (root/robot group only).
  5. Copy the robot application to ${APP_DIR}/main.py, then:
       sudo systemctl enable --now robot
  6. SSH hardening is not changed by this script. Use key-based login only.
  7. The Pi opens no inbound ports; keep it that way (outbound TLS to MQTT only).
EOF

if [[ $ASK_REBOOT -eq 1 && -t 0 ]]; then
  read -r -p "Reboot now? [y/N] " answer
  [[ "${answer,,}" == "y" ]] && systemctl reboot
fi
