# Husky MCP bridge helper.
# Dot-source this file, start the engine with -Mcp, then talk to it over the raw TCP bridge.
#   . tools\husky\spartan-mcp.ps1
#   $p = Start-HuskyEngine -Port 47777
#   $c = Connect-HuskyBridge -Port 47777
#   Send-HuskyCommand "ping request_id=1"
#   Send-HuskyCommand "world_load path=$(ConvertTo-HuskyArg 'D:/Game Dev/husky/worlds/husky_harbor.world') request_id=2"
#   Stop-HuskyEngine -Process $p
# Protocol: one request per line, one JSON response per line. See docs/mcp.md.

$script:huskyExe = Join-Path $PSScriptRoot "..\..\binaries\spartan_d3d12_development.exe"
$script:huskyWd  = Join-Path $PSScriptRoot "..\..\binaries"

function Start-HuskyEngine {
    param(
        [int]$Port = 47777,
        [switch]$Visible,
        [string]$World = ""
    )
    if (-not (Test-Path $script:huskyExe)) { throw "Engine executable not found: $($script:huskyExe). Build it first (see game-docs/07-code-architecture.md)." }
    $args = @("--mcp-control", "--mcp-port=$Port", "--no-steam")
    if (-not $Visible) { $args += "--mcp-hidden" }
    if ($World -ne "") { $args += @("--world", $World) }
    return Start-Process -FilePath $script:huskyExe -ArgumentList $args -WorkingDirectory $script:huskyWd -PassThru
}

function Stop-HuskyEngine {
    param([Parameter(Mandatory = $true)]$Process)
    if ($Process -and -not $Process.HasExited) { Stop-Process -Id $Process.Id -Force -ErrorAction SilentlyContinue }
}

function Connect-HuskyBridge {
    param(
        [int]$Port = 47777,
        [int]$TimeoutSec = 60
    )
    for ($i = 0; $i -lt $TimeoutSec; $i++) {
        Start-Sleep -Milliseconds 1000
        try {
            $client = New-Object Net.Sockets.TcpClient("127.0.0.1", $Port)
            $stream = $client.GetStream()
            $script:huskyWriter = New-Object IO.StreamWriter($stream)
            $script:huskyWriter.AutoFlush = $true
            $script:huskyReader = New-Object IO.StreamReader($stream)
            return $client
        } catch { }
    }
    return $null
}

function Send-HuskyCommand {
    param([Parameter(Mandatory = $true)][string]$Line)
    $script:huskyWriter.WriteLine($Line)
    return $script:huskyReader.ReadLine()
}

function ConvertTo-HuskyArg {
    param([Parameter(Mandatory = $true)][string]$Value)
    return [uri]::EscapeDataString($Value)
}

function Wait-HuskyWorldLoaded {
    param([int]$TimeoutSec = 90)
    $status = ""
    for ($i = 0; $i -lt $TimeoutSec; $i++) {
        Start-Sleep -Milliseconds 1000
        $status = Send-HuskyCommand "engine_status request_id=90"
        if ($status -match '"loading":false' -and $status -match '"world_path":"[^"]+"' -and $status -match '"world_io":"idle"') { break }
    }
    return $status
}
