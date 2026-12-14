$ErrorActionPreference = "Stop"

Write-Output "~~~ Waiting for side-a to publish its IP"
$deadline = (Get-Date).AddSeconds(540)
$ip = ""
while ((Get-Date) -lt $deadline) {
    try {
        $raw = buildkite-agent meta-data get "probe-a-ip" --default "" 2>$null
    } catch {
        $raw = ""
    }
    if ($raw) {
        $ip = $raw.Trim()
    }
    if ($ip) {
        break
    }
    Start-Sleep -Seconds 5
}
if (-not $ip) {
    throw "side-a never published its IP"
}
Write-Output "side-a IP: $ip"

Write-Output "~~~ Testing reachability"
$ping = Test-Connection -ComputerName $ip -Count 2 -Quiet -ErrorAction SilentlyContinue
Write-Output "ICMP reachable: $ping"

$tcp = Test-NetConnection -ComputerName $ip -Port 9999 -WarningAction SilentlyContinue
Write-Output "TCP 9999 reachable: $($tcp.TcpTestSucceeded)"

if (-not $tcp.TcpTestSucceeded) {
    throw "side-b could not reach side-a over TCP 9999 - cross-VM networking is NOT available between provider: azure agents"
}
Write-Output "cross-VM networking confirmed between azure dynamic agents"
