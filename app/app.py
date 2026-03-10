import logging
import json
import sys
import time
import random
import os
import datetime
from flask import Flask, jsonify, request, g

# ── Structured JSON Logger ──
class JSONFormatter(logging.Formatter):
    """Custom formatter that outputs logs as JSON."""
    def format(self, record):
        log_entry = {
            "timestamp": datetime.datetime.now(datetime.timezone.utc).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "module": record.module,
            "function": record.funcName,
            "line": record.lineno,
            "service": "flask-log-demo",
            "environment": os.getenv("APP_ENV", "development"),
            "version": os.getenv("APP_VERSION", "1.0.0"),
            "hostname": os.getenv("HOSTNAME", "unknown"),
        }
        if hasattr(record, "request_id"):
            log_entry["request_id"] = record.request_id
        if hasattr(record, "user_action"):
            log_entry["user_action"] = record.user_action
        if hasattr(record, "duration_ms"):
            log_entry["duration_ms"] = record.duration_ms
        if record.exc_info:
            log_entry["exception"] = self.formatException(record.exc_info)
        return json.dumps(log_entry)


def setup_logging():
    handler = logging.StreamHandler(sys.stdout)
    handler.setFormatter(JSONFormatter())
    root = logging.getLogger()
    root.setLevel(logging.INFO)
    root.addHandler(handler)
    # Suppress werkzeug default logs
    logging.getLogger("werkzeug").setLevel(logging.WARNING)


setup_logging()
logger = logging.getLogger("flask-app")

app = Flask(__name__)


@app.before_request
def before_request():
    g.start_time = time.time()
    g.request_id = request.headers.get("X-Request-ID", f"req-{random.randint(10000,99999)}")


@app.after_request
def after_request(response):
    duration_ms = round((time.time() - g.start_time) * 1000, 2)
    logger.info(
        f"{request.method} {request.path} → {response.status_code}",
        extra={
            "request_id": g.request_id,
            "duration_ms": duration_ms,
            "user_action": "http_request",
        }
    )
    return response


@app.route("/")
def home():
    logger.info("Home page accessed", extra={"request_id": g.request_id, "user_action": "page_view"})
    return jsonify({
        "message": "Geetha's ELK Logging Demo 📊",
        "status": "running",
        "version": os.getenv("APP_VERSION", "1.0.0"),
    })


@app.route("/health")
def health():
    return jsonify({"status": "healthy"})


@app.route("/api/order", methods=["POST"])
def create_order():
    """Simulates an order creation with structured logging."""
    order_id = f"ORD-{random.randint(10000, 99999)}"
    amount = round(random.uniform(10, 500), 2)
    logger.info(f"Order created: {order_id} amount=${amount}", extra={
        "request_id": g.request_id,
        "user_action": "order_created",
    })
    return jsonify({"order_id": order_id, "amount": amount, "status": "created"}), 201


@app.route("/api/payment", methods=["POST"])
def process_payment():
    """Simulates payment with random failures for error log generation."""
    payment_id = f"PAY-{random.randint(10000, 99999)}"
    if random.random() < 0.3:  # 30% failure rate
        logger.error(f"Payment failed: {payment_id}", extra={
            "request_id": g.request_id,
            "user_action": "payment_failed",
        })
        return jsonify({"payment_id": payment_id, "status": "failed", "error": "Insufficient funds"}), 400

    logger.info(f"Payment processed: {payment_id}", extra={
        "request_id": g.request_id,
        "user_action": "payment_success",
    })
    return jsonify({"payment_id": payment_id, "status": "success"}), 200


@app.route("/api/error")
def trigger_error():
    """Deliberately generates error logs."""
    logger.error("Deliberate error triggered for testing", extra={
        "request_id": g.request_id,
        "user_action": "test_error",
    })
    try:
        result = 1 / 0
    except ZeroDivisionError:
        logger.exception("Division by zero error caught", extra={
            "request_id": g.request_id,
            "user_action": "exception_caught",
        })
    return jsonify({"error": "Test error generated", "logged": True}), 500


@app.route("/api/slow")
def slow_endpoint():
    """Simulates slow response for latency log analysis."""
    delay = random.uniform(0.5, 3.0)
    logger.warning(f"Slow request started, expected delay: {delay:.1f}s", extra={
        "request_id": g.request_id,
        "user_action": "slow_request",
    })
    time.sleep(delay)
    return jsonify({"delay_seconds": round(delay, 2), "status": "completed"})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
