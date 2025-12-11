#!/bin/bash
set -e
set -x

if [ -z "$REPOSITORY_URI" ]; then
  echo "ERROR: REPOSITORY_URI is empty. Set it as a CodeBuild environment variable."
  exit 1
fi

echo "Starting build script..."

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=${AWS_DEFAULT_REGION}

echo "Account ID: $ACCOUNT_ID, Region: $REGION"
echo "Using ECR repository: $REPOSITORY_URI"

# ✅ ALWAYS generate a unique image tag per build
# Prefer CodeBuild build ID, fallback to timestamp
if [ -n "$CODEBUILD_BUILD_ID" ]; then
  # CODEBUILD_BUILD_ID looks like: "flask-ecs-build:1234abcd-5678-90ef..."
  # Replace ":" and "/" with "-" to make it a valid tag
  IMAGE_TAG="${CODEBUILD_BUILD_ID//[:\/]/-}"
else
  IMAGE_TAG="$(date +%Y%m%d%H%M%S)"
fi

echo "Using image tag: $IMAGE_TAG"

echo "Logging in to ECR..."
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REPOSITORY_URI"

echo "Building Docker image..."
docker build -t "$REPOSITORY_URI:$IMAGE_TAG" .

echo "Pushing image to ECR with tag $IMAGE_TAG..."
docker push "$REPOSITORY_URI:$IMAGE_TAG"

echo "Creating imagedefinitions.json..."
printf '[{"name":"flask-app-container","imageUri":"%s"}]\n' "$REPOSITORY_URI:$IMAGE_TAG" > imagedefinitions.json

echo "imagedefinitions.json contents:"
cat imagedefinitions.json
