# Database Initialization Scripts

This directory contains initialization scripts that run automatically when database containers are first created.

## Script Execution Order

Scripts are executed in alphabetical order:
1. `01-init.sql` - Schema and table creation
2. `02-seed-data.sql` - Seed data for development/testing

## PostgreSQL Scripts

- **File pattern**: `*.sql` or `*.sh`
- **Location**: Mounted to `/docker-entrypoint-initdb.d/` in the container
- **Execution**: Runs only on first container start (when data volume is empty)
- **User**: Executes as the `POSTGRES_USER`

### Example Usage

```sql
-- Create tables
CREATE TABLE users (...);

-- Insert data
INSERT INTO users VALUES (...);
```

## MySQL Scripts

- **File**: `mysql-init.sql`
- **Location**: Mounted to `/docker-entrypoint-initdb.d/` in the container
- **Execution**: Runs only on first container start
- **Note**: Use `USE database_name;` at the beginning

### Example Usage

```sql
USE myapp_db;
CREATE TABLE users (...);
```

## MongoDB Scripts

- **File**: `mongo-init.js`
- **Location**: Mounted to `/docker-entrypoint-initdb.d/` in the container
- **Execution**: Runs only on first container start
- **Language**: JavaScript

### Example Usage

```javascript
db = db.getSiblingDB('myapp_db');
db.users.insertMany([...]);
```

## Important Notes

1. **One-time execution**: These scripts only run when the database volume is empty
2. **Re-running scripts**: To re-run initialization scripts, you must remove the volume:
   ```bash
   docker-compose down -v
   docker-compose up -d
   ```
3. **Idempotent scripts**: Use `CREATE TABLE IF NOT EXISTS` and `INSERT ... ON CONFLICT` to make scripts re-runnable
4. **Secrets**: Never commit real passwords or sensitive data to these files
5. **Environment variables**: Scripts can use environment variables passed to the container

## Custom Scripts

Add your own initialization scripts to this directory:
- PostgreSQL: `0X-your-script.sql`
- MySQL: Update `mysql-init.sql`
- MongoDB: Update `mongo-init.js`

## Testing Initialization

```bash
# Remove volumes and restart
docker-compose down -v
docker-compose up -d

# Check logs
docker-compose logs postgres
docker-compose logs mysql
docker-compose logs mongodb

# Verify data
docker-compose exec postgres psql -U appuser -d myapp_db -c "SELECT * FROM users;"
docker-compose exec mysql mysql -u appuser -pchangeme myapp_db -e "SELECT * FROM users;"
docker-compose exec mongodb mongosh -u appuser -p changeme myapp_db --eval "db.users.find()"
```
