# YYAPI image generation global rule

Add this rule to the global `AGENTS.md` used by Codex on a device.

If another device has not set the YYAPI image key yet, ask the user to run these commands in local PowerShell. Do not ask the user to paste the key into chat.

```powershell
$key = Read-Host "Paste YYAPI key"
[Environment]::SetEnvironmentVariable("YYAPI_IMAGE_API_KEY", $key, "User")
$env:YYAPI_IMAGE_API_KEY = $key
```

## YYAPI image generation direct connection rules

- When an image/imagegen task needs YYAPI and the Codex `config.toml` YYAPI provider `base_url` points to `http://127.0.0.1:17891/v1`, do not send image generation through the local filtering proxy. Connect directly to `https://www.yyapi.cloud/v1`.
- Never write the image key to `AGENTS.md`, `config.toml`, logs, patches, or chat output. Read it from the local `YYAPI_IMAGE_API_KEY` environment variable.
- If the current process cannot read `$env:YYAPI_IMAGE_API_KEY` on Windows, read the user-level variable with `[Environment]::GetEnvironmentVariable("YYAPI_IMAGE_API_KEY", "User")`, but still never print the key.
- Direct YYAPI calls must set `Authorization: Bearer <YYAPI_IMAGE_API_KEY>`, `Content-Type: application/json`, `Accept: application/json`, and a browser-like `User-Agent`.
- Before generating an image, call `GET https://www.yyapi.cloud/v1/models`, filter for models whose `supported_endpoint_types` includes `image-generation`, and use the exact returned `id`. Do not guess model names.
- If a model `id` returned by `/models` contains Chinese or other non-ASCII characters, send JSON as UTF-8. In PowerShell, reuse the `$modelId` returned by `/models`, convert the JSON body with `[Text.Encoding]::UTF8.GetBytes($body)`, and set `-ContentType 'application/json; charset=utf-8'`.
- Generate images with `POST https://www.yyapi.cloud/v1/images/generations`. The body must include at least the exact `model`, `prompt`, `size` such as `1024x1024`, and `n: 1`.
- Prefer saving `data[].b64_json` from the response. If the response returns `data[].url`, download that URL and save it as a local image.
- Do not use `/v1/responses` with an `image_generation` tool through the local proxy for image generation. The proxy is intended to filter that tool.
- For failures: `403 error code: 1010` usually means the request needs a browser-like `User-Agent`; `This token has no access to model ...` with `??` in the model name usually means a UTF-8 encoding bug; otherwise refresh `/models` or check model access. For 401 or missing-auth errors, check whether `YYAPI_IMAGE_API_KEY` exists.
- During calls, debugging, and verification, do not print API keys, Authorization headers, `auth.json` tokens, or complete request bodies. Output only redacted status, HTTP status codes, model IDs, error summaries, and file paths.
