# Build with the project's Python version:
#   docker build --build-arg PYTHON_VERSION="$(cat .python-version)" -t my-project .
ARG PYTHON_VERSION

FROM python:${PYTHON_VERSION}-slim AS builder
COPY --from=ghcr.io/astral-sh/uv:latest /uv /bin/
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /app
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-dev --no-install-project
COPY . .
RUN uv sync --locked --no-dev

FROM python:${PYTHON_VERSION}-slim
RUN useradd --create-home app
COPY --from=builder /app /app
WORKDIR /app
ENV PATH="/app/.venv/bin:$PATH"
USER app
CMD ["python", "main.py"]
