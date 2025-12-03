# Multi-stage Dockerfile for Wiz Todo Application (Go)
# INTENTIONAL: Uses outdated base image for demonstration
# DO NOT use in production
# Trigger: Restart workflow

# Stage 1: Build stage with Go compiler
FROM golang:1.19-alpine AS builder
# INTENTIONAL: golang:1.19 is outdated (should use 1.21+)
# This demonstrates intentional use of older versions

WORKDIR /build

# Copy go mod files first for better caching
COPY src/go.mod src/go.sum* ./
# Ensure go.sum is complete (regenerate if missing entries or out of sync)
RUN go mod tidy
RUN go mod download

# Copy source code
COPY src/ ./

# Build the application binary
# INTENTIONAL: CGO disabled, static binary for smaller image
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -a -installsuffix cgo -o todo-app main.go

# Stage 2: Runtime stage with minimal Alpine image
FROM alpine:3.17.0
# INTENTIONAL: Alpine 3.17.0 is outdated (should use 3.19+)
# No security updates applied

WORKDIR /app

# Install CA certificates for HTTPS connections
RUN apk --no-cache add ca-certificates tzdata

# Create non-root user (but we'll run as root for demonstration)
# INTENTIONAL: Running as root (should use non-root user)
# RUN addgroup -g 1000 appuser && adduser -D -u 1000 -G appuser appuser
# USER appuser

# Copy binary from builder
COPY --from=builder /build/todo-app .

# Copy assets directory
COPY --from=builder /build/assets ./assets

# INTENTIONAL: Copy wizexercise.txt file
# This file contains the name and demonstrates custom file inclusion
# Updated: Trigger new workflow run with latest code
COPY src/wizexercise.txt ./wizexercise.txt

# Verify wizexercise.txt exists
RUN cat wizexercise.txt && \
    echo "wizexercise.txt verified in container image"

# Expose port
EXPOSE 8080

# INTENTIONAL: No healthcheck defined
# Should add: HEALTHCHECK --interval=30s --timeout=3s CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

# Start application
ENTRYPOINT ["/app/todo-app"]
