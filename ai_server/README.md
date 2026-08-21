# Biometric AI Edge Server

This directory contains the Python AI Edge Server for biometric face registration and verification.

## Features
- **SOTA ONNX Pipeline**: InsightFace (SCRFD detection + ArcFace ResNet-50 recognition).
- **Face Quality Assessment (FQA)**: Analyzes detection confidence and landmark spread.
- **Adaptive Thresholding**: Dynamically adjusts recognition threshold based on lighting and image quality.
- **Decision Fusion Engine**: Integrates cosine similarity, FQA, and liveness scores.
- **Production Server**: Multithreaded deployment using Waitress WSGI.

## Setup & Running

1. **Install dependencies**:
   `ash
   pip install -r requirements.txt
   `

2. **Run SOTA Edge Server**:
   `ash
   python sota_edge_server.py
   `

3. **Or Run FaceNet Legacy Server**:
   `ash
   python server.py
   `

The server listens on http://0.0.0.0:5000.
