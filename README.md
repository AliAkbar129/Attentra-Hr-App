<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0f2027,50:203a43,100:2c5364&height=220&section=header&text=ATTENTRA&fontSize=70&fontColor=ffffff&animation=fadeIn&fontAlignY=38&desc=Enterprise%20Biometric%20Attendance%20%26%20Field%20Force%20Management&descAlignY=58&descSize=18" width="100%"/>

<br/>

<img src="https://readme-typing-svg.demolab.com/?lines=Offline-First+%E2%80%A2+Edge+AI+%E2%80%A2+512-D+ArcFace+Recognition;SCRFD+Face+Detection+%2B+Active+Liveness+Challenge-Response;Haversine+Geofencing+%2B+Real-Time+Manager+Radar;Built+with+Flutter+%E2%80%A2+Python+%E2%80%A2+PHP+%E2%80%A2+MySQL&font=Fira+Code&center=true&width=800&height=50&color=2c5364&vCenter=true&size=22&pause=1500"/>

<br/><br/>

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Python](https://img.shields.io/badge/python-3670A0?style=for-the-badge&logo=python&logoColor=ffdd54)
![PHP](https://img.shields.io/badge/PHP-777BB4?style=for-the-badge&logo=php&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-005C84?style=for-the-badge&logo=mysql&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)
![SQLite](https://img.shields.io/badge/SQLite-07405E?style=for-the-badge&logo=sqlite&logoColor=white)

![GitHub last commit](https://img.shields.io/github/last-commit/AliAkbar129/Attentra-Hr-App?style=flat-square&color=2c5364)
![GitHub repo size](https://img.shields.io/github/repo-size/AliAkbar129/Attentra-Hr-App?style=flat-square&color=203a43)
![License](https://img.shields.io/badge/license-Academic%20FYP-lightgrey?style=flat-square)
![Status](https://img.shields.io/badge/status-active-success?style=flat-square)

</div>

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

```mermaid
flowchart TD
    A[📱 Flutter Mobile App] -->|On-Device Liveness: ML Kit| B[📷 Camera Stream]
    A -->|Offline Queue: SQLite| C[🌐 Network Monitor]
    C -->|Reconnect: Background Sync| A
    A -->|HTTP / Multipart| D[🤖 Edge AI Server<br/>ArcFace + SCRFD]
    D --> E[⚙️ FQA + Adaptive Threshold<br/>+ Fusion Engine]
    A -->|REST API| F[🗄️ PHP Backend / MySQL]
    F --> G[📍 Manager Live Radar]

    style A fill:#2c5364,color:#fff
    style D fill:#203a43,color:#fff
    style F fill:#0f2027,color:#fff
```

<br/>

## 🚀 Getting Started

### Prerequisites
| Tool | Version |
|---|---|
| Flutter SDK | `>=3.5.3` |
| Python | `>=3.9` |
| Android Studio / Xcode | latest |

### 1️⃣ Clone the Repository
```bash
git clone https://github.com/AliAkbar129/Attentra-Hr-App.git
cd Attentra-Hr-App
```

### 2️⃣ Configure Environment Secrets
```bash
cp lib/config.example.dart lib/config.dart
```
```dart
class Config {
  static const String clientId = 'YOUR_GOOGLE_CLIENT_ID';
  static const String clientSecret = 'YOUR_CLIENT_SECRET';
  static const String refreshToken = 'YOUR_REFRESH_TOKEN';
  static const String aiServerBaseUrl = 'http://10.0.2.2:5000';
  ...
}
```

### 3️⃣ Firebase Setup
- Place `google-services.json` in `android/app/`
- Place `GoogleService-Info.plist` in `ios/Runner/`

### 4️⃣ Install & Run
```bash
flutter pub get
flutter run
```

### 5️⃣ Start the Edge AI Server
```bash
cd ai_server
pip install -r requirements.txt
python sota_edge_server.py
```
> Server boots on `http://0.0.0.0:5000` via multithreaded Waitress WSGI.

<br/>

## 🔒 Security & Privacy
- Biometric embedding caches (`*.pkl`), API keys, keystores & Firebase secrets are **excluded** via `.gitignore`
- Always generate your own `config.dart` and Firebase configuration before running

<br/>

## 📄 License
Developed as an academic **Final Year Project (FYP)**. All rights reserved.

<br/>

<div align="center">

### 💬 Connect

<img src="https://img.shields.io/badge/GitHub-AliAkbar129-181717?style=for-the-badge&logo=github"/>

<img src="https://capsule-render.vercel.app/api?type=waving&color=0:2c5364,50:203a43,100:0f2027&height=100&section=footer" width="100%"/>

</div>
