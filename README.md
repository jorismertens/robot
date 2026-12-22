# Robot Car with Arm

A remote-controlled, camera-equipped robot car with a working arm. It spots an object, picks it up and drops it in a storage box on its back deck. A Raspberry Pi 3B drives the car. The thinking, the dashboard and the storage run on **IBM** and **Red Hat** technology.

It is a fun project, and it shows how a small physical device can use enterprise cloud and AI services without needing powerful hardware.

> **Project status:** the hardware design, wiring plan and Pi setup script are done. The robot application is the next step and is built with IBM Bob (see below). This README describes the intended design.

---

## What it does

| Capability | How |
|---|---|
| Drive remotely | 4 DC motors, controlled from a live dashboard |
| See the world | Pi Camera streams live video to the dashboard |
| Avoid obstacles | 3 ultrasonic sensors (front, left, right) stop the car before it hits a wall |
| Recognise objects | A vision model on **IBM watsonx.ai** describes what the camera sees and confirms "is this the target object?" |
| Pick and place | A 5-axis arm with a gripper picks up the object and places it in the storage box |
| Show everything live | A dashboard on **Red Hat OpenShift** shows video, telemetry and controls |
| Keep a record | Snapshots and logs go to **IBM Cloud Object Storage** |
| Stay safe | Hardware emergency stop, plus a software watchdog that halts the motors if the command link drops for more than 1 to 2 seconds |

Stretch goal: fully autonomous operation, where the car finds an object and completes the task unaided. Optional: voice control.

---

## The IBM and Red Hat technology in this project

| Technology | Role in the project |
|---|---|
| **IBM watsonx.ai** | The "brain" for recognition. The car sends a downscaled camera frame and a question to a vision-language model, and gets back a description or a yes/no answer. This keeps heavy AI off the small Pi |
| **Red Hat OpenShift** | Runs the cloud side: the dashboard, the MQTT message broker, and the API gateway, behind a TLS route with OpenShift OAuth login and Secrets for credentials |
| **IBM Cloud Object Storage** | S3-compatible storage for pick-up snapshots, telemetry exports and log archives, with a lifecycle rule to cap cost |
| **IBM Bob** | The AI software engineer used to write, review and document all the code in this project. Project rules in `.bob/rules/` keep the code secure by default |

### Why this split works

A Raspberry Pi 3B has 1 GB of RAM, so it should not run large AI models. Instead:

- **On the car:** fast, local work, such as driving, reading sensors, moving the arm and locating objects with OpenCV.
- **In the cloud:** the heavy work, such as understanding what is in the picture (watsonx.ai), the dashboard (OpenShift) and long-term storage (Cloud Object Storage).

A vision-language model is good at saying *what* it sees, but not at giving exact pixel coordinates. So the project uses both: **watsonx.ai decides what the object is, and local OpenCV works out exactly where to grab it.**

---

## Architecture

```mermaid
flowchart LR
    subgraph CAR["Robot car (Raspberry Pi 3B)"]
        CAM["Camera"]
        SENS["Ultrasonic sensors"]
        DRV["Motor drivers, 4 wheels"]
        ARM["5-axis arm + gripper"]
        CTRL["Robot controller (Python)"]
        CAM --> CTRL
        SENS --> CTRL
        CTRL --> DRV
        CTRL --> ARM
    end

    subgraph OCP["Red Hat OpenShift"]
        MQTT["MQTT broker"]
        DASH["Live dashboard"]
        MQTT <--> DASH
    end

    WX["IBM watsonx.ai<br/>vision model"]
    COS["IBM Cloud Object Storage<br/>snapshots and logs"]
    USER["You, in a browser"]

    CTRL <-- "outbound TLS" --> MQTT
    CTRL -- "camera frame + question" --> WX
    CTRL -- "snapshots, logs" --> COS
    USER <-- "HTTPS" --> DASH
```

The car only makes **outbound** secure connections. No inbound ports are open on the Pi.

---

## How a pick-up works

```mermaid
sequenceDiagram
    participant You
    participant Dash as Dashboard (OpenShift)
    participant Car as Robot car
    participant WX as watsonx.ai
    participant COS as Cloud Object Storage

    You->>Dash: "Pick up the red cube"
    Dash->>Car: Command over MQTT
    Car->>WX: Camera frame: is this the target?
    WX-->>Car: Yes, a red cube
    Car->>Car: OpenCV finds exact position, drives close
    Car->>Car: Arm grips the object, places it in the storage box
    Car->>COS: Save snapshot of the event
    Car-->>Dash: Telemetry and status
    Dash-->>You: Live video and result
```

---

## What is in this repository

| File | What it is |
|---|---|
| [`robot-car-hardware-wiring-software.md`](robot-car-hardware-wiring-software.md) | The build guide: bill of materials, power and signal wiring, GPIO pin map, safe bring-up order, software requirements for every component, and build phases |
| [`setup-rpi3b.sh`](setup-rpi3b.sh) | One script that installs and configures all software on a fresh Raspberry Pi OS install on the Pi 3B |
| [`setup-rpi3b.md`](setup-rpi3b.md) | A step-by-step explanation of what the setup script does |

---

## Getting started

1. **Build the car.** Follow the bill of materials, wiring and bring-up order in [`robot-car-hardware-wiring-software.md`](robot-car-hardware-wiring-software.md). Measure the voltages before you connect the Pi or the servos.
2. **Prepare the Pi.** Install Raspberry Pi OS Lite (64-bit) on the SD card, connect it to Wi-Fi, then run:
   ```bash
   sudo ./setup-rpi3b.sh
   ```
3. **Set up the cloud side.** Create a watsonx.ai project and an IBM Cloud Object Storage bucket, and deploy the dashboard and MQTT broker on OpenShift. Details are in section 5 of the build guide.
4. **Add your credentials** to `/etc/robot/robot.env` on the Pi. Never put keys in source code or Git.
5. **Deploy the robot application** and enable the service:
   ```bash
   sudo systemctl enable --now robot
   ```

---

## Build phases

| Phase | Goal |
|---|---|
| 1 | Chassis, power and 4 motors. The car drives and the e-stop works |
| 2 | Camera and remote control from the OpenShift dashboard |
| 3 | Obstacle detection. The car stops before hitting a wall |
| 4 | Arm and gripper. The gripper holds a test object |
| 5 | watsonx.ai recognition plus pick and place into the storage box |
| 6 | Live telemetry and snapshots in IBM Cloud Object Storage |
| 7 (stretch) | Autonomous navigation |
| 8 (optional) | Voice control |

---

## Security by design

- The car only makes outbound TLS 1.2+ connections, with certificate validation always on.
- Secrets live in environment files and OpenShift Secrets, never in code.
- The robot software runs as an unprivileged user, not root.
- Container images come from the Red Hat registry, run as non-root and are scanned before deployment.
- The dashboard sits behind OpenShift OAuth or OpenID Connect.
- Safety first: a physical e-stop button and a software watchdog.

---

## Safety

This is a moving robot with strong motors and a heavy battery. Test with the wheels lifted off the table, keep the e-stop within reach, and drive the first time at low speed with the arm folded. Check wiring polarity with a multimeter before powering up.

---

## Learn more about the technology

- [IBM watsonx.ai](https://www.ibm.com/products/watsonx-ai)
- [Red Hat OpenShift](https://www.redhat.com/en/technologies/cloud-computing/openshift)
- [IBM Cloud Object Storage](https://www.ibm.com/products/cloud-object-storage)
- [IBM Bob](https://www.ibm.com/products/bob)
