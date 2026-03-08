# Docker Best Practices & Snippets

Secure, efficient Dockerfiles and compose configurations.

## Principles

1. **Minimal base images** — Use `slim`, `alpine`, or `distroless` variants
2. **Multi-stage builds** — Separate build dependencies from runtime
3. **Non-root user** — Never run as root in production
4. **Layer caching** — Order instructions from least to most frequently changing
5. **No secrets in images** — Use build secrets or runtime environment variables

## Python

```dockerfile
# Build stage
FROM python:3.12-slim AS builder

WORKDIR /app

# Install uv for fast dependency resolution
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

# Install dependencies first (cache layer)
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev --no-editable

# Copy application code
COPY src/ src/

# Runtime stage
FROM python:3.12-slim AS runtime

WORKDIR /app

# Create non-root user
RUN groupadd --gid 1000 app && \
    useradd --uid 1000 --gid app --shell /bin/sh app

# Copy installed packages and app from builder
COPY --from=builder /app/.venv /app/.venv
COPY --from=builder /app/src /app/src

# Set environment
ENV PATH="/app/.venv/bin:$PATH"
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

USER app

EXPOSE 8000

CMD ["python", "-m", "uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

## Node.js / TypeScript

```dockerfile
# Build stage
FROM node:22-slim AS builder

WORKDIR /app

# Enable corepack for pnpm
RUN corepack enable

# Install dependencies first (cache layer)
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile

# Copy source and build
COPY tsconfig.json ./
COPY src/ src/
RUN pnpm build

# Prune dev dependencies
RUN pnpm prune --prod

# Runtime stage
FROM node:22-slim AS runtime

WORKDIR /app

# Create non-root user
RUN groupadd --gid 1000 app && \
    useradd --uid 1000 --gid app --shell /bin/sh app

# Copy only production artifacts
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/package.json ./

ENV NODE_ENV=production

USER app

EXPOSE 3000

CMD ["node", "dist/index.js"]
```

## Go

```dockerfile
# Build stage
FROM golang:1.23-alpine AS builder

WORKDIR /app

# Install CA certificates for HTTPS
RUN apk add --no-cache ca-certificates

# Download dependencies first (cache layer)
COPY go.mod go.sum ./
RUN go mod download

# Copy source and build
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o /app/server ./cmd/server

# Runtime stage — distroless for minimal attack surface
FROM gcr.io/distroless/static-debian12 AS runtime

COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /app/server /server

# Distroless runs as nonroot (UID 65534) by default
USER nonroot:nonroot

EXPOSE 8080

ENTRYPOINT ["/server"]
```

## Rust

```dockerfile
# Build stage
FROM rust:1.83-slim AS builder

WORKDIR /app

# Create a dummy project to cache dependencies
RUN cargo init --name app
COPY Cargo.toml Cargo.lock ./
RUN cargo build --release && rm -rf src target/release/deps/app*

# Copy real source and build
COPY src/ src/
RUN cargo build --release

# Runtime stage
FROM debian:bookworm-slim AS runtime

# Install runtime dependencies only
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN groupadd --gid 1000 app && \
    useradd --uid 1000 --gid app --shell /bin/sh app

COPY --from=builder /app/target/release/app /usr/local/bin/app

USER app

EXPOSE 8080

CMD ["app"]
```

## Security Hardening

### Scan images for vulnerabilities

```bash
# Trivy
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock \
  aquasec/trivy image myapp:latest

# Docker Scout (built into Docker Desktop)
docker scout cves myapp:latest
```

### Best practices checklist

- [ ] Use specific base image tags (not `latest`)
- [ ] Run as non-root user
- [ ] No secrets in build args or environment (use `--mount=type=secret`)
- [ ] Minimal packages installed
- [ ] `.dockerignore` configured (exclude `.git`, `node_modules`, `.env`, etc.)
- [ ] Health check defined
- [ ] Read-only filesystem where possible

### Using build secrets

```dockerfile
# Don't do this — secret in layer history
RUN pip install --extra-index-url https://${TOKEN}@pypi.example.com/simple/ private-pkg

# Do this — secret not stored in image
RUN --mount=type=secret,id=pip_token \
    pip install --extra-index-url https://$(cat /run/secrets/pip_token)@pypi.example.com/simple/ private-pkg
```

Build with: `docker build --secret id=pip_token,src=./token.txt .`

## Docker Compose for Development

```yaml
# compose.yaml
services:
  app:
    build:
      context: .
      target: builder  # Use build stage for dev (includes dev deps)
    ports:
      - "8000:8000"
    volumes:
      - ./src:/app/src  # Hot reload
    environment:
      - DATABASE_URL=postgresql://postgres:postgres@db:5432/app
      - REDIS_URL=redis://redis:6379
      - LOG_LEVEL=debug
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started

  db:
    image: postgres:17-alpine
    ports:
      - "5432:5432"
    environment:
      POSTGRES_DB: app
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"

volumes:
  pgdata:
```

## `.dockerignore`

```
.git
.github
.vscode
.idea
*.md
!README.md
.env*
.dockerignore
Dockerfile*
compose*.yaml
node_modules
__pycache__
*.pyc
.pytest_cache
.mypy_cache
.ruff_cache
target/
dist/
build/
coverage/
*.log
```
