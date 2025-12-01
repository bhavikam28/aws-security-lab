# Wiz Todo Application (Go)

A Go-based todo application with MongoDB integration, designed for the Wiz Security Lab.

## Quick Start

### Prerequisites
- Go 1.19 or later
- MongoDB instance (local or remote)
- Docker (optional, for containerized deployment)

### Running Locally with Go

```bash
# Navigate to application source
cd application/src

# Download dependencies
go mod tidy

# Create .env file
cat > .env << EOF
MONGODB_URI=mongodb://localhost:27017/wizlab
SECRET_KEY=your-secret-key-here
EOF

# Run the application
go run main.go
```

The application will be available at `http://localhost:8080`

### Running with Docker

```bash
# Build the image
cd application
docker build -t wiz-todo-app:latest .

# Run container
docker run -p 8080:8080 \
  -e MONGODB_URI="mongodb://host:27017/wizlab" \
  -e SECRET_KEY="your-secret-key" \
  wiz-todo-app:latest
```

## Features

- RESTful API for todo management
- User authentication with JWT
- MongoDB integration
- Health check endpoint
- wizexercise.txt file inclusion
- Web UI for todo management

## Intentional Security Issues

1. **Outdated Base Image**: golang:1.19, alpine:3.17.0 (outdated versions)
2. **Running as Root**: Container runs as root user
3. **No Healthcheck**: No container health monitoring
4. **Credentials in Environment Variables**: MongoDB credentials visible
5. **No TLS**: MongoDB connection without encryption

## Building the Image

```bash
cd application
docker build -t wiz-todo-app:latest .
```

## Running Locally

```bash
# Set MongoDB connection string
export MONGODB_URI="mongodb://user:pass@host:27017/wizlab"
export SECRET_KEY="your-secret-key"

# Run container
docker run -p 8080:8080 \
  -e MONGODB_URI="$MONGODB_URI" \
  -e SECRET_KEY="$SECRET_KEY" \
  wiz-todo-app:latest
```

## Verifying wizexercise.txt

```bash
# In running container
docker exec <container-id> cat /app/wizexercise.txt

# Via API
curl http://localhost:8080/wizexercise
```

## API Endpoints

- `GET /` - Login page
- `GET /health` - Health check
- `GET /wizexercise` - Read wizexercise.txt file
- `GET /todos/:userid` - Get all todos for user
- `POST /todo/:userid` - Create todo
- `PUT /todo` - Update todo
- `DELETE /todo/:userid/:id` - Delete todo
- `POST /signup` - User registration
- `POST /login` - User login

## Environment Variables

- `MONGODB_URI`: MongoDB connection string
- `SECRET_KEY`: JWT secret key
