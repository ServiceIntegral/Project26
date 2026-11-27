param(
    [int]$Port = 8080,
    [string]$Directory = $PSScriptRoot
)

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $Port)
$listener.Start()
Write-Host "PRECISION_WORKSHOP_SERVER_RUNNING on http://localhost:$Port"
Write-Host "Serving files from $Directory"

$mimeMap = @{
    ".html" = "text/html; charset=utf-8"
    ".htm"  = "text/html; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".png"  = "image/png"
    ".jpg"  = "image/jpeg"
    ".jpeg" = "image/jpeg"
    ".svg"  = "image/svg+xml"
    ".ico"  = "image/x-icon"
}

try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $requestLine = $reader.ReadLine()
        
        if ([string]::IsNullOrWhiteSpace($requestLine)) {
            $client.Close()
            continue
        }
        
        $tokens = $requestLine.Split(' ')
        if ($tokens.Length -lt 2) {
            $client.Close()
            continue
        }
        
        $method = $tokens[0]
        $rawUrl = $tokens[1]
        $cleanPath = $rawUrl.Split('?')[0]
        if ($cleanPath -eq "/" -or $cleanPath -eq "") {
            $cleanPath = "/index.html"
        } elseif ($cleanPath -eq "/admin" -or $cleanPath -eq "/admin/") {
            $cleanPath = "/admin.html"
        }
        
        $localRelative = $cleanPath.TrimStart('/').Replace('/', [System.IO.Path]::DirectorySeparatorChar)
        $filePath = [System.IO.Path]::Combine($Directory, $localRelative)
        
        if (Test-Path -Path $filePath -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            $ext = [System.IO.Path]::GetExtension($filePath).ToLower()
            $contentType = if ($mimeMap.ContainsKey($ext)) { $mimeMap[$ext] } else { "application/octet-stream" }
            $header = "HTTP/1.1 200 OK`r`nContent-Type: $contentType`r`nContent-Length: $($bytes.Length)`r`nAccess-Control-Allow-Origin: *`r`nConnection: close`r`n`r`n"
            $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
            $stream.Write($headerBytes, 0, $headerBytes.Length)
            $stream.Write($bytes, 0, $bytes.Length)
        } else {
            $notFound = "<html><body style='font-family: sans-serif; text-align: center; padding: 50px;'><h1>404 Not Found</h1><p><a href='/'>Ir a App de Cliente</a> | <a href='/admin.html'>Ir a Back Office Taller</a></p></body></html>"
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($notFound)
            $header = "HTTP/1.1 404 Not Found`r`nContent-Type: text/html`r`nContent-Length: $($bytes.Length)`r`nConnection: close`r`n`r`n"
            $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
            $stream.Write($headerBytes, 0, $headerBytes.Length)
            $stream.Write($bytes, 0, $bytes.Length)
        }
        
        $stream.Flush()
        $client.Close()
    }
} finally {
    $listener.Stop()
}
