Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$containers = @(
    "smartrecruit-elasticsearch",
    "smartrecruit-mongo",
    "milvus-standalone",
    "milvus-minio",
    "milvus-etcd"
)

foreach ($name in $containers) {
    $exists = docker ps -a --filter "name=^${name}$" --format "{{.Names}}"
    if (@($exists -split "`n" | Where-Object { $_ -eq $name }).Count -gt 0) {
        docker stop $name | Out-Null
    }
}

Write-Host "Local services stopped."
