#!/bin/bash

# Frontend VM Setup Script
# This script configures the frontend tier VMs with security hardening and monitoring

set -e

# Variables
ENVIRONMENT="${environment}"
LOG_FILE="/var/log/frontend-setup.log"

# Create log file
touch $LOG_FILE
exec 1> >(tee -a $LOG_FILE)
exec 2>&1

echo "Starting frontend VM setup for environment: $ENVIRONMENT"
echo "Timestamp: $(date)"

# Update system packages
echo "Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y

# Install required packages
echo "Installing required packages..."
apt-get install -y \
    nginx \
    nodejs \
    npm \
    curl \
    wget \
    unzip \
    jq \
    fail2ban \
    ufw \
    htop \
    net-tools \
    supervisor

# Configure firewall
echo "Configuring firewall..."
ufw --force enable
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh
ufw allow 80/tcp
ufw allow 443/tcp

# Install and configure fail2ban
echo "Configuring fail2ban..."
systemctl enable fail2ban
systemctl start fail2ban

# Configure nginx
echo "Configuring nginx..."
cat > /etc/nginx/sites-available/default << 'EOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;

    root /var/www/html;
    index index.html index.htm index.nginx-debian.html;

    server_name _;

    # Security headers
    add_header X-Frame-Options DENY;
    add_header X-Content-Type-Options nosniff;
    add_header X-XSS-Protection "1; mode=block";
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains";

    # Health check endpoint
    location /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }

    location / {
        try_files $uri $uri/ =404;
        # Proxy to backend API if needed
        # proxy_pass http://backend-lb:8080;
        # proxy_set_header Host $host;
        # proxy_set_header X-Real-IP $remote_addr;
        # proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        # proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

# Create a simple index page
cat > /var/www/html/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Azure Landing Zone Frontend</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .container { max-width: 800px; margin: 0 auto; }
        .status { color: green; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <h1>Azure Landing Zone - Frontend Tier</h1>
        <p class="status">Service Status: Running</p>
        <p>Environment: ENVIRONMENT_PLACEHOLDER</p>
        <p>Server: HOSTNAME_PLACEHOLDER</p>
        <p>Last Updated: TIMESTAMP_PLACEHOLDER</p>
    </div>
</body>
</html>
EOF

# Replace placeholders
sed -i "s/ENVIRONMENT_PLACEHOLDER/$ENVIRONMENT/g" /var/www/html/index.html
sed -i "s/HOSTNAME_PLACEHOLDER/$(hostname)/g" /var/www/html/index.html
sed -i "s/TIMESTAMP_PLACEHOLDER/$(date)/g" /var/www/html/index.html

# Test nginx configuration
nginx -t

# Enable and start nginx
systemctl enable nginx
systemctl restart nginx

# Install Azure CLI for monitoring integration
echo "Installing Azure CLI..."
curl -sL https://aka.ms/InstallAzureCLIDeb | bash

# Configure log rotation
echo "Configuring log rotation..."
cat > /etc/logrotate.d/frontend-app << 'EOF'
/var/log/frontend-setup.log {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 0644 root root
}
EOF

# Create monitoring script
echo "Setting up monitoring..."
cat > /usr/local/bin/health-check.sh << 'EOF'
#!/bin/bash
# Simple health check script
curl -f http://localhost/health > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "$(date): Health check passed" >> /var/log/health-check.log
    exit 0
else
    echo "$(date): Health check failed" >> /var/log/health-check.log
    exit 1
fi
EOF

chmod +x /usr/local/bin/health-check.sh

# Add health check to cron
echo "*/5 * * * * root /usr/local/bin/health-check.sh" >> /etc/crontab

# Enable automatic security updates
echo "Configuring automatic security updates..."
apt-get install -y unattended-upgrades
echo 'Unattended-Upgrade::Automatic-Reboot "false";' >> /etc/apt/apt.conf.d/50unattended-upgrades

# Set up system monitoring
echo "Configuring system monitoring..."
cat > /etc/supervisor/conf.d/system-monitor.conf << 'EOF'
[program:system-monitor]
command=/usr/local/bin/system-monitor.sh
autostart=true
autorestart=true
stderr_logfile=/var/log/system-monitor.err.log
stdout_logfile=/var/log/system-monitor.out.log
user=root
EOF

# Create system monitor script
cat > /usr/local/bin/system-monitor.sh << 'EOF'
#!/bin/bash
while true; do
    # Log system metrics
    echo "$(date): CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}'), Memory: $(free | grep Mem | awk '{printf("%.2f%", $3/$2 * 100.0)}')" >> /var/log/system-metrics.log
    sleep 60
done
EOF

chmod +x /usr/local/bin/system-monitor.sh

# Start supervisor
systemctl enable supervisor
systemctl start supervisor

echo "Frontend VM setup completed successfully!"
echo "Services started:"
echo "- nginx: $(systemctl is-active nginx)"
echo "- fail2ban: $(systemctl is-active fail2ban)"
echo "- supervisor: $(systemctl is-active supervisor)"
echo "- ufw: $(ufw status | head -1)"

# Final system status
echo "System information:"
echo "- OS: $(lsb_release -d | cut -f2)"
echo "- Kernel: $(uname -r)"
echo "- Memory: $(free -h | grep Mem | awk '{print $2}')"
echo "- Disk: $(df -h / | tail -1 | awk '{print $4}') free"

echo "Frontend setup completed at $(date)"