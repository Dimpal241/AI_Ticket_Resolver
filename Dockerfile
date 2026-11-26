# Dockerfile
# OpenEnv strictly recommends Python 3.10+
FROM python:3.11-slim

# Install git, curl, and any other system dependencies needed for pytest and uv
RUN apt-get update && apt-get install -y git curl && rm -rf /var/lib/apt/lists/*

# Install uv into /usr/local/bin so non-root users can execute it
RUN curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR="/usr/local/bin" sh

# Fix #15: Create a non-root user BEFORE installing packages so the package cache
# and any user-scoped files belong to appuser, consistent with least-privilege principle.
RUN useradd -m -u 1000 appuser

# Set working directory
WORKDIR /app

# Copy the modern dependency file
COPY pyproject.toml ./

# Change ownership so appuser can write during install
RUN chown -R appuser:appuser /app
USER appuser

# Install dependencies as the non-root user using uv into a dedicated venv
ENV PATH="/app/.venv/bin:${PATH}"
RUN uv venv /app/.venv && uv pip install --python /app/.venv/bin/python -r pyproject.toml

# Copy the rest of the application files (switch back to root for COPY, then re-drop)
USER root
COPY openenv.yaml README.md inference.py ./
COPY src/ ./src/
COPY server/ ./server/
RUN chown -R appuser:appuser /app
USER appuser

# Expose the standard Hugging Face port
EXPOSE 7860

# The standard entrypoint required by OpenEnv
CMD ["uvicorn", "server.app:app", "--host", "0.0.0.0", "--port", "7860"]