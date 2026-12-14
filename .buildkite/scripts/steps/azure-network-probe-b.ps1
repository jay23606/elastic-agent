$ErrorActionPreference = "Stop"

Write-Output "~~~ Waiting for side-a to publish its IP"
$deadline = (Get-Date).AddSeconds(540)
$ip = ""
$attempt = 0
while ((Get-Date) -lt $deadline) {
    $attempt++
    $raw = $null
    try {
        $raw = & buildkite-agent meta-data get "probe-a-ip" 2>&1
    } catch {
        $raw = $_.Exception.Message
    }
    $exit = $LASTEXITCODE
    if ($attempt % 4 -eq 1) {
        Write-Output "attempt $attempt : exit=$exit raw=[$raw]"
    }
    if ($exit -eq 0 -and $raw) {
        $ip = ($raw | Out-String).Trim()
        if ($ip) {
            break
        }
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
