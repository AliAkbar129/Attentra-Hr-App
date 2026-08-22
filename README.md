<div align="center">
<!-- Animated Header -->
<img src="https://capsule-render.vercel.app/api?type=waving&color=0:0f2027,50:203a43,100:2c5364&height=250&section=header&text=ATTENTRA&fontSize=80&fontColor=ffffff&animation=fadeIn&fontAlignY=35&desc=Enterprise%20Biometric%20Attendance%20%26%20Field%20Force%20Management&descAlignY=60&descSize=20" width="100%"/>
<br/>
<!-- Typing Animation -->
<img src="https://readme-typing-svg.demolab.com/?lines=Offline-First+Architecture;Edge+AI+Face+Recognition;Active+Liveness+Detection;Real-Time+Manager+Radar;Built+with+Flutter+%E2%80%A2+Python+%E2%80%A2+PHP&font=Fira+Code&center=true&width=800&height=50&color=2c5364&vCenter=true&size=22&pause=1500"/>
<br/>
<!-- Floating Tech Stack Icons -->
<a href="https://skillicons.dev">
  <img src="https://skillicons.dev/icons?i=flutter,dart,python,php,mysql,firebase,sqlite,gcp&theme=light" />
</a>
<br/><br/>
<!-- Status Badges -->
![GitHub last commit](https://img.shields.io/github/last-commit/AliAkbar129/Attentra-Hr-App?style=for-the-badge&color=2c5364)
![GitHub repo size](https://img.shields.io/github/repo-size/AliAkbar129/Attentra-Hr-App?style=for-the-badge&color=203a43)
![License](https://img.shields.io/badge/license-Academic%20FYP-0f2027?style=for-the-badge)
![Status](https://img.shields.io/badge/status-active-success?style=for-the-badge)
</div>
---
## 🎬 Overview
**Attentra** is an offline-first, multi-modal biometric attendance and field-force management platform. It fuses **on-device liveness detection**, **edge AI face recognition (ArcFace + SCRFD)**, and **geo-spatial compliance** into a single enterprise-grade mobile experience—one that keeps working even when the network goes dark.
> *Built as a Final Year Project, engineered like a production-ready enterprise product.*
<br/>
<div align="center">
  
  <!-- Add a GIF of your app working here for maximum impact -->
  <img src="https://via.placeholder.com/800x400.png?text=Drop+an+Awesome+App+Demo+GIF+Here" alt="App Demo GIF" width="80%" style="border-radius: 15px; box-shadow: 0px 4px 15px rgba(0,0,0,0.2);"/>
</div>
<br/>
## ✨ Key Highlights
<table>
<tr>
<td width="50%" valign="top">
### 🧠 Multi-Modal Biometric Engine
- **Active Liveness Detection:** Google ML Kit challenge-response engine (randomized blink, yaw, pitch).
- **Edge AI Face Recognition:** 512-D ArcFace ResNet-50 + SCRFD detection.
- **Face Quality Assessment (FQA):** Adaptive dynamic thresholding for low light and poor angles.
- **Decision Fusion Engine:** Weighted probabilistic scoring across similarity, quality, and liveness.
</td>
<td width="50%" valign="top">
### 📡 Offline-First & Geo-Spatial
- **Encrypted Local Vault:** Tamper-proof SQLite cache for offline attendance logs.
- **Background Sync Daemon:** `SyncService` + `WorkManager` for auto-sync on network reconnect.
- **Haversine Geofencing:** Mathematical validation of presence inside defined office perimeters.
- **Live Map Radar:** Real-time team location tracking on Google Maps for managers.
</td>
</tr>
</table>
### 🏢 Enterprise Lifecycle Management

| Module | Capability |
| :--- | :--- |
| 👥 **Role-Based Access** | Distinct dashboards for Admin, Manager, and Employee views. |
| 🏖️ **Leave Management** | End-to-end request, approval workflows, and balance tracking. |
| 🔔 **Push Notifications** | Real-time announcements powered by Firebase Cloud Messaging. |
| 🔐 **Secure Access** | Email OTP password resets and secure credential handling. |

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
    style A fill:#2c5364,color:#fff,stroke:#fff,stroke-width:2px
    style D fill:#203a43,color:#fff,stroke:#fff,stroke-width:2px
    style F fill:#0f2027,color:#fff,stroke:#fff,stroke-width:2px