from flask import Flask, request, jsonify
import numpy as np
import cv2
import pickle
import os
from keras_facenet import FaceNet
from mtcnn import MTCNN
from sklearn.metrics.pairwise import cosine_similarity
from numpy.linalg import norm
from threading import Lock
from waitress import serve

app = Flask(__name__)

# -------------------------
# THREAD LOCK FOR DATABASE
# -------------------------
db_lock = Lock()

# -------------------------
# LOAD FACENET
# -------------------------
embedder = FaceNet()

# -------------------------
# LOAD FACE DETECTOR
# -------------------------
detector = MTCNN()

# -------------------------
# LOAD CONFIG
# -------------------------
if os.path.exists("config.pkl"):
    with open("config.pkl", "rb") as f:
        config = pickle.load(f)
else:
    config = {"threshold": 0.6}

threshold = config["threshold"]

# -------------------------
# LOAD DATABASE
# -------------------------
if os.path.exists("database.pkl"):
    with open("database.pkl", "rb") as f:
        database = pickle.load(f)
else:
    database = {}

# -------------------------
# EXTRACT FACE
# -------------------------
def extract_face(img):

    img = cv2.resize(img, (320, 240))

    rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    faces = detector.detect_faces(rgb)

    if len(faces) == 0:
        return None

    x, y, w, h = faces[0]['box']
    x, y = abs(x), abs(y)

    face = rgb[y:y+h, x:x+w]
    face = cv2.resize(face, (160,160))
    face = face.astype("uint8")

    return face


# -------------------------
# REGISTER EMPLOYEE
# -------------------------
@app.route("/register_face", methods=["POST"])
def register_face():

    print("\nREGISTER FACE REQUEST")

    employee_code = request.form.get("employee_code")
    files = request.files.getlist("images")

    if employee_code is None or len(files) == 0:
        return jsonify({"error": "missing data"}), 400

    if employee_code in database:
        return jsonify({"error": "Employee already registered"}), 400

    embeddings = []

    for file in files:

        file_bytes = np.frombuffer(file.read(), np.uint8)
        img = cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)

        face = extract_face(img)

        if face is None:
            continue

        face = np.expand_dims(face, axis=0)

        embedding = embedder.embeddings(face)[0]
        embedding = embedding / norm(embedding)

        embeddings.append(embedding)

    if len(embeddings) < 3:
        return jsonify({"error": "Not enough valid faces detected"}), 400

    avg_embedding = np.mean(embeddings, axis=0)
    avg_embedding = avg_embedding / norm(avg_embedding)

    with db_lock:
        database[employee_code] = avg_embedding

        with open("database.pkl", "wb") as f:
            pickle.dump(database, f)

    print("Employee registered:", employee_code)

    return jsonify({
        "message": "Employee registered successfully",
        "employee_id": employee_code
    })


# -------------------------
# VERIFY FACE
# -------------------------
@app.route("/verify_face", methods=["POST"])
def verify_face():

    print("\nVERIFY FACE REQUEST")

    employee_code = request.form.get("employee_code")
    file = request.files.get("image")

    if file is None or employee_code is None:
        return jsonify({"error": "missing data"}), 400

    if employee_code not in database:
        return jsonify({"error": "Employee not registered"}), 404

    file_bytes = np.frombuffer(file.read(), np.uint8)
    img = cv2.imdecode(file_bytes, cv2.IMREAD_COLOR)

    face = extract_face(img)

    if face is None:
        return jsonify({"error": "No face detected"}), 400

    face = np.expand_dims(face, axis=0)

    embedding = embedder.embeddings(face)[0]
    embedding = embedding / norm(embedding)

    stored_embedding = database[employee_code]

    similarity = cosine_similarity(
        embedding.reshape(1,-1),
        stored_embedding.reshape(1,-1)
    )[0][0]

    if similarity >= threshold:

        print("VERIFIED:", employee_code)

        return jsonify({
            "verified": True,
            "employee_id": employee_code,
            "similarity": float(similarity)
        })

    else:

        print("NOT VERIFIED:", employee_code)

        return jsonify({
            "verified": False,
            "similarity": float(similarity)
        })


# -------------------------
# START SERVER
# -------------------------
if __name__ == "__main__":

    print("\nFace Recognition Server Started\n")

    serve(app, host="0.0.0.0", port=5000, threads=4)