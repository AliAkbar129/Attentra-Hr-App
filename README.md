<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0f2027,50:203a43,100:2c5364&height=220&section=header&text=ATTENTRA&fontSize=70&fontColor=ffffff&animation=fadeIn&fontAlignY=38&desc=Enterprise%20Biometric%20Attendance%20%26%20Field%20Force%20Management&descAlignY=58&descSize=18" width="100%"/>

<img src="https://readme-typing-svg.demolab.com/?lines=Offline-First+%E2%80%A2+Edge+AI+%E2%80%A2+512-D+ArcFace;SCRFD+Detection+%2B+Active+Liveness;Haversine+Geofencing+%2B+Manager+Radar;Built+with+Flutter+%E2%80%A2+Python+%E2%80%A2+PHP&font=Fira+Code&center=true&width=800&height=50&color=2c5364&vCenter=true&size=20&pause=1500"/>

<br/>

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Python](https://img.shields.io/badge/python-3670A0?style=for-the-badge&logo=python&logoColor=ffdd54)
![PHP](https://img.shields.io/badge/PHP-777BB4?style=for-the-badge&logo=php&logoColor=white)
![MySQL](https://img.shields.io/badge/mysql-4479A1.svg?style=for-the-badge&logo=mysql&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-039BE5?style=for-the-badge&logo=Firebase&logoColor=white)
![SQLite](https://img.shields.io/badge/sqlite-%2307405e.svg?style=for-the-badge&logo=sqlite&logoColor=white)

**An advanced, offline-first multi-modal biometric attendance and field force management system.** <br>
*Developed as a Final Year Project (FYP)*

</div>

<br/>

## 🌟 Key Features

<table>
  <tr>
    <td width="50%">
      <h3>🔐 Multi-Modal Biometric Verification</h3>
      <ul>
        <li><b>On-Device Liveness Detection:</b> Real-time Google ML Kit challenge-response (Blink, Yaw, Pitch) to prevent 2D spoofing.</li>
        <li><b>Edge AI Recognition:</b> 512-D ArcFace ResNet-50 recognition with SCRFD detection.</li>
        <li><b>Decision Fusion Engine:</b> Weighted scoring combining facial similarity, quality, and liveness.</li>
      </ul>
    </td>
    <td width="50%">
      <h3>📡 Offline-First Resilience</h3>
      <ul>
        <li><b>Encrypted Local Vault:</b> SQLite caches attendance records securely.</li>
        <li><b>Tamper-Proofing:</b> Network-independent timestamp validations.</li>
        <li><b>Background Sync:</b> Automated sync via <code>WorkManager</code> when connectivity returns.</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <h3>📍 Geo-Spatial Compliance</h3>
      <ul>
        <li><b>Haversine Geofencing:</b> Validates physical presence within designated office perimeters.</li>
        <li><b>Manager Radar:</b> Real-time location tracking and visualization on Google Maps.</li>
      </ul>
    </td>
    <td width="50%">
      <h3>🏢 Enterprise Lifecycle Management</h3>
      <ul>
        <li><b>Role-Based Access:</b> Dashboards for Admin, Manager, and Employee.</li>
        <li><b>Leave & Notifications:</b> Approvals, balances, and real-time FCM notifications.</li>
      </ul>
    </td>
  </tr>
</table>

<br/>

## 🎬 Overview

**Attentra** is an offline-first, multi-modal biometric attendance and field-force management platform. It fuses **on-device liveness detection**, **edge AI face recognition (ArcFace + SCRFD)**, and **geo-spatial compliance** into a single enterprise-grade mobile experience — one that keeps working even when the network doesn't.

> Built as a Final Year Project, engineered like a product.

<br/>

## ✨ Key Highlights

<table>
<tr>
<td width="50%" valign="top">

### 🧠 Multi-Modal Biometric Verification
- **Active Liveness Detection** — Google ML Kit challenge-response engine (randomized blink, yaw, pitch)
- **Edge AI Face Recognition** — 512-D ArcFace ResNet-50 + SCRFD detection
- **Face Quality Assessment (FQA)** — adaptive dynamic thresholding in low light / poor angles
- **Decision Fusion Engine** — weighted probabilistic scoring across similarity, quality & liveness

</td>
<td width="50%" valign="top">

### 📡 Offline-First Resilience
- **Encrypted Local Vault** — tamper-proof SQLite cache for offline attendance
- **Background Sync Daemon** — `SyncService` + `WorkManager` auto-sync on reconnect

### 🗺️ Geo-Spatial Compliance
- **Haversine Geofencing** — validates presence inside office perimeters
- **Manager Live Map Radar** — real-time team location on Google Maps

</td>
</tr>
</table>

### 🏢 Enterprise Lifecycle Management
| Module | Capability |
|---|---|
| 👥 Role-Based Dashboards | Admin • Manager • Employee views |
| 🏖️ Leave Management | Requests, approvals, balance tracking |
| 🔔 Notifications | Real-time announcements via Firebase Cloud Messaging |
| 🔐 Secure Access | Email OTP password reset |

<br/>

## 🏛️ System Architecture

The architecture relies on a highly responsive Flutter frontend communicating securely with a robust Edge AI server and a scalable PHP backend.

```mermaid
graph TD
    %% Styling
    classDef frontend fill:#02569B,stroke:#fff,stroke-width:2px,color:#fff,rx:5px,ry:5px;
    classDef edgeAI fill:#3670A0,stroke:#fff,stroke-width:2px,color:#fff,rx:5px,ry:5px;
    classDef backend fill:#777BB4,stroke:#fff,stroke-width:2px,color:#fff,rx:5px,ry:5px;
    classDef database fill:#4479A1,stroke:#fff,stroke-width:2px,color:#fff,rx:5px,ry:5px;
    
    subgraph Mobile Client [Flutter App]
        UI[UI / Dashboard]:::frontend
        ML[Google ML Kit Liveness]:::frontend
        SQ[(SQLite Offline Queue)]:::database
        Net[Network Monitor]:::frontend
    end
    
    subgraph Edge AI Server [Python / Flask]
        SCRFD[SCRFD Face Detection]:::edgeAI
        ArcFace[ArcFace 512-D Embedding]:::edgeAI
        FQA[Face Quality Assessment & Fusion]:::edgeAI
    end
    
    subgraph Cloud Infrastructure
        PHP[PHP Enterprise Backend]:::backend
        DB[(MySQL Database)]:::database
        FCM[Firebase Cloud Messaging]:::backend
    end

    UI -->|1. Camera Stream| ML
    ML -->|2. Challenge Passed| Net
    Net -- Offline --> SQ
    Net -- Online --> SCRFD
    SQ -- Sync Worker --> SCRFD
    
    SCRFD -->|Cropped Face| ArcFace
    ArcFace -->|Embedding| FQA
    FQA -->|Matched & Verified| PHP
    
    PHP -->|Data Persistence| DB
    PHP -. Notifications .-> FCM
    FCM -.-> UI
```

<br/>

## 🚀 Getting Started

### 1. Prerequisites
- **Flutter SDK**: `>=3.5.3`
- **Python**: `>=3.9` with `pip`
- **Android Studio / Xcode** for mobile builds
- **PHP/MySQL Server** (XAMPP/WAMP or Cloud Hosting)

<details>
<summary><b>📦 2. Mobile App Setup (Flutter)</b></summary>
<br>

### 3️⃣ Firebase Setup
- Place `google-services.json` in `android/app/`
- Place `GoogleService-Info.plist` in `ios/Runner/`

2. **Configure Environment Secrets**:
   Copy the example config and add your API keys.
   ```bash
   cp lib/config.example.dart lib/config.dart
   ```
   ```dart
   // lib/config.dart
   class Config {
     static const String clientId = 'YOUR_GOOGLE_CLIENT_ID';
     static const String aiServerBaseUrl = 'http://10.0.2.2:5000';
     // ...
   }
   ```

3. **Firebase Integration**:
   - Download `google-services.json` from Firebase and place inside `android/app/`.
   - Place `GoogleService-Info.plist` inside `ios/Runner/`.

4. **Run Application**:
   ```bash
   flutter pub get
   flutter run
   ```
</details>

<details>
<summary><b>🧠 3. Edge AI Server Setup (Python)</b></summary>
<br>

1. **Navigate to the server directory**:
   ```bash
   cd ai_server
   ```

2. **Install Dependencies**:
   It is highly recommended to use a virtual environment (`venv`).
   ```bash
   pip install -r requirements.txt
   ```

3. **Start the Engine**:
   ```bash
   python sota_edge_server.py
   ```
   *The server spins up with a multithreaded Waitress WSGI on `http://0.0.0.0:5000`.*
</details>

---

## 🔒 Security & Privacy Notice

> [!WARNING]  
> **Data Protection**  
> Real biometric face embedding databases (`*.pkl`), sensitive API keys, keystores, and Firebase configuration files are explicitly excluded from version control via `.gitignore`. 
> 
> *Ensure you generate and manage your own `config.dart` and Firebase setups.*

---

<div align="center">
  <b>Developed for Final Year Project (FYP)</b><br>
  <i>All rights reserved © 2024</i>
</div>