$ErrorActionPreference = 'Stop'
$login = Invoke-RestMethod -Uri 'http://127.0.0.1:8080/api/login' -Method Post -ContentType 'application/json' -Body '{"account":"demo","password":"Demo12345"}'
$token = $login.access_token

$ws = New-Object System.Net.WebSockets.ClientWebSocket
$ws.ConnectAsync([Uri]'ws://127.0.0.1:8080/ws', [Threading.CancellationToken]::None).Wait(5000) | Out-Null

function Send-Json($obj) {
    $json = $obj | ConvertTo-Json -Depth 6 -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $seg = New-Object System.ArraySegment[byte] -ArgumentList @(,$bytes)
    $ws.SendAsync($seg, [System.Net.WebSockets.WebSocketMessageType]::Text, $true, [Threading.CancellationToken]::None).Wait(5000) | Out-Null
}

function Receive-One {
    $buffer = New-Object byte[] 262144
    $seg = New-Object System.ArraySegment[byte] -ArgumentList @(,$buffer)
    $task = $ws.ReceiveAsync($seg, [Threading.CancellationToken]::None)
    if (-not $task.Wait(8000)) { return '<TIMEOUT>' }
    return [Text.Encoding]::UTF8.GetString($buffer, 0, $task.Result.Count)
}

Send-Json @{ cmd = '1'; data = @{ token = $token; phone = 'demo' } }
Receive-One | Out-Null

Send-Json @{ cmd = '1126'; data = @{ clubId = 100001; roomSoleId = '100001-xiapai-1' } }
Start-Sleep -Milliseconds 400
Write-Output ("TICKET_OK: " + (Receive-One))

Send-Json @{ cmd = '1126'; data = @{ clubId = 100001; roomSoleId = 'no-such-room' } }
Start-Sleep -Milliseconds 400
Write-Output ("TICKET_404: " + (Receive-One))
$ws.Dispose()
