# YYAPI Codex Proxy Setup

## Project Rules

- Do not commit API keys, Authorization headers, `auth.json`, cookies, or tokens.
- Keep the proxy implementation dependency-free unless a new dependency is explicitly justified.
- Test with `python -m unittest discover -s tests` before publishing changes.
- Windows scheduled tasks for the proxy should use `pythonw.exe` when available, with `python` or `py` as fallback.
- The scheduled task principal should use `RunLevel Limited`.

## Repository Purpose

This repository packages a local YYAPI filtering proxy for Codex Desktop and a reusable Windows login startup installer.
