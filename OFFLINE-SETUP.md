# OpenCode Offline Runtime Setup Guide

This guide explains how to configure OpenCode to run completely offline in air-gapped environments.

## Overview

This fork optimizes OpenCode to run in closed networks without internet access. Key improvements:

- **Network timeout reduction**: All external API calls now have 2-second timeouts
- **Auto-update disable support**: Version check timeouts added
- **Model info fetch timeout**: models.dev API timeout reduced from 10s → 2s
- **Share feature timeout**: opncd.ai connection timeout added
- **Well-known config timeout**: Remote config fetch timeout added

## Key Modifications

### 1. Startup Network Call Optimization

The following files have been modified:

- `packages/opencode/src/config/config.ts`: Added 2s timeout to well-known config fetch
- `packages/opencode/src/installation/index.ts`: Added 2s timeout to version check APIs
- `packages/opencode/src/provider/models.ts`: Reduced models.dev fetch timeout (10s → 2s)
- `packages/opencode/src/share/share-next.ts`: Added 2s timeout to share API calls
- `packages/opencode/src/share/share.ts`: Added 2s timeout to legacy share APIs
- `packages/opencode/src/cli/cmd/import.ts`: Added 5s timeout to import command fetch

### 2. Environment Variable-based Disabling

Leverages existing OpenCode environment variables to support offline mode.

## Offline Setup Instructions

### Step 1: Configure Environment Variables

Set the following environment variables to disable external network calls:

```bash
# Disable auto-update
export OPENCODE_DISABLE_AUTOUPDATE=1

# Disable model info fetching
export OPENCODE_DISABLE_MODELS_FETCH=1

# Disable automatic LSP server downloads (optional)
export OPENCODE_DISABLE_LSP_DOWNLOAD=1
```

For permanent configuration, add to `~/.bashrc` or `~/.zshrc`:

```bash
# OpenCode offline configuration
export OPENCODE_DISABLE_AUTOUPDATE=1
export OPENCODE_DISABLE_MODELS_FETCH=1
export OPENCODE_DISABLE_LSP_DOWNLOAD=1
```

### Step 2: Create Configuration File

Create `~/.config/opencode/config.jsonc` to configure your internal LLM API:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",

  // Model configuration (provider/model format)
  "model": "local/gpt-oss",
  "small_model": "local/gpt-oss",

  // Custom provider definition
  "provider": {
    "local": {
      "id": "local",
      "name": "Local GPT OSS",
      "env": [],
      "models": {
        "gpt-oss": {
          "id": "gpt-oss",
          "name": "GPT OSS Model",
          "release_date": "2025-01-13",
          "attachment": true,
          "reasoning": false,
          "temperature": true,
          "tool_call": true,
          "limit": {
            "context": 8000,
            "output": 2000
          },
          "cost": {
            "input": 0,
            "output": 0
          },
          "options": {
            // OpenAI-compatible API configuration
            "api": "http://your-internal-llm-server:8000/v1",
            "apiKey": "your-api-key-if-needed"
          }
        }
      }
    }
  },

  // Disable default providers (optional)
  "disabled_providers": [
    "anthropic",
    "openai",
    "google",
    "cohere",
    "mistral",
    "openrouter"
  ],

  // Disable share functionality
  "share": "disabled",

  // Disable auto-update
  "autoupdate": false
}
```

### Step 3: Configure OpenAI-compatible API

If your internal LLM API is not OpenAI-compatible, you may need to implement a custom provider.

**OpenAI-compatible API example:**

```bash
# Test the API
curl http://your-internal-llm-server:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer your-api-key" \
  -d '{
    "model": "gpt-oss",
    "messages": [{"role": "user", "content": "Hello"}],
    "stream": true
  }'
```

### Step 4: Preparation in Internet-connected Environment

Before moving to the air-gapped environment, prepare the following:

1. **Install and build OpenCode**
   ```bash
   git clone https://github.com/jamespapapa/my-opencode.git
   cd my-opencode
   bun install
   bun run build
   ```

2. **Package with node_modules**
   ```bash
   # Archive the entire project (including node_modules)
   tar -czf opencode-offline.tar.gz my-opencode/
   ```

3. **Cache model information (optional)**
   ```bash
   # Manually download models.dev data
   curl https://models.dev/api.json > ~/.cache/opencode/models.json
   ```

### Step 5: Transfer to Air-gapped Environment

1. Copy the archive to your air-gapped server
2. Extract the archive
   ```bash
   tar -xzf opencode-offline.tar.gz
   cd my-opencode
   ```

3. Apply environment variables and configuration file

4. Run OpenCode
   ```bash
   npx opencode
   ```

## Troubleshooting

### Issue: Startup still experiences delays

**Cause**: Some network calls are still waiting for timeout

**Solution**:
1. Verify all environment variables are correctly set
2. Configure DNS to fail quickly
3. Map blocked domains to `127.0.0.1` in `/etc/hosts`:
   ```
   127.0.0.1 api.github.com
   127.0.0.1 formulae.brew.sh
   127.0.0.1 registry.npmjs.org
   127.0.0.1 models.dev
   127.0.0.1 opncd.ai
   127.0.0.1 api.opencode.ai
   127.0.0.1 api.dev.opencode.ai
   ```

### Issue: "Unable to connect" error

**Cause**: LLM API endpoint misconfiguration

**Solution**:
1. Verify `options.api` address in configuration file is correct
2. Confirm LLM server is running
3. Test network connectivity:
   ```bash
   curl http://your-internal-llm-server:8000/v1/models
   ```

### Issue: Model not recognized

**Cause**: Model info fetch failed and no cache available

**Solution**:
1. Verify `OPENCODE_DISABLE_MODELS_FETCH=1` is set
2. Define custom provider in configuration file
3. Manually create model cache file (optional)

## Performance Optimization

### Reducing Startup Time

Expected startup time after modifications:
- **Before**: 10+ minutes (waiting for timeouts)
- **After**: 5-10 seconds (2s timeout × multiple calls)

For even faster startup:
1. Configure all environment variables
2. Add domain blocking in `/etc/hosts`
3. Reduce DNS timeout settings

### Memory Usage

Offline mode may slightly reduce memory usage as background tasks like share sync fail quickly.

## Unsupported Features

The following features will not work in air-gapped environments:

- ❌ Session sharing (Share)
- ❌ Automatic updates
- ❌ Web Search tool
- ❌ GitHub integration (PR, Issue)
- ❌ Remote well-known configuration
- ❌ Automatic LSP server downloads (when disabled via environment variable)

## Important Notes

1. **API Compatibility**: Your internal LLM API must support OpenAI-compatible format
2. **Tool Calling**: LLM must support function calling/tool use for full OpenCode functionality
3. **Streaming**: Streaming responses are recommended for optimal experience

## Additional Customization

### Adding Custom Tools (MCP)

To add internal tools in air-gapped environment:

```jsonc
{
  "mcp": {
    "internal-tool": {
      "type": "local",
      "command": ["bash", "/path/to/your-tool.sh"],
      "enabled": true
    }
  }
}
```

### Custom Prompts

Customize agent prompts:

```jsonc
{
  "agent": {
    "default": {
      "mode": "primary",
      "instructions": [
        "You are an AI assistant in an air-gapped environment.",
        "Do not attempt to access external resources."
      ]
    }
  }
}
```

## Contact and Contributions

This project is a fork of OpenCode optimized for air-gapped environments.

- Original project: https://github.com/anomalyco/opencode
- This fork: https://github.com/jamespapapa/my-opencode

Please submit bug reports or improvement suggestions as issues.

## License

Follows the license of the original OpenCode project.
