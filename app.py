"""Pipeline Status Service: a small Flask app hosted behind Nginx."""

from flask import Flask, jsonify


app = Flask(__name__)


@app.get("/")
def home():
    return jsonify(
        service="pipeline-status",
        message="CI/CD pipeline deployed successfully",
        architecture="Nginx reverse proxy with a private Flask backend",
    )


@app.get("/health")
def health():
    return jsonify(status="healthy", service="pipeline-status")


@app.errorhandler(404)
def not_found(_error):
    return jsonify(error="Not found"), 404


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
