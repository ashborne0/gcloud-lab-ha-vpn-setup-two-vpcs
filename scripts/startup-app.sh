#!/bin/bash
apt-get update && apt-get install -y nginx traceroute netcat-traditional
echo "Hello from vpc-demo-instance1" > /var/www/html/index.html
systemctl enable nginx && systemctl start nginx