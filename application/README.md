# Todo Application

A Go-based todo application with MongoDB integration, designed for the AWS Security Lab.

## Technology Stack

- **Backend**: Go 1.19 with Gin Framework
- **Database**: MongoDB
- **Authentication**: JWT
- **Container**: Docker with multi-stage build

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
MONGODB_URI=mongodb://localhost:27017/securitylab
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
docker build -t todo-app:latest .

# Run container
docker run -p 8080:8080 \
  -e MONGODB_URI="mongodb://host:27017/securitylab" \
  -e SECRET_KEY="your-secret-key" \
  todo-app:latest
```

## Features

- RESTful API for todo management
- User authentication with JWT
- MongoDB integration
- Health check endpoint
- Web UI for todo management
- Security dashboard

## API Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/` | GET | Login page |
| `/health` | GET | Health check |
| `/verify` | GET | Deployment verification |
| `/dashboard` | GET | Security dashboard |
| `/todos/:userid` | GET | Get all todos for user |
| `/todo/:userid` | POST | Create todo |
| `/todo` | PUT | Update todo |
| `/todo/:userid/:id` | DELETE | Delete todo |
| `/signup` | POST | User registration |
| `/login` | POST | User login |

## Environment Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `MONGODB_URI` | MongoDB connection string | `mongodb://localhost:27017/securitylab` |
| `SECRET_KEY` | JWT secret key | `your-secret-key` |

## Docker Build

```bash
# Build the image
cd application
docker build -t todo-app:latest .

# Verify the build
docker run --rm --entrypoint cat todo-app:latest /app/verification.txt
```

## Local Development with Docker MongoDB

```bash
# Start MongoDB container
docker run -d -p 27017:27017 --name mongodb mongo:4.4

# Run application
cd application/src
export MONGODB_URI="mongodb://localhost:27017/securitylab"
export SECRET_KEY="dev-secret-key"
go run main.go
```

## Project Structure

```
application/
├── src/
│   ├── main.go              # Application entry point
│   ├── controllers/         # API controllers
│   │   ├── todoController.go
│   │   └── userController.go
│   ├── database/
│   │   └── database.go      # MongoDB connection
│   ├── models/
│   │   └── models.go        # Data models
│   ├── auth/
│   │   └── auth.go          # JWT authentication
│   ├── assets/              # Frontend files
│   │   ├── login.html
│   │   ├── todo.html
│   │   ├── dashboard.html
│   │   ├── css/
│   │   └── js/
│   ├── go.mod
│   └── go.sum
├── Dockerfile               # Multi-stage Docker build
└── README.md
```

## Troubleshooting

### MongoDB Connection Error

```bash
# Check if MongoDB is running
docker ps | grep mongodb

# Verify connection string
mongo "mongodb://localhost:27017/securitylab" --eval "db.stats()"
```

### Port Already in Use

```bash
# Find process using port 8080
lsof -i :8080  # Linux/Mac
netstat -ano | findstr :8080  # Windows

# Change port in main.go if needed
```

### Go Module Errors

```bash
# Clean and re-download
go clean -modcache
go mod tidy
```
