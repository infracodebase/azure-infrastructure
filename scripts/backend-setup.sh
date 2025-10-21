#!/bin/bash

# Backend VM Setup Script
# This script configures the backend tier VMs with security hardening and monitoring

set -e

# Variables
ENVIRONMENT="${environment}"
LOG_FILE="/var/log/backend-setup.log"

# Create log file
touch $LOG_FILE
exec 1> >(tee -a $LOG_FILE)
exec 2>&1

echo "Starting backend VM setup for environment: $ENVIRONMENT"
echo "Timestamp: $(date)"

# Update system packages
echo "Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y

# Install required packages
echo "Installing required packages..."
apt-get install -y \
    nodejs \
    npm \
    python3 \
    python3-pip \
    curl \
    wget \
    unzip \
    jq \
    fail2ban \
    ufw \
    htop \
    net-tools \
    supervisor \
    redis-server \
    postgresql-client

# Configure firewall
echo "Configuring firewall..."
ufw --force enable
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 8080/tcp
ufw allow 3000/tcp

# Install and configure fail2ban
echo "Configuring fail2ban..."
systemctl enable fail2ban
systemctl start fail2ban

# Install PM2 for Node.js process management
echo "Installing PM2..."
npm install -g pm2

# Create application directory
echo "Setting up application structure..."
mkdir -p /opt/backend-app
cd /opt/backend-app

# Create a simple backend application
echo "Creating sample backend application..."
cat > package.json << 'EOF'
{
  "name": "azure-backend-app",
  "version": "1.0.0",
  "description": "Backend application for Azure Landing Zone",
  "main": "server.js",
  "scripts": {
    "start": "node server.js",
    "dev": "nodemon server.js"
  },
  "dependencies": {
    "express": "^4.18.2",
    "helmet": "^7.0.0",
    "cors": "^2.8.5",
    "winston": "^3.10.0",
    "express-rate-limit": "^6.8.1"
  },
  "engines": {
    "node": ">=14.0.0"
  }
}
EOF

# Install dependencies
npm install

# Create the backend server
cat > server.js << 'EOF'
const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const winston = require('winston');
const rateLimit = require('express-rate-limit');

const app = express();
const PORT = process.env.PORT || 8080;
const ENVIRONMENT = process.env.ENVIRONMENT || 'production';

// Configure logging
const logger = winston.createLogger({
  level: 'info',
  format: winston.format.combine(
    winston.format.timestamp(),
    winston.format.json()
  ),
  transports: [
    new winston.transports.File({ filename: '/var/log/backend-app.log' }),
    new winston.transports.Console()
  ]
});

// Security middleware
app.use(helmet());

// CORS configuration
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS ? process.env.ALLOWED_ORIGINS.split(',') : ['http://localhost:3000'],
  credentials: true
}));

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
  message: 'Too many requests from this IP, please try again later.'
});
app.use(limiter);

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// Request logging middleware
app.use((req, res, next) => {
  logger.info(`${req.method} ${req.url} - ${req.ip}`);
  next();
});

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    environment: ENVIRONMENT,
    hostname: require('os').hostname(),
    uptime: process.uptime()
  });
});

// API endpoints
app.get('/api/status', (req, res) => {
  res.json({
    service: 'backend-api',
    environment: ENVIRONMENT,
    version: '1.0.0',
    timestamp: new Date().toISOString()
  });
});

app.get('/api/data', (req, res) => {
  const sampleData = {
    message: 'Hello from Azure Landing Zone Backend',
    environment: ENVIRONMENT,
    server: require('os').hostname(),
    timestamp: new Date().toISOString(),
    data: [
      { id: 1, name: 'Sample Item 1', category: 'A' },
      { id: 2, name: 'Sample Item 2', category: 'B' },
      { id: 3, name: 'Sample Item 3', category: 'A' }
    ]
  };

  res.json(sampleData);
});

// Error handling middleware
app.use((err, req, res, next) => {
  logger.error('Unhandled error:', err);
  res.status(500).json({
    error: 'Internal server error',
    timestamp: new Date().toISOString()
  });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    error: 'Endpoint not found',
    timestamp: new Date().toISOString()
  });
});

