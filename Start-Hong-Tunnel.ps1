param(
    [string]$SshUser = '',
    [ValidateRange(1, 65535)]
    [int]$WindowsProxyPort = 7897,
    [ValidateRange(1024, 65535)]
    [int]$HongProxyPort = 17897,
    [string]$IdentityFile = (Join-Path $env:USERPROFILE '.ssh\laptop_to_hong')
)

$ErrorActionPreference = 'Stop'
$SshHost = '100.124.146.12'
$SshPort = 22

$SshCommand = Get-Command ssh.exe -CommandType Application -ErrorAction SilentlyContinue
if (-not $SshCommand) {
    Write-Host '[ERROR] ssh.exe was not found. Enable the Windows OpenSSH Client.' -ForegroundColor Red
    exit 1
}

if (-not (Test-Path -LiteralPath $IdentityFile -PathType Leaf)) {
    Write-Host "[ERROR] SSH private key not found: $IdentityFile" -ForegroundColor Red
    exit 1
}

if ([string]::IsNullOrWhiteSpace($SshUser)) {
    $SshUser = (Read-Host 'SSH username on hong').Trim()
}
if ($SshUser -notmatch '^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$') {
    Write-Host '[ERROR] Enter the Linux SSH username for hong.' -ForegroundColor Red
    exit 1
}

$ProxyUrl = "http://127.0.0.1:$HongProxyPort"
$Forward = "127.0.0.1:${HongProxyPort}:127.0.0.1:${WindowsProxyPort}"

# Use single quotes in the remote command so Windows PowerShell 5.1 can pass it as one argument.
$RemoteCommand = @'
export http_proxy=PROXY_URL https_proxy=PROXY_URL HTTP_PROXY=PROXY_URL HTTPS_PROXY=PROXY_URL;
printf '%s\n' '[OK] SSH connected. Checking the proxy from hong...';
if ! command -v curl >/dev/null 2>&1; then
    printf '%s\n' '[WARN] curl is unavailable on hong. Proxy traffic could not be verified.';
elif curl -q --proxy PROXY_URL --noproxy '' --connect-timeout 5 --max-time 15 --fail --silent --show-error --output /dev/null https://example.com/; then
    printf '%s\n' '[OK] Proxy check passed. hong reached https://example.com/ through Windows.';
else
    printf '%s\n' '[WARN] Proxy check failed. Check the Windows HTTP proxy app and port shown above.';
fi;
printf '%s\n' 'Proxy variables are set for this shell. Keep it open to keep the tunnel running. Type exit to close it.';
exec /bin/sh -i
'@
$RemoteCommand = ($RemoteCommand.Replace('PROXY_URL', $ProxyUrl) -split '\r?\n') -join ' '

Write-Host "Connecting to ${SshUser}@${SshHost}:${SshPort} over Tailscale..."
Write-Host "Forwarding hong 127.0.0.1:${HongProxyPort} -> Windows 127.0.0.1:${WindowsProxyPort}"

$SshArguments = @(
    '-tt'
    '-p', $SshPort
    '-l', $SshUser
    '-i', $IdentityFile
    '-o', 'IdentitiesOnly=yes'
    '-o', 'ExitOnForwardFailure=yes'
    '-o', 'ConnectTimeout=10'
    '-o', 'ServerAliveInterval=30'
    '-o', 'ServerAliveCountMax=3'
    '-R', $Forward
    $SshHost
    $RemoteCommand
)
& $SshCommand.Source @SshArguments
$ExitCode = $LASTEXITCODE
if ($ExitCode -eq 255) {
    Write-Host '[ERROR] SSH connection or reverse forwarding failed, or the connection was lost. See the SSH message above.' -ForegroundColor Red
}
exit $ExitCode
