# IBM Partner Mission Rover

**Project- en bouwplan | V1.0**
IBM Infrastructure & AI Ecosystem

Origineel concept: modulaire rover, robotarm en IBM Storage-module.

**Doel:** een werkende, professionele referentierobot bouwen die het IBM Infrastructure & AI-ecosysteem tastbaar maakt en later als basis dient voor een partnerchallenge.

| Startdatum | Deadline | Resultaat |
|---|---|---|
| 21 december 2026 | 28 februari 2027 | Demo-ready V1 |

**Projecteigenaar:** Bas Schueler & Joris Mertens | **Doorlooptijd:** 10 weken | **Status:** ontwerp en voorbereiding

---

## 01 / Projectscope

### Wat moet V1 kunnen?

De rover voert een eenvoudig indoor missieparcours uit: beeld vastleggen, een object herkennen, de robotarm gebruiken om het object op te pakken en in de Storage-box plaatsen. De bediening en telemetrie zijn zichtbaar op een dashboard.

| Functionaliteit | Prioriteit |
|---|---|
| Op afstand bestuurbare robotauto | Essentieel |
| Camera met live videobeelden | Essentieel |
| Obstakeldetectie | Essentieel |
| Werkende robotarm met grijper | Essentieel |
| Objectherkenning met AI | Essentieel |
| Object oppakken en in Storage-box plaatsen | Essentieel |
| Live dashboard met telemetrie | Essentieel |
| Red Hat OpenShift-integratie | Essentieel |
| IBM watsonx-integratie | Essentieel |
| IBM Storage-integratie | Essentieel |
| Ontwikkeling met IBM Bob | Essentieel |
| Volledig autonome navigatie | Streefdoel |
| Spraakbesturing | Optioneel |

### Acceptatie van de eerste versie

- Handmatige modus werkt betrouwbaar; de rover stopt bij een gevaarlijke situatie of bij verbindingsverlies.
- Camera en dashboard tonen het parcours en de robotstatus.
- Een herkenbaar licht testobject wordt opgepakt en afgeleverd in de Storage-box.
- Data en AI-resultaten lopen aantoonbaar via de gekozen IBM/OpenShift-omgeving.

> **Afspraak:** volledige autonomie is een streefdoel. Een betrouwbaar assisted parcours is een aanvaardbare V1-demo als volledige autonomie nog niet haalbaar is.

---

## 02 / Technische architectuur

### Van edge naar enterprise

| Laag | Component en functie |
|---|---|
| Robot / sensoren | Camera, afstandssensoren, wielen, motoren, robotarm en grijper. |
| Edge computing | Raspberry Pi 5: video, lokale applicatie, netwerk en API. |
| Realtime besturing | ESP32: motoren, servo's, sensoren en lokale veiligheidsstop. |
| Communicatie | Wi-Fi, API of MQTT tussen edge en backend. |
| OpenShift | Externe containeromgeving voor backend, deployment en applicatiebeheer. |
| IBM watsonx | AI-diensten voor objectherkenning en interpretatie van gebeurtenissen. |
| IBM Storage | Opslag van telemetrie, beelden en AI-resultaten. |
| IBM Power | Beoogde enterprise compute-infrastructuur; toegang nog te bevestigen. |
| Dashboard / IBM Bob | Dashboard voor monitoring en besturing; IBM Bob als ontwikkel- en testassistent. |

### Data- en controlestroom

| Data van robot naar infrastructuur | Veilige actie terug naar de robot |
|---|---|
| Camera/sensor → Raspberry Pi → OpenShift → AI → IBM Storage/dashboard | Dashboard of AI-event → gecontroleerde opdracht → Raspberry Pi → ESP32 → motoren/arm |

