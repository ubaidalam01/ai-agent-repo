"""Flask server: serves the Flutter web build and proxies chat to OpenAI.

Uses Replit AI Integrations (no API key required; charges billed to credits).
"""
import os
import sys
from pathlib import Path

from flask import Flask, Response, jsonify, request, send_from_directory, stream_with_context
from openai import OpenAI

ROOT = Path(__file__).resolve().parent.parent
WEB_DIR = ROOT / "build" / "web"

# the newest OpenAI model is "gpt-5" which was released August 7, 2025.
# do not change this unless explicitly requested by the user
MODEL = "gpt-5"

client = OpenAI(
    api_key=os.environ.get("AI_INTEGRATIONS_OPENAI_API_KEY"),
    base_url=os.environ.get("AI_INTEGRATIONS_OPENAI_BASE_URL"),
)

app = Flask(__name__, static_folder=None)


@app.route("/api/chat", methods=["POST"])
def chat():
    data = request.get_json(silent=True) or {}
    messages = data.get("messages")
    if not isinstance(messages, list) or not messages:
        return jsonify({"error": "messages must be a non-empty list"}), 400

    system_prompt = {
        "role": "system",
        "content": "You are a friendly, concise AI assistant inside a Flutter mobile app.",
    }

    try:
        response = client.chat.completions.create(
            model=MODEL,
            messages=[system_prompt] + messages,
            max_completion_tokens=8192,
        )
        reply = response.choices[0].message.content or ""
        return jsonify({"reply": reply})
    except Exception as e:  # noqa: BLE001
        print(f"OpenAI error: {e}", file=sys.stderr)
        return jsonify({"error": str(e)}), 500


@app.route("/api/chat/stream", methods=["POST"])
def chat_stream():
    data = request.get_json(silent=True) or {}
    messages = data.get("messages")
    if not isinstance(messages, list) or not messages:
        return jsonify({"error": "messages must be a non-empty list"}), 400

    system_prompt = {
        "role": "system",
        "content": "You are a friendly, concise AI assistant inside a Flutter mobile app.",
    }

    def generate():
        try:
            stream = client.chat.completions.create(
                model=MODEL,
                messages=[system_prompt] + messages,
                max_completion_tokens=8192,
                stream=True,
            )
            for chunk in stream:
                if not chunk.choices:
                    continue
                delta = chunk.choices[0].delta
                token = getattr(delta, "content", None)
                if token:
                    yield token
        except Exception as e:  # noqa: BLE001
            print(f"OpenAI stream error: {e}", file=sys.stderr)
            yield f"\n[error: {e}]"

    return Response(
        stream_with_context(generate()),
        mimetype="text/plain; charset=utf-8",
        headers={"X-Accel-Buffering": "no", "Cache-Control": "no-cache"},
    )


@app.route("/", defaults={"path": ""})
@app.route("/<path:path>")
def serve_web(path: str):
    if not WEB_DIR.exists():
        return "Flutter web build missing. Run `flutter build web --release` first.", 500
    full = WEB_DIR / path
    if path and full.exists() and full.is_file():
        return send_from_directory(WEB_DIR, path)
    return send_from_directory(WEB_DIR, "index.html")


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "5000"))
    app.run(host="0.0.0.0", port=port, debug=False)
