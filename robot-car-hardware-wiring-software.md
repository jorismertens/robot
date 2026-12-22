# Robot Car with Arm — Hardware, Wiring and Software Requirements

Scope: what to buy, how to connect it, and what to install. It contains no application code.
This document supersedes the hardware list in `self-driving-robot-car-plan.md` (which assumed a Pi 4/5 and 2 motors).

---

## 1. Requirements Coverage

| Requirement | Priority | Realised by |
|---|---|---|
| Remote-controlled car | Essential | 4 DC motors, 2 dual H-bridge drivers, control via OpenShift dashboard |
| Live camera video | Essential | Pi Camera Module (CSI) |
| Obstacle detection | Essential | 3x ultrasonic sensors (front, left, right) |
| Working arm with gripper | Essential | 6 servos (5-DOF + gripper) on an I2C servo driver |
| AI object recognition | Essential | IBM watsonx.ai vision model (cloud) plus local OpenCV for positioning |
| Pick up object and place in Storage-box | Essential | Arm, gripper, box on the rear deck, marker on the box |
| Live dashboard with telemetry | Essential | Dashboard app on Red Hat OpenShift, telemetry over MQTT |
| Red Hat OpenShift integration | Essential | Dashboard, MQTT broker, and API gateway run on OpenShift |
| IBM watsonx integration | Essential | watsonx.ai project and vision model |
| IBM Storage integration | Essential | IBM Cloud Object Storage bucket (S3 API) for snapshots and logs |
| Development with IBM Bob | Essential | All code written and reviewed in IBM Bob (see section 6) |
| Fully autonomous navigation | Stretch goal | Software on top of the same hardware (no extra parts) |
| Voice control | Optional | USB microphone |

**Design constraint: the Raspberry Pi 3B** has 1 GB RAM, 4x Cortex-A53, 2.4 GHz Wi-Fi only and a 40-pin header. Consequences:
- Heavy AI runs in the cloud (watsonx.ai), not on the Pi.
- Servos need an external PWM driver, because the Pi has too few hardware PWM channels.
- Video is limited to roughly 640x480 at 15 fps over Wi-Fi.

---

## 2. Hardware Required (Bill of Materials)

### 2.1 Core

| # | Part | Qty | Notes |
|---|---|---|---|
| 1 | Raspberry Pi 3 Model B | 1 | The base controller |
| 2 | microSD card, 32 GB, A1/A2, high endurance | 1 | |
| 3 | Pi Camera Module 3 (or v2) with 15-pin CSI ribbon | 1 | Mounted at the front, tilted down about 30 degrees to see the gripper workspace |
| 4 | 4WD robot chassis kit with 4 geared DC motors (6 V) | 1 | Each wheel has its own motor and wires, so you get skid steering |
| 5 | L298N dual H-bridge motor driver module | 2 | One per side pair (4 motor channels in total) |

### 2.2 Sensing

| # | Part | Qty | Notes |
|---|---|---|---|
| 6 | HC-SR04 ultrasonic sensor | 3 | Front, left and right. The HC-SR04P (3.3 V) variant avoids the voltage divider |
| 7 | Resistors 1 kOhm and 2 kOhm | 3 each | Echo-line divider (5 V to 3.3 V), one set per sensor |
| 8 | ArUco marker (printed, about 6 cm) | 1 | Stuck on the Storage-box so the car can locate it |
| 9 | Emergency-stop push button (normally open) | 1 | Wired to a GPIO and ground |
| 10 | USB microphone | 1 | Optional (voice control) |

### 2.3 Robot Arm

| # | Part | Qty | Notes |
|---|---|---|---|
| 11 | 5-DOF arm kit with gripper, metal brackets | 1 | Reach of at least 25 cm, mounted at the front centre |
| 12 | MG996R servo (high torque) | 3 | Base rotation, shoulder, elbow |
| 13 | MG90S servo (metal gear) | 3 | Wrist pitch, wrist roll, gripper |
| 14 | PCA9685 16-channel I2C PWM/servo driver | 1 | Controls all 6 servos |
| 15 | Large capacitor, 1000 uF / 16 V | 1 | Across the servo power rail (absorbs surges) |

### 2.4 Storage-box (physical)

| # | Part | Qty | Notes |
|---|---|---|---|
| 16 | Open-top box, about 15 x 10 x 8 cm, light plastic or 3D-printed | 1 | On the rear deck, inside the arm's reach circle. Fix it with bolts or Velcro |
| 17 | Test objects (cubes or balls, 3 to 5 cm, light) | several | Must fit the gripper opening |

### 2.5 Power

