Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Test-ContainerExists {
    param([string]$Name)
    $result = docker ps -a --filter "name=^${Name}$" --format "{{.Names}}"
    return @($result -split "`n" | Where-Object { $_ -eq $Name }).Count -gt 0
}

function Test-ContainerRunning {
    param([string]$Name)
    $result = docker ps --filter "name=^${Name}$" --format "{{.Names}}"
    return @($result -split "`n" | Where-Object { $_ -eq $Name }).Count -gt 0
}

function Wait-Port {
    param(
        [string]$Host,
        [int]$Port,
        [int]$TimeoutSeconds = 120
    )

    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $ok = Test-NetConnection -ComputerName $Host -Port $Port -WarningAction SilentlyContinue
        if ($ok.TcpTestSucceeded) {
            return
        }
        Start-Sleep -Seconds 2
    }

    throw "Port ${Host}:${Port} did not become ready within ${TimeoutSeconds}s."
}

function Test-PortOpen {
    param(
        [string]$Host,
        [int]$Port
    )

    $result = Test-NetConnection -ComputerName $Host -Port $Port -WarningAction SilentlyContinue
    return [bool]$result.TcpTestSucceeded
}

docker version | Out-Null

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectRoot = Split-Path -Parent $scriptRoot
$milvusRoot = Join-Path $projectRoot ".docker\milvus"
$milvusScript = Join-Path $milvusRoot "standalone.bat"

New-Item -ItemType Directory -Force -Path $milvusRoot | Out-Null

if (-not (Test-PortOpen -Host "localhost" -Port 19530)) {
    if (-not (Test-Path $milvusScript)) {
        Invoke-WebRequest "https://raw.githubusercontent.com/milvus-io/milvus/refs/heads/master/scripts/standalone_embed.bat" -OutFile $milvusScript
    }

    if (-not (Test-ContainerRunning "milvus-standalone")) {
        Push-Location $milvusRoot
        try {
            & $milvusScript start
        }
        finally {
            Pop-Location
        }
    }
}

if (-not (Test-PortOpen -Host "localhost" -Port 27017)) {
    if (Test-ContainerExists "smartrecruit-mongodb") {
        if (-not (Test-ContainerRunning "smartrecruit-mongodb")) {
            docker start smartrecruit-mongodb | Out-Null
        }
    } elseif (Test-ContainerExists "smartrecruit-mongo") {
        if (-not (Test-ContainerRunning "smartrecruit-mongo")) {
            docker start smartrecruit-mongo | Out-Null
        }
    } else {
    docker run -d `
        --name smartrecruit-mongodb `
        -p 27017:27017 `
        -e MONGO_INITDB_ROOT_USERNAME=admin `
        -e MONGO_INITDB_ROOT_PASSWORD=123456 `
        mongo:7 | Out-Null
    }
}

if (Test-ContainerExists "smartrecruit-elasticsearch") {
    if (-not (Test-ContainerRunning "smartrecruit-elasticsearch")) {
        docker start smartrecruit-elasticsearch | Out-Null
    }
} elseif (-not (Test-PortOpen -Host "localhost" -Port 9200)) {
    docker run -d `
        --name smartrecruit-elasticsearch `
        -p 9200:9200 `
        -e discovery.type=single-node `
        -e xpack.security.enabled=false `
        -e ES_JAVA_OPTS=-Xms512m -Xmx512m `
        docker.elastic.co/elasticsearch/elasticsearch:8.14.0 | Out-Null
}

Write-Host "Waiting for Milvus, MongoDB, and Elasticsearch..."
Wait-Port -Host "localhost" -Port 19530 -TimeoutSeconds 180
Wait-Port -Host "localhost" -Port 27017 -TimeoutSeconds 120
Wait-Port -Host "localhost" -Port 9200 -TimeoutSeconds 180

Write-Host "All local services are ready."