```mermaid
flowchart LR
    subgraph ROVER["Rover (edge)"]
        SENS["Camera, sensoren"]
        PI["Raspberry Pi 5<br/>video, API, netwerk"]
        ESP["ESP32<br/>motoren, servo's, veiligheidsstop"]
        ACT["Motoren en robotarm"]
        SENS --> PI
        PI --> ESP --> ACT
    end

    subgraph BACKEND["Backend"]
        OCP["Red Hat OpenShift<br/>backend en dashboard"]
        WX["IBM watsonx<br/>objectherkenning"]
        STO["IBM Storage<br/>telemetrie, beelden, AI-resultaten"]
        OCP --> WX --> OCP
        OCP --> STO
    end

    PI -- "Wi-Fi, API / MQTT" --> OCP
    OCP -- "gecontroleerde opdracht" --> PI
```

> **Ontwerpkeuze:** OpenShift draait buiten de rover. Veiligheidsfuncties en de basisbesturing blijven lokaal werken; externe AI krijgt geen ongecontroleerde motorbesturing.

---

## 03 / Hardware

### Zes modulaire bouwblokken

We ontwerpen de onderdelen modulair, zodat het referentieontwerp later voor circa tien partnerkits kan worden hergebruikt.

| Module | Onderdelen / ontwerpkeuzes |
|---|---|
| 1. Mobiliteit | Chassis, vier wielen, motoren, bevestigingen en aandrijving. |
| 2. Edge computing | Raspberry Pi 5, ESP32, motorcontroller en aansluitingen. |
| 3. Robotarm | Compacte arm achter Bob, servo's, grijper en bevestiging. |
| 4. Vision & sensoren | Camera, afstandssensoren en houder; bekabeling naar besturing. |
| 5. Behuizing | 3D-geprinte carrosserie, Bob/Babette, Storage-box en IBM-branding. |
| 6. Energie | Accu, passende spanningsvoorziening, laadvoorziening, zekering en hoofdschakelaar. |

### Nog vast te leggen

| Besluit | Status |
|---|---|
| Afmetingen / gewicht | Nog te bepalen |
| Budget prototype | Nog te bepalen |
| Onderdeelkeuze / capaciteit | Nog te bepalen |
| Beschikbare bouwuren per week | Nog te bepalen |

---

## 04 / Weekplanning

Houd de voortgang bij met de selectievakjes. Vul de status en eventuele afwijkingen bij elke fase aan.

### Ontwerp, inkoop en assemblage

**Week 1 | Technisch ontwerp** (21 – 27 december)
- [ ] Definitieve functionaliteiten bepalen
- [ ] Afmetingen van de rover vastleggen
- [ ] Technische architectuur uitwerken
- [ ] Complete bestellijst maken
- [ ] Budget vaststellen

**Week 2 | Onderdelen bestellen** (28 december – 3 januari)
- [ ] Elektronica en mechanische onderdelen bestellen
- [ ] Motoren, wielen en robotarm selecteren
- [ ] 3D-modellen voorbereiden
- [ ] IBM- en OpenShift-toegang regelen

**Week 3 | 3D-ontwerp en chassis** (4 – 10 januari)
- [ ] Chassis ontwerpen
- [ ] Motor- en elektronicabevestigingen ontwerpen
- [ ] Behuizing en Storage-box ontwerpen
- [ ] Eerste onderdelen printen met Bambu Lab P1S

**Week 4 | Mechanische assemblage** (11 – 17 januari)
- [ ] Chassis monteren
- [ ] Wielen en motoren installeren
- [ ] Robotarm en grijper monteren
- [ ] Bob als bestuurder toevoegen
- [ ] Mechanische onderdelen testen

### Elektronica, software en AI

**Week 5 | Elektronica** (18 – 24 januari)
- [ ] Raspberry Pi 5 installeren
- [ ] ESP32 programmeren
- [ ] Accu, motorcontroller en spanningsvoorziening aansluiten
- [ ] Camera en sensoren installeren
- [ ] Veiligheidsstop en gedrag bij verbindingsverlies testen

