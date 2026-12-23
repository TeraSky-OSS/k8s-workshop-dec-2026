# metrics-app: a web page with log buttons, and every Prometheus metric type.
# Small Python image, one library, non-root user.
FROM python:3.13-slim

ENV PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt

COPY app.py .
USER 10001
EXPOSE 8080
CMD ["python", "app.py"]
