$ErrorActionPreference = "Stop"

Write-Output "~~~ Opening firewall for the probe"
netsh advfirewall firewall add rule name="probe-icmp" protocol=icmpv4 dir=in action=allow | Out-Null
netsh advfirewall firewall add rule name="probe-tcp-9999" protocol=TCP dir=in localport=9999 action=allow | Out-Null

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.InterfaceAlias -notlike "*Loopback*" -and $_.IPAddress -notlike "169.254.*" } |
    Select-Object -First 1).IPAddress
Write-Output "side-a private IP: $ip"
buildkite-agent meta-data set "probe-a-ip" "$ip"

Write-Output "~~~ Listening on 9999, waiting up to 180s for side-b"
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, 9999)
$listener.Start()
$deadline = (Get-Date).AddSeconds(180)
$accepted = $false
while ((Get-Date) -lt $deadline) {
    if ($listener.Pending()) {
        $client = $listener.AcceptTcpClient()
        $client.Close()
        Write-Output "accepted a connection from side-b"
        $accepted = $true
        break
    }
    Start-Sleep -Seconds 2
}
$listener.Stop()

if (-not $accepted) {
    Write-Output "no connection arrived within the wait window"
}
