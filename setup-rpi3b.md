# `setup-rpi3b.sh` — What the Script Does

[`setup-rpi3b.sh`](setup-rpi3b.sh) installs and configures all software that runs **on the car's Raspberry Pi 3B**. It implements section 5.1 of [`robot-car-hardware-wiring-software.md`](robot-car-hardware-wiring-software.md).

It does **not** install the robot application itself, and it does not set up the OpenShift, watsonx.ai or IBM Cloud Object Storage sides (sections 5.2 to 5.4 of the guide). Those run in the cloud.

---

## Prerequisites

| Item | Requirement |
|---|---|
| Board | Raspberry Pi 3 Model B (the script warns on other models) |
| OS | Raspberry Pi OS Lite, 64-bit, Bookworm or newer, already installed and booted |
| Network | Working Wi-Fi with HTTPS access to the internet, and a correct system clock |
| Privileges | Run as root (`sudo`) |

---

## Usage

```bash
chmod +x setup-rpi3b.sh
sudo ./setup-rpi3b.sh                 # standard install
sudo ./setup-rpi3b.sh --with-voice    # also install offline speech recognition (Vosk)
sudo ./setup-rpi3b.sh --no-reboot-prompt
```

| Option | Effect |
|---|---|
| `--with-voice` | Adds `libportaudio2`, `alsa-utils`, and the Python packages `vosk` and `sounddevice` (optional voice control) |
| `--no-reboot-prompt` | Skips the "Reboot now?" question at the end |
| `-h`, `--help` | Prints the usage header |

The script is **idempotent**: running it again updates packages and re-applies settings without breaking an existing install. It stops at the first error (`set -euo pipefail`).

---

## Step-by-Step

```mermaid
flowchart TD
    A["1. Pre-flight checks"] --> B["2. Update OS and install apt packages"]
    B --> C["3. Configure Pi interfaces"]
    C --> D["4. Create 'robot' service account"]
    D --> E["5. Create Python venv and install packages"]
    E --> F["6. Write lock file"]
    F --> G["7. Create secrets template"]
    G --> H["8. Install systemd unit"]
    H --> I["9. Verify imports"]
    I --> J["10. Print next steps, offer reboot"]
```

### 1. Pre-flight checks

- Stops unless run as root.
- Reads `/proc/device-tree/model` and warns if the board is not a Pi 3 Model B.
- Warns if the OS is not 64-bit (`aarch64`).
- Stops if `apt-get` is missing (not a Debian-based OS).
- Picks the boot config file: `/boot/firmware/config.txt` (Bookworm) or `/boot/config.txt` (older).
- Makes a `HEAD` request to `https://pypi.org` with certificate validation on. It stops if this fails, so a broken network fails early rather than half-way through.

### 2. OS packages (apt)

Runs `apt-get update` and `apt-get upgrade`, then installs:

| Package | Why |
|---|---|
| `python3`, `python3-venv`, `python3-pip` | Python runtime and virtual environments |
| `python3-picamera2` | Camera access through libcamera |
| `python3-opencv`, `python3-numpy` | Computer vision (object positioning, ArUco marker) |
| `python3-gpiozero`, `python3-lgpio` | GPIO control for motors, ultrasonic sensors and the e-stop |
| `i2c-tools` | `i2cdetect`, to confirm the PCA9685 servo driver at address 0x40 |
| `rpicam-apps-lite` (or `libcamera-apps-lite` on older OS releases) | `rpicam-hello` and other camera test tools |
| `git`, `ca-certificates`, `curl` | Source control and TLS certificate store |

`picamera2`, OpenCV, NumPy and `lgpio` come from apt instead of pip. They are built for the Pi, and compiling or downloading large wheels on a 1 GB Pi 3B is slow and may run out of memory.

### 3. Pi interfaces and boot configuration

| Setting | Action | Reason |
|---|---|---|
| I2C | Enabled | Needed for the PCA9685 servo driver (GPIO 2 and 3) |
| SPI | Disabled | GPIO 7, 8 and 11 are used by the ultrasonic sensors |
| Serial console | Disabled | Not needed, and keeps UART pins free |
| VNC | Disabled | No remote desktop on the car, smaller attack surface |
| Camera | `camera_auto_detect=1` is set, and the legacy `start_x=1` line is removed | `picamera2` needs the libcamera stack, not the legacy stack |
| `i2c-dev` kernel module | Loaded at boot via `/etc/modules-load.d/robot-i2c.conf` | Creates `/dev/i2c-1` |

If `raspi-config` is not found, the script falls back to adding `dtparam=i2c_arm=on` to the boot config.

### 4. Service account

Creates a **system user `robot`** (no login shell, home `/opt/robot`) and adds it to the `gpio`, `i2c`, `video` and `audio` groups. The robot software runs as this user, never as root. The app directory `/opt/robot/app` is created with mode `0750`.

### 5. Python virtual environment

Creates `/opt/robot/venv` with `--system-site-packages`, so it can use the apt-installed `picamera2`, OpenCV and `lgpio`. Then it installs the latest stable versions of:

