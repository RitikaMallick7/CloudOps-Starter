import os
import time
import socket
from flask import Flask, jsonify

app = Flask(__name__)

START_TIME = time.time()
VERSION = os.environ.get("APP_VERSION", "1.0.0")


@app.route("/")
def index():
    return jsonify(
        service="cloudops-status-api",
        version=VERSION,
        message="Service is running",
    )


@app.route("/healthz")
def healthz():
    """Liveness probe target: process is up and can respond."""
    return jsonify(status="ok"), 200


@app.route("/readyz")
def readyz():
    """Readiness probe target: service is ready to receive traffic."""
    return jsonify(status="ready"), 200


@app.route("/info")
def info():
    """Basic runtime info — useful for confirming which pod served a request
    when checking that load balancing / rolling deploys are working."""
    return jsonify(
        hostname=socket.gethostname(),
        version=VERSION,
        uptime_seconds=round(time.time() - START_TIME, 2),
    )


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