**Week 6 | Besturing** (25 – 31 januari)
- [ ] Software ontwikkelen met IBM Bob
- [ ] Motoren en robotarm aansturen
- [ ] Webinterface voor handmatige besturing maken
- [ ] Live camerabeelden tonen
- [ ] Obstakeldetectie realiseren

**Week 7 | OpenShift & Storage** (1 – 7 februari)
- [ ] Backend containeriseren
- [ ] Applicaties op OpenShift deployen
- [ ] Robot verbinden met backend
- [ ] Telemetrie en afbeeldingen opslaan
- [ ] Dashboard realiseren

**Week 8 | AI-integratie** (8 – 14 februari)
- [ ] Objectherkenning ontwikkelen
- [ ] watsonx koppelen
- [ ] Herkenning verbinden met robotacties
- [ ] Object oppakken en in Storage-box plaatsen
- [ ] Eenvoudige autonome missie testen

### Integratie, oplevering en mijlpalen

**Week 9 | Integratie en afwerking** (15 – 21 februari)
- [ ] Complete missie van begin tot eind testen
- [ ] Software en mechanica optimaliseren
- [ ] IBM-branding en verlichting afwerken
- [ ] Accuduur en betrouwbaarheid testen

**Week 10 | Finale oplevering** (22 – 28 februari)
- [ ] Laatste fouten oplossen
- [ ] Demonstratiescenario vastleggen
- [ ] Bouwinstructies documenteren
- [ ] Demonstratievideo opnemen
- [ ] IBM Partner Mission Rover V1 opleveren

### Mijlpaaloverzicht

| Deadline | Beoogd resultaat | Status |
|---|---|---|
| 27 december | Ontwerp en bestellijst gereed | Open |
| 17 januari | Fysieke robot gebouwd | Open |
| 31 januari | Robot rijdt en is bestuurbaar | Open |
| 7 februari | OpenShift en Storage gekoppeld | Open |
| 14 februari | AI en robotarm geïntegreerd | Open |
| 21 februari | Volledige missie uitgevoerd | Open |
| 28 februari | Demo-ready IBM Mission Rover V1 | Open |

Planning gaat uit van tijdige levering van onderdelen en toegang tot IBM-infrastructuur. Week 10 bevat ruimte voor herstel en afwerking.

---

## 05 / Ecosysteemroadmap

### Van reference robot naar partnerchallenge

| Periode | Vervolg |
|---|---|
| Februari 2027 | Reference Robot: oplevering en documentatie van het prototype. |
| Maart 2027 | Infrastructure Strategy Summit: live demonstratie en introductie bij businesspartners. |
| Q2 2027 | IBM Partner Robotics Challenge: beoogd tien bouwpakketten en zes weken bouwen, leren en innoveren. |
| Na de challenge | IBM Infrastructure Robot Day: wedstrijd, partnerdemo's en gezamenlijke marketing. |

---

# Technical documentation (English)

The sections below describe the **early prototype build** that is documented in this repository. It is based on a **Raspberry Pi 3B** that drives the motors and servos directly over GPIO and an I2C servo driver.

> **Note on hardware:** the V1 plan above specifies a Raspberry Pi 5 with an ESP32 for real-time control. The build guide and setup script in this repository target the Raspberry Pi 3B. Decide which one is the V1 design in week 1 ("Technische architectuur uitwerken"), then update the guide and script to match. The cloud side (OpenShift, watsonx.ai, IBM Cloud Object Storage) is the same either way.

## The IBM and Red Hat technology in this project

| Technology | Role in the project |
|---|---|
| **IBM watsonx.ai** | The "brain" for recognition. The rover sends a downscaled camera frame and a question to a vision-language model, and gets back a description or a yes/no answer. This keeps heavy AI off the small edge computer |
| **Red Hat OpenShift** | Runs the cloud side: the dashboard, the MQTT message broker, and the API gateway, behind a TLS route with OpenShift OAuth login and Secrets for credentials |
| **IBM Storage (IBM Cloud Object Storage)** | S3-compatible storage for pick-up snapshots, telemetry exports and log archives, with a lifecycle rule to cap cost |
| **IBM Bob** | The AI software engineer used to write, review and document all the code in this project. Project rules in `.bob/rules/` keep the code secure by default |

