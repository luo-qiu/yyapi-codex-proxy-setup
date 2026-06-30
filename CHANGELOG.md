# Changelog

## 0.2.0 - 2026-06-30

- Added lifecycle mode for laptops and other devices where the YYAPI proxy should run only while Codex is running.
- Added `scripts/codex-proxy-watchdog.ps1`, which watches for Codex processes, starts the proxy when Codex is present, and stops the proxy process it started when Codex exits.
- Added `scripts/install-codex-watchdog.ps1`, which installs the watchdog as the `YYAPI Codex Proxy Watchdog` scheduled task and disables the older always-on `YYAPI Codex Proxy` task when it exists.
- Documented that Windows sleep suspends normal user processes; lifecycle mode restores the proxy after wake when Codex is running.
- Kept all install paths based on `$env:USERPROFILE` so the setup works across Windows user accounts.

## 0.1.0 - 2026-06-30

- Added the local YYAPI filtering proxy for Codex Desktop.
- Added a Windows login startup installer for always-on proxy mode.
- Added reusable Codex deployment prompts and YYAPI image generation direct-connection rules.