| # | Part | Qty | Notes |
|---|---|---|---|
| 18 | 2S (7.4 V) Li-ion/LiPo pack, 5000 mAh or more, with BMS or low-voltage alarm | 1 | Main battery |
| 19 | Main power switch (rated 15 A or more) | 1 | |
| 20 | Inline fuse holder with 10 A fuse | 1 | Protects against shorts |
| 21 | Step-down converter 7.4 V to 5.1 V, at least 3 A | 1 | Powers the Raspberry Pi (with micro-USB lead) |
| 22 | Step-down converter 7.4 V to 6 V, at least 10 A, adjustable | 1 | Powers the servos only. A 3 A LM2596 module is NOT sufficient |
| 23 | Terminal block or distribution board | 1 | Common ground (star point) |
| 24 | Battery charger matching the pack | 1 | |

### 2.6 Wiring and Mechanical

| # | Part | Notes |
|---|---|---|
| 25 | Dupont jumper wires (M-F, F-F) | About 60 |
| 26 | 18 AWG silicone wire (red/black) | Battery, motors and servo rail |
| 27 | Breadboard or perfboard with screw terminals | Sensor wiring |
| 28 | Standoffs, M3 screws, cable ties, Velcro | Mounting |
| 29 | Heat sink for the Pi (optional) | Sustained video streaming warms the Pi |

---

## 3. Mechanical Layout

```
          FRONT
   [Cam]  (tilted down)
   [US-L] [US-F] [US-R]       US = ultrasonic sensors
      +-----------------+
      |   ARM (base)    |      Arm base at front centre
      |                 |
      |  Pi + drivers   |      Electronics on the middle deck
      |  battery        |
      |                 |
      |  [Storage-box]  |      Rear deck, with ArUco marker
      +-----------------+
   FL, FR wheels in front   RL, RR wheels at the rear
          REAR
```

Keep the heavy battery low and centred. A top-heavy arm tips the car when it reaches out, so fold the arm to a low "parked" pose while driving.

---

## 4. Wiring

### 4.1 Power Distribution

```mermaid
flowchart LR
    BAT["2S battery 7.4 V"] --> FUSE["10 A fuse"]
    FUSE --> SW["Main switch"]
    SW --> BUS["Power bus 7.4 V"]
    BUS --> D1["L298N #1 (front)"]
    BUS --> D2["L298N #2 (rear)"]
    BUS --> B5["Buck 5.1 V / 3 A"]
    BUS --> B6["Buck 6 V / 10 A"]
    B5 --> PI["Raspberry Pi 3B (micro-USB)"]
    B6 --> PCA["PCA9685 V+ terminal"]
    PCA --> SERVOS["6 servos"]
    D1 --> M1["Motors FL, FR"]
    D2 --> M2["Motors RL, RR"]
    PI -. "5 V pin" .-> SENS["3x HC-SR04"]
```

Rules:
1. All grounds (battery, both bucks, both L298N, PCA9685, Pi) meet at **one common ground point**.
2. Do not power servos from the Pi. Servo stall current can exceed 2 A each and would reset the Pi.
3. Do not power the Pi from the L298N 5 V output.
4. Remove the ENA/ENB jumpers on both L298N boards so the PWM signal from the Pi controls speed.
5. Put the 1000 uF capacitor across the PCA9685 V+ and GND terminals.
6. Check polarity with a multimeter **before** connecting the Pi or the servos.

### 4.2 Signal Wiring Overview

```mermaid
flowchart TB
    PI["Raspberry Pi 3B 40-pin header"]
    PI -- "CSI ribbon" --> CAM["Camera Module"]
    PI -- "I2C SDA/SCL" --> PCA["PCA9685"]
    PCA --> S0["Servo 0 base"]
    PCA --> S1["Servo 1 shoulder"]
    PCA --> S2["Servo 2 elbow"]
    PCA --> S3["Servo 3 wrist pitch"]
    PCA --> S4["Servo 4 wrist roll"]
    PCA --> S5["Servo 5 gripper"]
    PI -- "3 GPIO each: IN1, IN2, EN" --> L1["L298N #1 front"]
    PI -- "3 GPIO each: IN1, IN2, EN" --> L2["L298N #2 rear"]
    L1 --> FL["Motor FL"]
    L1 --> FR["Motor FR"]
    L2 --> RL["Motor RL"]
    L2 --> RR["Motor RR"]
    PI -- "TRIG / ECHO via divider" --> US["3x HC-SR04"]
    PI -- "GPIO + GND" --> ES["E-stop button"]
    PI -- "USB" --> MIC["USB microphone (optional)"]
```

### 4.3 GPIO Pin Assignment (BCM numbering)

**Motor drivers**