### Why this split works

A Raspberry Pi 3B has 1 GB of RAM, so it should not run large AI models. Instead:

- **On the rover:** fast, local work, such as driving, reading sensors, moving the arm and locating objects with OpenCV.
- **In the cloud:** the heavy work, such as understanding what is in the picture (watsonx.ai), the dashboard (OpenShift) and long-term storage (IBM Storage).

A vision-language model is good at saying *what* it sees, but not at giving exact pixel coordinates. So the project uses both: **watsonx.ai decides what the object is, and local OpenCV works out exactly where to grab it.**

## Prototype architecture

```mermaid
flowchart LR
    subgraph CAR["Rover prototype (Raspberry Pi 3B)"]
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
    COS["IBM Storage<br/>(Cloud Object Storage)<br/>snapshots and logs"]
    USER["You, in a browser"]

    CTRL <-- "outbound TLS" --> MQTT
    CTRL -- "camera frame + question" --> WX
    CTRL -- "snapshots, logs" --> COS
    USER <-- "HTTPS" --> DASH
```

The rover only makes **outbound** secure connections. No inbound ports are open on the Pi.

## How a pick-up works

```mermaid
sequenceDiagram
    participant You
    participant Dash as Dashboard (OpenShift)
    participant Car as Rover
    participant WX as watsonx.ai
    participant COS as IBM Storage

    You->>Dash: "Pick up the red cube"
    Dash->>Car: Command over MQTT
    Car->>WX: Camera frame: is this the target?
    WX-->>Car: Yes, a red cube
    Car->>Car: OpenCV finds exact position, drives close
    Car->>Car: Arm grips the object, places it in the Storage-box
    Car->>COS: Save snapshot of the event
    Car-->>Dash: Telemetry and status
    Dash-->>You: Live video and result
```

## What is in this repository

| File | What it is |
|---|---|
| [`robot-car-hardware-wiring-software.md`](robot-car-hardware-wiring-software.md) | The prototype build guide: bill of materials, power and signal wiring, GPIO pin map, safe bring-up order, software requirements for every component, and build phases |
| [`setup-rpi3b.sh`](setup-rpi3b.sh) | One script that installs and configures all software on a fresh Raspberry Pi OS install on the Pi 3B |
| [`setup-rpi3b.md`](setup-rpi3b.md) | A step-by-step explanation of what the setup script does |

## Getting started (prototype)

1. **Build the rover.** Follow the bill of materials, wiring and bring-up order in [`robot-car-hardware-wiring-software.md`](robot-car-hardware-wiring-software.md). Measure the voltages before you connect the Pi or the servos.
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

## Security by design

- The rover only makes outbound TLS 1.2+ connections, with certificate validation always on.
- Secrets live in environment files and OpenShift Secrets, never in code.
- The robot software runs as an unprivileged user, not root.
- Container images come from the Red Hat registry, run as non-root and are scanned before deployment.
- The dashboard sits behind OpenShift OAuth or OpenID Connect.
- Safety first: a physical e-stop button and a software watchdog that stops the motors if the command link drops for more than 1 to 2 seconds.

## Safety

This is a moving robot with strong motors and a heavy battery. Test with the wheels lifted off the table, keep the e-stop within reach, and drive the first time at low speed with the arm folded. Check wiring polarity with a multimeter before powering up.

## Learn more about the technology

- [IBM watsonx.ai](https://www.ibm.com/products/watsonx-ai)
- [Red Hat OpenShift](https://www.redhat.com/en/technologies/cloud-computing/openshift)
- [IBM Cloud Object Storage](https://www.ibm.com/products/cloud-object-storage)
- [IBM Bob](https://www.ibm.com/products/bob)

---

Werkdocument | Bas Schueler | December 2026 – februari 2027
