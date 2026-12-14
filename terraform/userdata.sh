
#!/bin/bash

dnf install -y nginx amazon-cloudwatch-agent

systemctl enable nginx
systemctl start nginx

mkdir -p /var/log/uc09

cat > /usr/share/nginx/html/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
<title>UC09 Monitoring Project</title>
</head>
<body>
<h1>UC09 - Centralized Monitoring System</h1>
<h2>EC2 Nginx Server is Running</h2>
<p>Monitoring by Amazon CloudWatch</p>
</body>
</html>
EOF

echo "INFO: UC09 application started" >> /var/log/uc09/app.log

cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<'EOF'
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root"
  },
  "metrics": {
    "namespace": "UC09/EC2",
    "append_dimensions": {
      "InstanceId": "${aws:InstanceId}"
    },
    "metrics_collected": {
      "mem": {
        "measurement": ["mem_used_percent"],
        "metrics_collection_interval": 60
      },
      "disk": {
        "measurement": ["used_percent"],
        "resources": ["/"],
        "metrics_collection_interval": 60
      }
    }
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/nginx/access.log",
            "log_group_name": "/uc09/nginx/access",
            "log_stream_name": "{instance_id}"
          },
          {
            "file_path": "/var/log/nginx/error.log",
            "log_group_name": "/uc09/nginx/error",
            "log_stream_name": "{instance_id}"
          },
          {
            "file_path": "/var/log/uc09/app.log",
            "log_group_name": "/uc09/application",
            "log_stream_name": "{instance_id}"
          }
        ]
      }
    }
  }
}
EOF

systemctl enable amazon-cloudwatch-agent

/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s
