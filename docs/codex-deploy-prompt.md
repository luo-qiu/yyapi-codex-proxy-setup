# Codex deployment prompt for another device

Use this prompt in Codex on another Windows device after replacing the repository URL with the public GitHub repository URL.

```text
请参考这个 GitHub 项目部署 YYAPI Codex 本地过滤代理：
https://github.com/luo-qiu/yyapi-codex-proxy-setup

目标：
1. 将 yyapi_proxy.py 安装到当前 Windows 用户的 .codex 目录，也就是 `$env:USERPROFILE\.codex\yyapi_proxy.py`。不要硬编码其他电脑上的用户目录。
2. 如果这台电脑是笔记本，或用户希望代理跟随 Codex 生命周期，请优先运行 `scripts/install-codex-watchdog.ps1`。
3. lifecycle/watchdog 模式应创建或更新 Windows 任务计划程序任务 `YYAPI Codex Proxy Watchdog`，让 watchdog 在当前用户登录 Windows 时启动。应通过 `wscript.exe` 和 `codex-proxy-watchdog-launcher.vbs` 隐藏启动，避免出现 PowerShell 黑框。
4. watchdog 应在 Codex 运行时启动代理，在 Codex 关闭后关闭由 watchdog 启动的代理。说明：真正睡眠期间 Windows 不会运行普通用户进程；目标是唤醒后 watchdog 能在 Codex 运行时恢复代理。
5. 如果用户明确需要总是自启代理，再运行旧模式 `scripts/install-windows-task.ps1`，创建或更新任务 `YYAPI Codex Proxy`。
6. 启动后验证 http://127.0.0.1:17891/v1/models 是否有响应。401 也算代理有响应。
7. 不要打印 API key、Authorization header、auth.json token 或完整请求体。
8. 如果本机没有 YYAPI_IMAGE_API_KEY，不要让我把密钥发到聊天里；请给我面向新手的 PowerShell 设置教程：
   - 按 Win 键，搜索并打开 Windows PowerShell。
   - 复制下面三行命令并粘贴到 PowerShell：
     ```powershell
     $key = Read-Host "Paste YYAPI key"
     [Environment]::SetEnvironmentVariable("YYAPI_IMAGE_API_KEY", $key, "User")
     $env:YYAPI_IMAGE_API_KEY = $key
     ```
   - 按 Enter。
   - 看到 Paste YYAPI key: 后，把 YYAPI key 粘贴到 PowerShell，不要粘贴到聊天窗口。
   - 再按 Enter，完成后关闭 PowerShell。
9. 如果 PowerShell 提示脚本执行策略限制，请优先给出一次性运行命令：`powershell -ExecutionPolicy Bypass -File .\scripts\install-codex-watchdog.ps1`，不要要求用户永久放宽执行策略。

优先运行仓库里的 scripts/install-codex-watchdog.ps1。
完成后告诉我任务名、watchdog 脚本路径、代理脚本路径、使用的 Python 路径、旧 YYAPI Codex Proxy 任务是禁用/保留/不存在、任务是否已经启动、/v1/models 是否有响应。
```
