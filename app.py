from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/")
def catalogue():
    return """
    <h1>ShopEasy</h1>
    <ul>
        <li>Wireless Mouse — ₹799</li>
        <li>USB Keyboard — ₹1,199</li>
    </ul>
    """


@app.get("/health")
def health():
    return jsonify(status="ok")
