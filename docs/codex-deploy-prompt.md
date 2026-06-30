# Codex deployment prompt for another device

Use this prompt in Codex on another Windows device after replacing the repository URL with the public GitHub repository URL.

```text
请参考这个 GitHub 项目部署 YYAPI Codex 本地过滤代理：
https://github.com/luo-qiu/yyapi-codex-proxy-setup

目标：
1. 将 yyapi_proxy.py 安装到当前 Windows 用户的 .codex 目录，也就是 `$env:USERPROFILE\.codex\yyapi_proxy.py`。不要硬编码其他电脑上的用户目录。
2. 创建或更新 Windows 任务计划程序任务 YYAPI Codex Proxy。
3. 任务在当前用户登录 Windows 时启动。
4. 启动后验证 http://127.0.0.1:17891/v1/models 是否有响应。
5. 不要打印 API key、Authorization header、auth.json token 或完整请求体。
6. 如果本机没有 YYAPI_IMAGE_API_KEY，不要让我把密钥发到聊天里；请给我面向新手的 PowerShell 设置教程：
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
7. 如果 PowerShell 提示脚本执行策略限制，请给出一次性运行命令：`powershell -ExecutionPolicy Bypass -File .\scripts\install-windows-task.ps1`，不要要求用户永久放宽执行策略。

优先运行仓库里的 scripts/install-windows-task.ps1。
完成后告诉我任务名、使用的 Python 路径、任务是否已经启动、/v1/models 是否有响应。
```
