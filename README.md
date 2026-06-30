# YYAPI Codex Proxy Setup

This repository packages a local YYAPI filtering proxy for Codex Desktop on Windows.

The proxy listens on:

```text
http://127.0.0.1:17891/v1
```

It forwards upstream to:

```text
https://www.yyapi.cloud/v1
```

For `POST /v1/responses`, it removes tools whose `type` is `image_generation`, `web_search`, or `web_search_preview`. Other request fields are preserved. Other paths such as `/v1/models` and `/v1/chat/completions` are forwarded normally.

The proxy does not print API keys, Authorization headers, or `auth.json` tokens.

## Quick install on Windows

If you are new to PowerShell:

1. Open the folder for this repository in File Explorer.
2. Click the address bar, type `powershell`, and press `Enter`.
3. Run this command:

```powershell
.\scripts\install-windows-task.ps1
```

If Windows blocks the script because of the execution policy, run this one-time command from the repository folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\install-windows-task.ps1
```

The installer will:

1. Copy `yyapi_proxy.py` to the current user's `.codex` directory.
2. Create or replace the Windows scheduled task `YYAPI Codex Proxy`.
3. Start the task immediately.
4. Verify whether `http://127.0.0.1:17891/v1/models` responds.

For a foreground manual run:

```powershell
python "$env:USERPROFILE\.codex\yyapi_proxy.py"
```

Do not hard-code another device's Windows user path. Use `$env:USERPROFILE\.codex\yyapi_proxy.py` so the command resolves to the current Windows user.

If you need to see the resolved path:

```powershell
Join-Path $env:USERPROFILE ".codex\yyapi_proxy.py"
```

## Codex provider config

Point the YYAPI provider base URL in Codex to:

```text
http://127.0.0.1:17891/v1
```

Keep the real YYAPI API key in the Codex auth store or local environment according to your Codex setup. Do not put keys in this repository.

## Image generation rule

For image/imagegen tasks, do not route image generation through this proxy. Use the direct YYAPI image generation rules in:

```text
docs/global-agents-yyapi-rule.md
```

If the device does not have `YYAPI_IMAGE_API_KEY`, Codex should walk the user through opening Windows PowerShell and running the `Read-Host` commands from that document. The key must be pasted into PowerShell, not into chat.

## Prompt for another Codex device

Use the reusable prompt in:

```text
docs/codex-deploy-prompt.md
```

Public repository URL:

```text
https://github.com/luo-qiu/yyapi-codex-proxy-setup
```

## Verify locally

Run the unit tests:

```powershell
python -m unittest discover -s tests
```

Run the proxy manually:

```powershell
python yyapi_proxy.py
```

Then in another PowerShell window:

```powershell
Invoke-WebRequest -UseBasicParsing http://127.0.0.1:17891/v1/models
```

An HTTP response, including an authentication error from upstream, means the local listener responded and forwarded the request.
