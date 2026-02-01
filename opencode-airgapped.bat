@echo off
REM OpenCode Air-gapped Execution Script
REM This script sets the required environment variables and runs OpenCode

REM Disable network features
set OPENCODE_DISABLE_MODELS_FETCH=true
set OPENCODE_DISABLE_AUTOUPDATE=true
set OPENCODE_DISABLE_LSP_DOWNLOAD=true
set OPENCODE_DISABLE_DEFAULT_PLUGINS=true

REM Set your internal API key here (or as system environment variable)
REM set INTERNAL_API_KEY=your-api-key-here

REM Run OpenCode with optional arguments
if "%1"=="" (
    npx opencode
) else (
    npx opencode %*
)
