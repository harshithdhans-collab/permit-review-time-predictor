# Stage 1: build - install dependencies into a venv
FROM python:3.11-slim AS build

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        gcc \
        libffi-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build
COPY requirements.txt .
RUN python -m venv /opt/venv && /opt/venv/bin/pip install -r requirements.txt

# Stage 2: runtime - slim image, non-root user
FROM python:3.11-slim AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    PORT=8000 \
    ENABLE_LLM=false

WORKDIR /app

# Copy venv from build stage
COPY --from=build /opt/venv /opt/venv

# Copy only application code and model artifact (no data, reports, tests, secrets)
COPY src/ ./src/
COPY models/permit_review_model.joblib ./models/permit_review_model.joblib
COPY requirements.txt ./requirements.txt

# Create non-root user
RUN groupadd -r appuser && useradd -r -g appuser -u 10001 appuser && \
    chown -R appuser:appuser /app

USER appuser

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:${PORT}/health')" || exit 1

CMD python -m uvicorn src.api.app:app --host 0.0.0.0 --port "${PORT}"
