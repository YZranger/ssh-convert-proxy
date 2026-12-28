# hong 通过 Windows 使用代理

在 Windows 上启动 SSH 反向隧道后，hong 上的程序可以通过 `http://127.0.0.1:17897` 使用 Windows 上的 HTTP 或混合代理。SSH 通过 Tailscale 连接 `100.124.146.12:22`，隧道默认转发到 Windows 的 `127.0.0.1:7897`。

## 使用方法

1. 确保 Windows 和 hong 的 Tailscale 已连接，Windows 能通过 SSH 访问 hong。Windows 需要启用 OpenSSH 客户端，hong 的 SSH 服务需要允许反向 TCP 转发。
2. 启动 Windows 的代理应用，确认它的 **HTTP 或混合代理端口**是 `7897`。将已有的 SSH 私钥放在 `%USERPROFILE%\.ssh\laptop_to_hong`，或用 `-IdentityFile` 指定实际路径。
3. 将两个启动脚本放在同一目录，双击 `Start-Hong-Tunnel.bat`，输入你在 hong 上的 SSH 用户名。首次连接时，核对 hong 的 SSH 主机指纹后再确认。
4. 看到 `[OK] SSH connected` 表示 SSH 已登录。看到 `[OK] Proxy check passed` 表示 hong 上的 `curl` 已通过隧道和 Windows 代理成功访问 `https://example.com/`。如果出现 `[WARN]`，可以根据提示检查 hong 上的 `curl`、Windows 代理或该网址的访问情况。
5. 在脚本打开的 hong 终端里直接运行支持 `http_proxy` 和 `https_proxy` 的命令。保持此窗口打开以维持隧道，输入 `exit` 可关闭。

如果要在 hong 的另一个 SSH 会话里使用同一隧道，请保持启动窗口打开，并在另一个会话里运行：

```sh
export http_proxy=http://127.0.0.1:17897 https_proxy=http://127.0.0.1:17897
export HTTP_PROXY="$http_proxy" HTTPS_PROXY="$https_proxy"
curl -fI https://example.com/
```

## 修改 Windows 代理端口

例如本机代理改成了 `7890`，可以在脚本目录打开 PowerShell 并运行：

```powershell
.\Start-Hong-Tunnel.bat -WindowsProxyPort 7890
```

如果以后都用 `7890`，把 `Start-Hong-Tunnel.ps1` 开头的 `$WindowsProxyPort = 7897` 改成 `$WindowsProxyPort = 7890`，之后照常双击。hong 上的代理地址仍是 `http://127.0.0.1:17897`。如果 hong 的 `17897` 已被占用，可以用 `-HongProxyPort 17898` 启动，并在其他 SSH 会话中同步修改代理地址。

也可以用 `-SshUser` 指定登录用户名，或修改脚本开头的 `$SshUser` 默认值来跳过输入提示。
