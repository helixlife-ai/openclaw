#!/bin/sh
docker buildx build --platform linux/arm64 -t openclaw-gateway:local --load .
