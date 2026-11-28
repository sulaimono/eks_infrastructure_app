FROM python:3.14-slim

# Apply Debian security fixes the base image doesn't include yet (e.g. libzstd1)
RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/*

COPY --from=ghcr.io/astral-sh/uv:0.8.0 /uv /bin/uv

WORKDIR /app
# UV_NO_CACHE keeps uv's download cache (/root/.cache/uv) out of the image
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy UV_NO_CACHE=1

# Install dependencies first so Docker can reuse this layer when only code changes
COPY pyproject.toml uv.lock ./
# The app runs from /app/.venv, so the base image's pip and setuptools are never
# used. Removing them drops the vulnerable copies Trivy flags (msgpack, urllib3, setuptools).
RUN uv sync --frozen --no-dev --no-install-project \
    && pip uninstall -y pip setuptools

COPY app ./app
COPY alembic ./alembic

ENV PATH="/app/.venv/bin:$PATH"
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
