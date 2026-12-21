FROM python:3.12-slim
RUN apt-get update -qq && apt-get install -y -qq ffmpeg espeak-ng >/dev/null && pip install -q --no-cache-dir kokoro-onnx soundfile scipy faster-whisper