| Motor | Driver | Signal | BCM GPIO | Physical pin |
|---|---|---|---|---|
| Front-left (FL) | L298N #1, channel A | IN1 | 17 | 11 |
| | | IN2 | 27 | 13 |
| | | ENA (PWM) | 12 | 32 |
| Front-right (FR) | L298N #1, channel B | IN3 | 22 | 15 |
| | | IN4 | 23 | 16 |
| | | ENB (PWM) | 13 | 33 |
| Rear-left (RL) | L298N #2, channel A | IN1 | 24 | 18 |
| | | IN2 | 25 | 22 |
| | | ENA (PWM) | 5 | 29 |
| Rear-right (RR) | L298N #2, channel B | IN3 | 26 | 37 |
| | | IN4 | 20 | 38 |
| | | ENB (PWM) | 21 | 40 |

Motor-output terminals: OUT1/OUT2 go to the channel A motor, OUT3/OUT4 to the channel B motor. If a wheel turns the wrong way, swap its two motor wires (do not re-pin).
Left-side motors are mounted mirrored, so check the forward direction of each wheel during the bench test.

**Arm driver (I2C)**

| Signal | BCM GPIO | Physical pin |
|---|---|---|
| SDA | 2 | 3 |
| SCL | 3 | 5 |
| PCA9685 VCC (logic 3.3 V) | 3.3 V | 1 |
| PCA9685 GND | GND | 9 |

Servo channels on the PCA9685: 0 = base, 1 = shoulder, 2 = elbow, 3 = wrist pitch, 4 = wrist roll, 5 = gripper. The default I2C address is 0x40.

**Ultrasonic sensors**

| Sensor | TRIG (BCM / pin) | ECHO (BCM / pin) |
|---|---|---|
| Front | 16 / 36 | 19 / 35 |
| Left | 4 / 7 | 7 / 26 |
| Right | 8 / 24 | 11 / 23 |

Each sensor: VCC to Pi 5 V (pin 2 or 4), GND to ground.

**Echo-line voltage divider (required for 5 V HC-SR04)**

```
 ECHO --- 1 kOhm ---+--- GPIO input
                     |
                   2 kOhm
                     |
                    GND
```

The Pi GPIO is 3.3 V only. Connecting 5 V directly to an input can permanently damage the Pi.

**Other**

| Item | BCM GPIO | Physical pin |
|---|---|---|
| E-stop button (other side to GND, internal pull-up) | 6 | 31 |
| Camera | CSI connector | n/a |
| Microphone | USB port | n/a |

Pins 8 and 10 (UART) stay free. Keep SPI disabled, because GPIO 7, 8 and 11 are reused by the ultrasonic sensors.

### 4.4 Bring-up Order (reduces the risk of damage)

1. Mount the mechanics. Leave the battery disconnected.
2. Wire power only. Check voltages: 7.4 V bus, 5.1 V Pi rail, 6.0 V servo rail.
3. Connect the Pi, boot it, and test the camera.
4. Connect the PCA9685 and one servo. Confirm it responds, then add the others one at a time, centring each horn before attaching the arm.
5. Connect the motor drivers with the wheels lifted off the table. Test each wheel's direction.
6. Connect the ultrasonic sensors (with dividers) and check the distance readings.
7. Test the e-stop. It must cut motor output immediately.
8. Do a first drive at low speed with the arm in its parked pose.

---

## 5. Software Requirements

### 5.1 Raspberry Pi (on the car)

| Item | Requirement |
|---|---|
| Operating system | Latest stable Raspberry Pi OS, 64-bit, Lite (no desktop). The Pi 3B supports 64-bit |
| Python | The Python 3 version shipped with that OS release |
| Camera stack | libcamera with the `picamera2` library |
| Computer vision | OpenCV (from the OS package or a current wheel) and NumPy |
| GPIO | `gpiozero` with the `lgpio` backend |
| Servo driver | A maintained PCA9685 library (for example the Adafruit ServoKit package) |
| Messaging | An MQTT client library with TLS support |
| HTTP / IBM APIs | `requests` (HTTPS only) |
| Object storage | An S3-compatible client (for example `boto3`) |
| Interfaces to enable | I2C and camera. Leave SPI, serial console and VNC disabled |
| Service management | `systemd` unit that starts the robot software on boot and restarts it on failure |
| Optional (voice) | Offline speech recognition (for example Vosk) or IBM Watson Speech to Text |

Pin each dependency to the latest stable version when you build, and keep a lock file. For reference, the latest versions found on 2026-12-22 were: Flask 3.1.3, gpiozero 2.0.1, requests 2.34.2, boto3 1.45.6, adafruit-circuitpython-servokit 1.3.24. Re-check them before the build.

### 5.2 Red Hat OpenShift (cloud side)

