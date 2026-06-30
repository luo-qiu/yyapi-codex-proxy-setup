# YYAPI Codex Proxy Setup

## Project Rules

- Do not commit API keys, Authorization headers, `auth.json`, cookies, or tokens.
- Keep the proxy implementation dependency-free unless a new dependency is explicitly justified.
- Test with `python -m unittest discover -s tests` before publishing changes.
- Validate PowerShell scripts with `[scriptblock]::Create((Get-Content -Raw '<path>'))` before publishing changes.
- Windows scheduled tasks for the proxy should use `pythonw.exe` when available, with `python` or `py` as fallback.
- Lifecycle watchdog scheduled tasks should launch through `wscript.exe` and `codex-proxy-watchdog-launcher.vbs` so no PowerShell console window remains visible.
- The scheduled task principal should use `RunLevel Limited`.
- Use `$env:USERPROFILE` for installed user paths; do not hard-code a specific Windows user directory.

## Repository Purpose

This repository packages a local YYAPI filtering proxy for Codex Desktop, a Windows login startup installer, and a Codex lifecycle watchdog installer.
