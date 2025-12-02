// MongoDB Database Initialization Script
// This script runs automatically when the MongoDB container is first created

// Switch to the application database
db = db.getSiblingDB('myapp_db');

// Create a user for the application
db.createUser({
  user: 'appuser',
  pwd: 'changeme',
  roles: [
    {
      role: 'readWrite',
      db: 'myapp_db'
    }
  ]
});

// Create collections with validation
db.createCollection('users', {
  validator: {
    $jsonSchema: {
      bsonType: 'object',
      required: ['username', 'email'],
      properties: {
        username: {
          bsonType: 'string',
          description: 'must be a string and is required'
        },
        email: {
          bsonType: 'string',
          pattern: '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$',
          description: 'must be a valid email address and is required'
        },
        createdAt: {
          bsonType: 'date',
          description: 'must be a date'
        },
        updatedAt: {
          bsonType: 'date',
          description: 'must be a date'
        }
      }
    }
  }
});

// Create indexes
db.users.createIndex({ username: 1 }, { unique: true });
db.users.createIndex({ email: 1 }, { unique: true });

// Create sessions collection
db.createCollection('sessions');
db.sessions.createIndex({ token: 1 }, { unique: true });
db.sessions.createIndex({ userId: 1 });
db.sessions.createIndex({ expiresAt: 1 }, { expireAfterSeconds: 0 });

// Insert seed data
db.users.insertMany([
  {
    username: 'admin',
    email: 'admin@localhost.com',
    createdAt: new Date(),
    updatedAt: new Date()
  },
  {
    username: 'testuser',
    email: 'test@localhost.com',
    createdAt: new Date(),
    updatedAt: new Date()
  },
  {
    username: 'developer',
    email: 'dev@localhost.com',
    createdAt: new Date(),
    updatedAt: new Date()
  }
], { ordered: false });

print('MongoDB initialization completed successfully');