| Component | Purpose |
|---|---|
| OpenShift cluster | Red Hat OpenShift on IBM Cloud, OpenShift Developer Sandbox, or OpenShift Local for development |
| `oc` CLI | Deploy and manage workloads |
| MQTT broker | Receives telemetry and sends drive commands. Use a Red Hat-supported broker image |
| Dashboard application | Live video, telemetry gauges, drive and arm controls, robot state |
| Telemetry store and charts | OpenShift user-workload monitoring with Grafana, or a small database |
| Route with TLS | HTTPS access to the dashboard |
| Authentication | OpenShift OAuth or an OpenID Connect provider (SAML/OIDC, per IBM policy) |
| Secrets | OpenShift Secrets (or IBM Cloud Secrets Manager) for all keys and passwords |

Container images must come from the Red Hat registry (`registry.redhat.io`, UBI minimal bases), run as non-root, and be scanned before deployment.

### 5.3 IBM watsonx.ai

| Item | Requirement |
|---|---|
| Account | IBM Cloud account with a watsonx.ai Runtime service instance |
| Project | A watsonx.ai project, and its project ID |
| Credentials | IBM Cloud API key (scoped to this project) |
| Model | A vision-capable model from the watsonx.ai catalogue. Documented choices: `meta-llama/llama-3-2-90b-vision-instruct` (multitenant). `llama-3-2-11b-vision-instruct` is marked Deprecated in the docs. `granite-vision-3-3-2b` is deploy-on-demand only |
| API | The chat endpoint accepts a text part and an image part (base64-encoded image) in one message |
| Use in this project | Describe and classify what the camera sees, and answer "is this the target object?" |

Important design note: a vision-language model gives labels and descriptions, not reliable pixel coordinates. For picking up an object, use local OpenCV (colour/contour detection, plus the ArUco marker for the Storage-box) for positioning and alignment, and use watsonx.ai for recognition and decisions.
Because the Pi 3B is slow, call watsonx.ai at a low rate (for example once every 2 to 3 seconds, or on demand) and send downscaled JPEG frames.

### 5.4 IBM Storage

| Item | Requirement |
|---|---|
| Service | IBM Cloud Object Storage instance (S3-compatible). IBM Storage Ceph or OpenShift Data Foundation is an alternative if you run storage on the cluster |
| Bucket | One bucket for snapshots and one for telemetry/log archives |
| Credentials | Service ID with HMAC credentials, limited to these buckets (least privilege) |
| Data | Snapshots at detection and pick-up events, periodic telemetry exports |
| Retention | Lifecycle rule (for example 30 days) to limit cost |

### 5.5 Development Environment (IBM Bob)

| Item | Requirement |
|---|---|
| IBM Bob | Installed on your laptop and used for all coding, review, and documentation |
| Project rules | Put project-wide rules in `.bob/rules/` (the security rules already apply) |
| Git repository | One repository, with a `.gitignore` that excludes `.env` files and keys |
| SSH access to the Pi | Key-based only, with password login disabled |
| Test tooling | `pytest` for the code that does not need hardware, using mock GPIO |

### 5.6 Network and Security Requirements

| Topic | Requirement |
|---|---|
| Connectivity | 2.4 GHz Wi-Fi with a stable signal. A mobile hotspot also works |
| Remote control path | The Pi makes **outbound** TLS connections to the OpenShift MQTT broker. No inbound ports are opened on the Pi |
| TLS | TLS 1.2 or higher, certificate validation always on |
| Local services | If a service on the Pi is needed, bind it to `127.0.0.1` or the specific internal IP, never `0.0.0.0` |
| Secrets | Environment variables or a vault. Never in source code or in Git |
| Safety | Hardware e-stop, plus a software watchdog that stops the motors if the command link is lost for more than 1 to 2 seconds |
| Logging | No keys, tokens, or personal data in logs |

---

## 6. Suggested Build Phases

| Phase | Goal | Done when |
|---|---|---|
| 1 | Chassis, power, 4 motors | Car drives in all directions, e-stop works |
| 2 | Camera plus remote control | Live video and driving from the OpenShift dashboard |
| 3 | Obstacle detection | Car stops before hitting a wall |
| 4 | Arm and gripper | Arm moves smoothly and the gripper holds a test object |
| 5 | Watsonx recognition plus pick and place | Car recognises an object, picks it up, and drops it in the Storage-box |
| 6 | Telemetry and IBM Storage | Dashboard shows live data, and snapshots land in the bucket |
| 7 (stretch) | Autonomous navigation | Car finds an object and completes the task unaided |
| 8 (optional) | Voice control | Spoken commands trigger actions |

---

## 7. Checklist Before First Power-On

- [ ] Battery fuse and main switch installed
- [ ] Common ground confirmed with a multimeter
- [ ] 5.1 V and 6.0 V rails measured under no load
- [ ] Servo rail NOT connected to the Pi 5 V
- [ ] Voltage dividers on all three ECHO lines
- [ ] L298N ENA/ENB jumpers removed
- [ ] Wheels lifted off the table for the first motor test
- [ ] E-stop button within reach
- [ ] Arm in its parked pose
