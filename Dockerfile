# --- Build stage: install dependencies into a clean layer ---
FROM python:3.12-slim AS builder

WORKDIR /install
COPY app/requirements.txt .
RUN pip install --no-cache-dir --prefix=/install/deps -r requirements.txt

# --- Runtime stage: minimal image, no build tools ---
FROM python:3.12-slim

# Run as a non-root user for security best practice
RUN addgroup --system app && adduser --system --ingroup app app

WORKDIR /app
COPY --from=builder /install/deps /usr/local
COPY app/ .

USER app
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/healthz')" || exit 1

CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "main:app"]
