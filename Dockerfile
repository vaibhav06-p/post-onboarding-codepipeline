# Use official Python image from AWS ECR Public (avoids Docker Hub rate limit)
FROM public.ecr.aws/docker/library/python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    build-essential \
 && rm -rf /var/lib/apt/lists/*

# Copy requirements and install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
RUN pip install pymysql

# Copy the rest of the app
COPY . .

# ✅ Make sure wait-for-it.sh is present at /wait-for-it.sh
COPY wait-for-it.sh /wait-for-it.sh
RUN chmod +x /wait-for-it.sh

# Expose Flask/Gunicorn port
EXPOSE 5000

# ✅ Wait for RDS and then start Gunicorn
CMD ["sh", "-c", "/wait-for-it.sh ${DB_HOST}:${DB_PORT} -t 60 -- gunicorn -b 0.0.0.0:5000 app:app"]
