# Docker Compose Deployment Guide

This guide explains how to use the GitLab CI/CD pipeline to deploy multi-container applications with databases, caching, and other services using Docker Compose.

## 📋 Table of Contents

- [Overview](#overview)
- [Supported Databases](#supported-databases)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Database Management](#database-management)
- [Customization](#customization)
- [Troubleshooting](#troubleshooting)

## 🎯 Overview

The Docker Compose deployment strategy allows you to deploy complete application stacks including:

- **Application container** (your Docker image)
- **PostgreSQL** database
- **Redis** cache
- **PgAdmin** (optional database management UI)

Each environment (dev, staging, prod) runs on isolated networks with separate databases and ports.

## 🗄️ Supported Databases

The pipeline includes example configurations for:

| Database | File | Admin Tool |
|----------|------|------------|
| PostgreSQL | `docker-compose.yml` | PgAdmin (port 5050) |
| MySQL | `docker-compose.mysql.yml` | PhpMyAdmin (port 8081) |
| MongoDB | `docker-compose.mongo.yml` | Mongo Express (port 8081) |

To use a different database, copy the respective file to `docker-compose.yml`.

## 🚀 Quick Start

### 1. Enable Docker Compose Deployment

Set the deployment strategy in GitLab CI/CD variables:

**Option A: Via GitLab UI**
- Go to: Settings → CI/CD → Variables
- Add variable: `DEPLOY_STRATEGY` = `compose`

**Option B: Via .gitlab-ci.yml**
```yaml
variables:
  DEPLOY_STRATEGY: "compose"
```

### 2. Configure Database Credentials

**For Development** (using default credentials):
No configuration needed. Default credentials are in `.env.compose-dev`.

**For Staging/Production** (required):
Set these variables in GitLab CI/CD settings:
```
DB_PASSWORD=your_secure_password_here
POSTGRES_PASSWORD=your_secure_password_here
REDIS_PASSWORD=your_redis_password_here
```

### 3. Deploy

Push your code and navigate to:
- CI/CD → Pipelines
- Wait for build to complete
- Click the play button on `deploy:compose:dev` (or staging/prod)

### 4. Access Your Application

| Environment | App URL | Database Port | Redis Port |
|------------|---------|---------------|------------|
| Development | http://localhost:8080 | 5432 | 6379 |
| Staging | http://localhost:8081 | 5433 | 6380 |
| Production | http://localhost:8082 | 5434 | 6381 |

## ⚙️ Configuration

### Environment Files

The pipeline uses environment-specific configuration files:

```
.env.example           # Template with all variables
.env.compose-dev       # Development configuration
.env.compose-staging   # Staging configuration
.env.compose-prod      # Production configuration
```

### Key Variables

**Application Configuration:**
```env
APP_PORT=8080
NODE_ENV=development
```

**Database Configuration:**
```env
POSTGRES_DB=myapp_dev
POSTGRES_USER=appuser
POSTGRES_PASSWORD=dev_password_123
POSTGRES_PORT=5432
DATABASE_URL=postgresql://appuser:dev_password_123@postgres:5432/myapp_dev
```

**Redis Configuration:**
```env
REDIS_PORT=6379
REDIS_PASSWORD=
REDIS_URL=redis://redis:6379/0
```

### Docker Compose Project Structure

Each deployment creates isolated resources:

```
myapp-compose-dev/
├── myapp-compose-dev-app         # Application container
├── myapp-compose-dev-postgres    # PostgreSQL database
├── myapp-compose-dev-redis       # Redis cache
└── myapp-compose-dev-pgadmin     # PgAdmin (optional)
```

## 🗄️ Database Management

### Accessing Databases

**PostgreSQL via CLI:**
```bash
# Development
docker exec -it Akahige86-compose-dev-postgres-1 psql -U appuser -d myapp_dev

# Staging
docker exec -it Akahige86-compose-staging-postgres-1 psql -U appuser -d myapp_staging

# Production
docker exec -it Akahige86-compose-prod-postgres-1 psql -U appuser -d myapp_production
```

**PostgreSQL via PgAdmin:**
1. Navigate to http://localhost:5050
2. Login with credentials from `.env.compose-dev`:
   - Email: `admin@localhost.com`
   - Password: `admin`
3. Add server connection:
   - Host: `postgres`
   - Port: `5432`
   - Username: `appuser`
   - Password: from environment file

### Database Initialization

Scripts in `init-db/` directory run automatically on first startup:

```
init-db/
├── 01-init.sql         # Schema creation (PostgreSQL)
├── 02-seed-data.sql    # Seed data (PostgreSQL)
├── mysql-init.sql      # MySQL initialization
├── mongo-init.js       # MongoDB initialization
└── README.md           # Initialization guide
```

**Important:** These scripts only run when the database volume is empty (first deployment).

### Running Database Migrations

The pipeline can automatically run migrations when `RUN_MIGRATIONS=true`:

**Edit `.gitlab/ci-templates/deploy-compose.yml`:**
```yaml
if [ -n "${RUN_MIGRATIONS}" ] && [ "${RUN_MIGRATIONS}" = "true" ]; then
  # Add your migration command:
  ${DOCKER_COMPOSE_CMD} exec -T app npm run migrate
  # or: python manage.py migrate
  # or: rails db:migrate
  # or: liquibase update
fi
```

### Database Backups

**Manual Backup via Pipeline:**
1. Go to CI/CD → Pipelines
2. Find `backup:database` job
3. Click play button
4. Backups saved to `/opt/deployments/backups/${PROJECT_NAME}/`

**Manual Backup via Command Line:**
```bash
# Backup development database
docker exec Akahige86-compose-dev-postgres-1 pg_dump -U appuser myapp_dev > backup.sql

# Backup all databases
docker exec Akahige86-compose-dev-postgres-1 pg_dumpall -U appuser > backup-all.sql

# Compress backup
gzip backup.sql
```

**Restore Database:**
```bash
# Restore from backup
cat backup.sql | docker exec -i Akahige86-compose-dev-postgres-1 psql -U appuser myapp_dev

# Or for compressed backup
gunzip -c backup.sql.gz | docker exec -i Akahige86-compose-dev-postgres-1 psql -U appuser myapp_dev
```

## 🔧 Customization

### Adding Services

Edit `docker-compose.yml` to add new services:

```yaml
services:
  # Existing services...

  # Add Elasticsearch
  elasticsearch:
    image: elasticsearch:8.11.0
    container_name: ${COMPOSE_PROJECT_NAME}-elasticsearch
    environment:
      - discovery.type=single-node
      - "ES_JAVA_OPTS=-Xms512m -Xmx512m"
    ports:
      - "9200:9200"
    networks:
      - app-network
    volumes:
      - elasticsearch-data:/usr/share/elasticsearch/data

volumes:
  elasticsearch-data:
```

### Using MySQL Instead of PostgreSQL

```bash
# Copy MySQL compose file
cp docker-compose.mysql.yml docker-compose.yml

# Update environment file
cp .env.example .env.compose-dev
# Edit .env.compose-dev with MySQL variables
```

### Using MongoDB Instead of PostgreSQL

```bash
# Copy MongoDB compose file
cp docker-compose.mongo.yml docker-compose.yml

# Update environment file
# Edit .env.compose-dev with MongoDB variables
```

### Custom Environment Variables

Add custom variables to your `.env.compose-*` files:

```env
# Custom application variables
STRIPE_API_KEY=your_stripe_key
SENDGRID_API_KEY=your_sendgrid_key
AWS_ACCESS_KEY_ID=your_aws_key
AWS_SECRET_ACCESS_KEY=your_aws_secret
```

These are automatically passed to your application container.

### Volume Mounts

Add persistent storage for your application:

```yaml
services:
  app:
    volumes:
      - app-data:/app/data
      - app-uploads:/app/uploads
      - app-logs:/app/logs

volumes:
  app-data:
  app-uploads:
  app-logs:
```

## 🐛 Troubleshooting

### Services Won't Start

**Check logs:**
```bash
# View all service logs
docker-compose --project-name myapp-compose-dev logs

# View specific service
docker-compose --project-name myapp-compose-dev logs postgres
docker-compose --project-name myapp-compose-dev logs app

# Follow logs
docker-compose --project-name myapp-compose-dev logs -f app
```

**Check service status:**
```bash
docker-compose --project-name myapp-compose-dev ps
```

### Database Connection Failed

**Common issues:**

1. **Database not ready:** Wait for health check to pass
   ```bash
   docker-compose --project-name myapp-compose-dev ps
   # Look for "(healthy)" status
   ```

2. **Wrong credentials:** Check environment variables
   ```bash
   docker-compose --project-name myapp-compose-dev config
   ```

3. **Wrong host:** Use service name, not `localhost`
   ```env
   # ✓ Correct
   DATABASE_URL=postgresql://user:pass@postgres:5432/db

   # ✗ Wrong
   DATABASE_URL=postgresql://user:pass@localhost:5432/db
   ```

### Port Already in Use

**Find process using port:**
```bash
sudo lsof -i :5432
sudo netstat -tulpn | grep :5432
```

**Use different port:** Edit `.env.compose-*`:
```env
POSTGRES_PORT=5435
```

### Database Initialization Scripts Not Running

**Cause:** Database volume already exists from previous deployment.

**Solution:** Remove volume and redeploy:
```bash
# Stop and remove volumes
docker-compose --project-name myapp-compose-dev down -v

# Redeploy via pipeline or manually
docker-compose --project-name myapp-compose-dev up -d
```

### Cannot Access Database from Host

**PostgreSQL example:**
```bash
# Check if port is exposed
docker ps | grep postgres

# Connect from host
psql -h localhost -p 5432 -U appuser -d myapp_dev

# Or using Docker exec
docker exec -it myapp-compose-dev-postgres-1 psql -U appuser -d myapp_dev
```

### Volumes Taking Too Much Space

**Check volume usage:**
```bash
docker system df -v
```

**Clean up unused volumes:**
```bash
docker volume prune
```

**Remove specific environment volumes:**
```bash
docker-compose --project-name myapp-compose-dev down -v
```

### Migration Errors

**Run migrations manually:**
```bash
# Enter application container
docker exec -it myapp-compose-dev-app-1 sh

# Run migrations
npm run migrate
# or: python manage.py migrate
# or: rails db:migrate
```

## 📊 Monitoring

### Health Checks

All services have health checks defined:

```bash
# Check health status
docker inspect --format='{{.State.Health.Status}}' myapp-compose-dev-postgres-1
docker inspect --format='{{.State.Health.Status}}' myapp-compose-dev-redis-1
docker inspect --format='{{.State.Health.Status}}' myapp-compose-dev-app-1
```

### Resource Usage

```bash
# View resource usage
docker stats

# View specific project
docker stats --filter "name=myapp-compose-dev"
```

### Connection Testing

**Test PostgreSQL:**
```bash
docker exec myapp-compose-dev-postgres-1 pg_isready -U appuser
```

**Test Redis:**
```bash
docker exec myapp-compose-dev-redis-1 redis-cli ping
```

**Test Application:**
```bash
curl http://localhost:8080/health
```

## 🔒 Security Best Practices

1. **Never commit secrets:** Use GitLab CI/CD variables for sensitive data
2. **Change default passwords:** Especially for production
3. **Use strong passwords:** Generate with `openssl rand -base64 32`
4. **Disable admin tools in production:** Remove pgadmin/phpmyadmin profiles
5. **Limit network exposure:** Only expose necessary ports
6. **Regular backups:** Schedule database backups
7. **Update images regularly:** Use `docker-compose pull` before deployment

## 📚 Additional Resources

- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [PostgreSQL Docker Image](https://hub.docker.com/_/postgres)
- [Redis Docker Image](https://hub.docker.com/_/redis)
- [MySQL Docker Image](https://hub.docker.com/_/mysql)
- [MongoDB Docker Image](https://hub.docker.com/_/mongo)

---

For general pipeline documentation, see [PIPELINE.md](PIPELINE.md)
