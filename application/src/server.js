// Wiz Todo Application
// Simple Node.js application with MongoDB integration
// INTENTIONAL: Contains security vulnerabilities for demonstration

const express = require('express');
const { MongoClient } = require('mongodb');
const bodyParser = require('body-parser');
const cors = require('cors');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;

// INTENTIONAL: MongoDB credentials in environment variables
// Should use Kubernetes secrets
const MONGODB_URI = process.env.MONGODB_URI || 'mongodb://appuser:AppPassword123!@mongodb:27017/wizlab?authSource=wizlab';
const MONGODB_DB = process.env.MONGODB_DB || 'wizlab';
const MONGODB_COLLECTION = process.env.MONGODB_COLLECTION || 'todos';

let db;
let collection;

// Middleware
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    mongodb: db ? 'connected' : 'disconnected'
  });
});

// Read wizexercise.txt file
app.get('/wizexercise', (req, res) => {
  try {
    const filePath = path.join(__dirname, 'wizexercise.txt');
    const content = fs.readFileSync(filePath, 'utf8');
    res.status(200).json({
      file: 'wizexercise.txt',
      content: content,
      path: filePath,
      exists: true
    });
  } catch (error) {
    res.status(404).json({
      error: 'wizexercise.txt not found',
      message: error.message
    });
  }
});

// Get all todos
app.get('/api/todos', async (req, res) => {
  try {
    const todos = await collection.find({}).toArray();
    res.json(todos);
  } catch (error) {
    console.error('Error fetching todos:', error);
    res.status(500).json({ error: 'Failed to fetch todos' });
  }
});

// Create a new todo
app.post('/api/todos', async (req, res) => {
  try {
    const todo = {
      title: req.body.title,
      completed: req.body.completed || false,
      createdAt: new Date(),
      updatedAt: new Date()
    };
    
    const result = await collection.insertOne(todo);
    res.status(201).json({ ...todo, _id: result.insertedId });
  } catch (error) {
    console.error('Error creating todo:', error);
    res.status(500).json({ error: 'Failed to create todo' });
  }
});

// Update a todo
app.put('/api/todos/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const update = {
      $set: {
        title: req.body.title,
        completed: req.body.completed,
        updatedAt: new Date()
      }
    };
    
    const result = await collection.updateOne(
      { _id: require('mongodb').ObjectId(id) },
      update
    );
    
    if (result.matchedCount === 0) {
      return res.status(404).json({ error: 'Todo not found' });
    }
    
    res.json({ message: 'Todo updated successfully' });
  } catch (error) {
    console.error('Error updating todo:', error);
    res.status(500).json({ error: 'Failed to update todo' });
  }
});

// Delete a todo
app.delete('/api/todos/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await collection.deleteOne({
      _id: require('mongodb').ObjectId(id)
    });
    
    if (result.deletedCount === 0) {
      return res.status(404).json({ error: 'Todo not found' });
    }
    
    res.json({ message: 'Todo deleted successfully' });
  } catch (error) {
    console.error('Error deleting todo:', error);
    res.status(500).json({ error: 'Failed to delete todo' });
  }
});

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'Wiz Todo Application',
    version: '1.0.0',
    endpoints: {
      health: '/health',
      wizexercise: '/wizexercise',
      todos: '/api/todos',
      createTodo: 'POST /api/todos',
      updateTodo: 'PUT /api/todos/:id',
      deleteTodo: 'DELETE /api/todos/:id'
    },
    mongodb: {
      connected: db ? true : false,
      database: MONGODB_DB,
      collection: MONGODB_COLLECTION
    }
  });
});

// Connect to MongoDB
async function connectToMongoDB() {
  try {
    console.log('Connecting to MongoDB...');
    console.log('MongoDB URI:', MONGODB_URI.replace(/:[^:@]+@/, ':****@')); // Hide password in logs
    
    const client = new MongoClient(MONGODB_URI, {
      // INTENTIONAL: No SSL/TLS configuration
      // Should use TLS for production
    });
    
    await client.connect();
    db = client.db(MONGODB_DB);
    collection = db.collection(MONGODB_COLLECTION);
    
    console.log('Connected to MongoDB successfully');
    
    // Create index on createdAt for better query performance
    await collection.createIndex({ createdAt: -1 });
    
  } catch (error) {
    console.error('Failed to connect to MongoDB:', error);
    // INTENTIONAL: Application continues even if MongoDB is unavailable
    // Should implement retry logic or graceful shutdown
  }
}

// Start server
async function startServer() {
  await connectToMongoDB();
  
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`Wiz Todo Application listening on port ${PORT}`);
    console.log(`Health check: http://localhost:${PORT}/health`);
    console.log(`Wiz exercise file: http://localhost:${PORT}/wizexercise`);
  });
}

// Handle graceful shutdown
process.on('SIGTERM', async () => {
  console.log('SIGTERM received, shutting down gracefully...');
  process.exit(0);
});

process.on('SIGINT', async () => {
  console.log('SIGINT received, shutting down gracefully...');
  process.exit(0);
});

startServer().catch(console.error);