| Package | Purpose |
|---|---|
| `gpiozero` | GPIO API |
| `adafruit-circuitpython-servokit` | PCA9685 servo control |
| `paho-mqtt` | MQTT client (TLS) for telemetry and drive commands |
| `requests` | HTTPS calls to IBM watsonx.ai |
| `boto3` | S3 API for IBM Cloud Object Storage |
| `pytest` | Tests for code that needs no hardware |
| `vosk`, `sounddevice` | Only with `--with-voice` |

Installed with `--no-cache-dir` to save SD-card space and RAM.

### 6. Lock file

Writes the exact installed versions to `/opt/robot/requirements.lock` (`pip freeze`). Keep this file with your build records so the install can be reproduced. Re-run the script when you want newer versions, and review the lock-file diff.

### 7. Secrets template

Creates `/etc/robot/robot.env` **only if it does not exist**, with empty placeholders:

```
MQTT_HOST, MQTT_PORT, MQTT_USERNAME, MQTT_PASSWORD
WATSONX_URL, WATSONX_PROJECT_ID, WATSONX_API_KEY
COS_ENDPOINT, COS_BUCKET_SNAPSHOTS, COS_BUCKET_TELEMETRY
COS_ACCESS_KEY_ID, COS_SECRET_ACCESS_KEY
```

Permissions are `root:robot`, mode `0640`. The script never writes real secrets, and an existing file is not overwritten. Never commit this file to Git.

### 8. systemd service

Installs `/etc/systemd/system/robot.service`, which runs `/opt/robot/venv/bin/python /opt/robot/app/main.py` as the `robot` user:

- Reads its environment from `/etc/robot/robot.env`.
- Starts after the network is up and restarts on failure (3 s delay).
- Only starts if `main.py` exists (`ConditionPathExists`).
- Hardened: `NoNewPrivileges`, `ProtectSystem=strict`, `ProtectHome`, `PrivateTmp`, kernel and cgroup protection. Only `/opt/robot/app` is writable.

The unit is **installed but not enabled**, because the application does not exist yet.

### 9. Verification

Imports each library from the virtual environment and prints `[ok]` or `[FAIL]`:

`picamera2`, `cv2` + `numpy`, `cv2.aruco`, `gpiozero`, `lgpio`, `adafruit_servokit`, `paho.mqtt`, `requests`, `boto3`, (`vosk` if requested), and the `i2cdetect` command. It also lists the installed versions. If any check fails, the script exits with an error.

### 10. Finish

Prints the next steps and, if run from a terminal, asks whether to reboot. A reboot is needed for the I2C setting, camera configuration and group memberships to take effect.

---

## After the Script

1. **Reboot** the Pi.
2. **Test the camera:** `rpicam-hello --list-cameras`
3. **Test the servo driver:** `i2cdetect -y 1` should show `40` (the PCA9685).
4. **Fill in** `/etc/robot/robot.env` (`sudo nano /etc/robot/robot.env`).
5. **Deploy the application** to `/opt/robot/app/main.py`, then run:
   ```bash
   sudo systemctl enable --now robot
   sudo journalctl -u robot -f      # follow the logs
   ```

---

## What the Script Creates or Changes

| Path | Content |
|---|---|
| `/opt/robot/` | Service account home |
| `/opt/robot/venv/` | Python virtual environment |
| `/opt/robot/app/` | Place for the robot application |
| `/opt/robot/requirements.lock` | Exact installed Python versions |
| `/etc/robot/robot.env` | Secrets template (0640, `root:robot`) |
| `/etc/systemd/system/robot.service` | systemd unit (not enabled) |
| `/etc/modules-load.d/robot-i2c.conf` | Loads `i2c-dev` at boot |
| `/boot/firmware/config.txt` (or `/boot/config.txt`) | Camera auto-detect, I2C |
| System settings | I2C on, SPI / serial console / VNC off |

---

## Security Notes

| Topic | How the script handles it |
|---|---|
| Privileges | The robot runs as an unprivileged account, not root |
| Secrets | Only an empty template is written, with restricted permissions. No secrets in code or Git |
| Network | Downloads use HTTPS with certificate validation. The script opens no inbound ports and installs no listening services |
| Dependencies | Latest stable versions, recorded in a lock file. Run a vulnerability scan on the lock file (for example `pip-audit`) before relying on it |
| SSH | **Not changed.** Set up key-based login and disable password login yourself, so you cannot be locked out during setup |

---

## Troubleshooting

| Symptom | Likely cause and fix |
|---|---|
| `No HTTPS access to pypi.org` | Wi-Fi is down, or the system clock is wrong (certificates fail). Check `date` and `ping` |
| `[FAIL] picamera2 imports` | The venv was created without system packages. Delete `/opt/robot/venv` and re-run the script |
| `rpicam-hello` shows no camera | Check the CSI ribbon (contacts face the correct way) and reboot once after the first run |
| `i2cdetect` shows no `40` | Check SDA/SCL wiring, PCA9685 3.3 V and GND, and that you rebooted after the script |
| `Permission denied` on GPIO or I2C | Log out and back in or reboot. Group membership applies only to new sessions |
| Warning about 32-bit OS | Re-flash with Raspberry Pi OS Lite 64-bit (the Pi 3B supports it) |
