#!/usr/bin/env bash
set -e

export APP_NAME="minisurvey-server"
export APP_ROOT="/home/FYP/xiaoju-survey/server"
export ENTRY_FILE="dist/main.js"

export NODE_ENV="minisurvey"
export PORT="3001"

export XIAOJU_SURVEY_MONGO_AUTH_SOURCE="admin"
export XIAOJU_SURVEY_MONGO_DB_NAME="minisurvey"
export XIAOJU_SURVEY_MONGO_URL="mongodb://admin:StrongPassword123!@127.0.0.1:27017/minisurvey?authSource=admin&retryWrites=true&w=majority&maxPoolSize=50&minPoolSize=5&connectTimeoutMS=30000&socketTimeoutMS=30000&serverSelectionTimeoutMS=30000"

export XIAOJU_SURVEY_JWT_SECRET="xiaoju-survey-prod-jwt-secret-2026"
export XIAOJU_SURVEY_JWT_EXPIRES_IN="7d"

export XIAOJU_SURVEY_RESPONSE_AES_ENCRYPT_SECRET_KEY="xiaoju-survey-aes-key-2026"
export XIAOJU_SURVEY_LOGGER_FILENAME="/home/FYP/xiaoju-survey/server/logs/minisurvey-server.log"

