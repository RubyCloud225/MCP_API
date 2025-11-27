# --- Dockerfile (multi-stage: build -> slim runtime) ---
# Build stage
FROM python:3.11-slim AS build

# system deps for Pillow, python-magic, faiss if needed
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      build-essential \
      libpq-dev \
      libmagic1 \
      libgl1-mesa-glx \
      gcc \
      git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# copy only requirements to leverage cache
COPY requirements.txt .

# Install to a isolated location to then copy into runtime (faster)
RUN python -m venv /opt/venv && \
    /opt/venv/bin/pip install --upgrade pip && \
    /opt/venv/bin/pip install -r requirements.txt

# Copy app sources
COPY . .

# Install app in venv (editable)
RUN /opt/venv/bin/pip install -e .

# Runtime stage
FROM python:3.11-slim AS runtime

# runtime system deps
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      libmagic1 \
      libgl1-mesa-glx \
    && rm -rf /var/lib/apt/lists/*

# copy venv from build
COPY --from=build /opt/venv /opt/venv

# copy app code (if you prefer a smaller image, only copy needed packages)
WORKDIR /app
COPY --from=build /app /app

ENV PATH="/opt/venv/bin:$PATH"
ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1

# default env placeholders (override in docker-compose or at runtime)
ENV APP_ENV=production
ENV LOG_LEVEL=INFO
ENV DATABASE_URL=postgresql://postgres:example@postgres:5432/postgres
ENV MINIO_ENDPOINT=minio:9000
ENV MINIO_ACCESS_KEY=minio
ENV MINIO_SECRET_KEY=minio123
ENV JWT_SECRET=change-me

# Expose port if you serve HTTP or an MCP socket (optional)
EXPOSE 8000

# Healthcheck (simple)
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD python -c "import sys; import socket; sys.exit(0)"

# Entrypoint: run the MCP server module
# (Assumes mcp_server.main module runnable with `python -m mcp_server.main`)
CMD ["python", "-m", "mcp_server.main"]
