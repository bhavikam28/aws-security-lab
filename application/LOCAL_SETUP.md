# Local Development Setup

Quick guide to run the todo application on your localhost.

## Step 1: Start MongoDB

### Option A: Using Docker (Easiest)

```bash
# Start MongoDB container
docker run -d -p 27017:27017 --name mongodb mongo:4.4

# Verify it's running
docker ps
```

### Option B: Install MongoDB Locally

Download and install MongoDB from: https://www.mongodb.com/try/download/community

Then start MongoDB service:
```bash
# Windows
net start MongoDB

# Or if installed as service, it should auto-start
```

## Step 2: Navigate to Application

```bash
cd application/src
```

## Step 3: Install Go Dependencies

```bash
go mod tidy
```

This will download all required packages.

## Step 4: Create .env File

Create a `.env` file in `application/src/` directory:

```bash
# Windows PowerShell
@"
MONGODB_URI=mongodb://localhost:27017/wizlab
SECRET_KEY=my-secret-key-for-jwt-123
"@ | Out-File -FilePath .env -Encoding utf8

# Or manually create .env file with:
# MONGODB_URI=mongodb://localhost:27017/wizlab
# SECRET_KEY=my-secret-key-for-jwt-123
```

## Step 5: Run the Application

```bash
go run main.go
```

You should see:
```
Connected to MONGO -> mongodb://localhost:27017/wizlab
```

## Step 6: Access in Browser

Open your browser and go to:
- **Login Page**: http://localhost:8080
- **Health Check**: http://localhost:8080/health
- **Verification**: http://localhost:8080/wizexercise

## Using the Application

1. **Sign Up**: Click "Sign up" on the login page
   - Enter username, email, and password
   - Click "Sign up" button

2. **Login**: After signup, you'll be redirected to the todo page
   - Or use the login form with your credentials

3. **Add Todos**: 
   - Type a task in the input field
   - Press Enter to add

4. **Manage Todos**:
   - Click checkbox to mark complete
   - Click three dots (⋯) to edit or delete
   - Use filters: All, Pending, Completed
   - Click "Clear All" to delete all todos

## Troubleshooting

### MongoDB Connection Error
```bash
# Check if MongoDB is running
docker ps | findstr mongodb

# Or check MongoDB service
# Windows: services.msc -> look for MongoDB
```

### Port Already in Use
```bash
# Find what's using port 8080
netstat -ano | findstr :8080

# Kill the process or change port in main.go
```

### Go Module Errors
```bash
# Clean and re-download
go clean -modcache
go mod tidy
```

### Assets Not Loading
Make sure you're running from `application/src/` directory where the `assets/` folder is located.

## Stop the Application

Press `Ctrl+C` in the terminal to stop the server.

## Stop MongoDB (if using Docker)

```bash
docker stop mongodb
docker rm mongodb
```