// Start server
app.listen(PORT, '0.0.0.0', () => {
  logger.info(`Backend server running on port ${PORT} in ${ENVIRONMENT} environment`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  logger.info('SIGTERM received, shutting down gracefully');
  process.exit(0);
});

process.on('SIGINT', () => {
  logger.info('SIGINT received, shutting down gracefully');
  process.exit(0);
});
EOF

# Create PM2 ecosystem file
cat > ecosystem.config.js << 'EOF'
module.exports = {
  apps: [{
    name: 'backend-app',
    script: './server.js',
    instances: 'max',
    exec_mode: 'cluster',
    env: {
      NODE_ENV: 'production',
      PORT: 8080,
      ENVIRONMENT: process.env.ENVIRONMENT || 'production'
    },
    log_file: '/var/log/backend-app-combined.log',
    out_file: '/var/log/backend-app-out.log',
    error_file: '/var/log/backend-app-error.log',
    log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
    merge_logs: true,
    max_memory_restart: '1G',
    node_args: '--max-old-space-size=1024'
  }]
};
EOF

# Set proper permissions
chown -R root:root /opt/backend-app
chmod -R 755 /opt/backend-app

# Start the application with PM2
echo "Starting backend application..."
cd /opt/backend-app
pm2 start ecosystem.config.js
pm2 save
pm2 startup systemd -u root --hp /root

# Configure Redis
echo "Configuring Redis..."
systemctl enable redis-server
systemctl start redis-server

# Install Azure CLI for monitoring integration
echo "Installing Azure CLI..."
curl -sL https://aka.ms/InstallAzureCLIDeb | bash

# Configure log rotation
echo "Configuring log rotation..."
cat > /etc/logrotate.d/backend-app << 'EOF'
/var/log/backend-*.log {
    daily
    missingok
    rotate 14
    compress
    delaycompress
    notifempty
    create 0644 root root
    postrotate
        pm2 reloadLogs
    endscript
}
EOF

# Create monitoring script
echo "Setting up monitoring..."
cat > /usr/local/bin/backend-health-check.sh << 'EOF'
#!/bin/bash
# Backend health check script
curl -f http://localhost:8080/health > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "$(date): Backend health check passed" >> /var/log/backend-health.log
    exit 0
else
    echo "$(date): Backend health check failed" >> /var/log/backend-health.log
    # Restart the application if health check fails
    pm2 restart backend-app
    exit 1
fi
EOF

chmod +x /usr/local/bin/backend-health-check.sh

# Add health check to cron
echo "*/2 * * * * root /usr/local/bin/backend-health-check.sh" >> /etc/crontab

# Enable automatic security updates
echo "Configuring automatic security updates..."
apt-get install -y unattended-upgrades
echo 'Unattended-Upgrade::Automatic-Reboot "false";' >> /etc/apt/apt.conf.d/50unattended-upgrades

# Set up system monitoring
echo "Configuring system monitoring..."
cat > /etc/supervisor/conf.d/system-monitor.conf << 'EOF'
[program:backend-system-monitor]
command=/usr/local/bin/backend-system-monitor.sh
autostart=true
autorestart=true
stderr_logfile=/var/log/backend-system-monitor.err.log
stdout_logfile=/var/log/backend-system-monitor.out.log
user=root
EOF

# Create system monitor script
cat > /usr/local/bin/backend-system-monitor.sh << 'EOF'
#!/bin/bash
while true; do
    # Log system metrics
    echo "$(date): CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}'), Memory: $(free | grep Mem | awk '{printf("%.2f%", $3/$2 * 100.0)}')" >> /var/log/backend-system-metrics.log

    # Check PM2 processes
    pm2 list --no-color | grep backend-app >> /var/log/backend-pm2-status.log

    sleep 60
done
EOF

chmod +x /usr/local/bin/backend-system-monitor.sh

# Start supervisor
systemctl enable supervisor
systemctl start supervisor

echo "Backend VM setup completed successfully!"
echo "Services started:"
echo "- PM2 Backend App: $(pm2 list | grep backend-app | awk '{print $10}')"
echo "- Redis: $(systemctl is-active redis-server)"
echo "- fail2ban: $(systemctl is-active fail2ban)"
echo "- supervisor: $(systemctl is-active supervisor)"
echo "- ufw: $(ufw status | head -1)"

# Test the backend service
echo "Testing backend service..."
sleep 5
curl -f http://localhost:8080/health
if [ $? -eq 0 ]; then
    echo "Backend service is responding correctly"
else
    echo "Warning: Backend service is not responding"
fi

# Final system status
echo "System information:"
echo "- OS: $(lsb_release -d | cut -f2)"
echo "- Kernel: $(uname -r)"
echo "- Memory: $(free -h | grep Mem | awk '{print $2}')"
echo "- Disk: $(df -h / | tail -1 | awk '{print $4}') free"
echo "- Node.js: $(node --version)"
echo "- npm: $(npm --version)"

echo "Backend setup completed at $(date)"