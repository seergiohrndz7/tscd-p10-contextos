# P10 - GitHub Actions: crea el repo, lanza 3 ejecuciones y guarda los logs en .\logs
# Requisitos: git y gh (GitHub CLI) con sesion iniciada (gh auth login).
# Uso (desde esta carpeta):  powershell -ExecutionPolicy Bypass -File .\p10_run.ps1
$ErrorActionPreference = "Continue"
Set-Location $PSScriptRoot
$Repo = "tscd-p10-contextos"
New-Item -ItemType Directory -Force logs | Out-Null
Remove-Item logs\*.txt -ErrorAction SilentlyContinue

function Step([string]$Name, [string]$Title, [scriptblock]$Cmd) {
    $f = "logs\$Name.txt"
    Write-Host ""; Write-Host "=== $Title ===" -ForegroundColor Cyan
    ("$ " + $Cmd.ToString().Trim()) | Out-File $f -Encoding utf8
    & $Cmd 2>&1 | ForEach-Object { $l = "$_"; Write-Host $l; $l | Out-File $f -Encoding utf8 -Append }
}
function LastRunId { gh run list --workflow contexts.yml --limit 1 --json databaseId --jq ".[0].databaseId" }
function WaitNewRun([string]$prev) {
    for ($i = 0; $i -lt 30; $i++) { Start-Sleep -Seconds 3; $id = LastRunId; if ($id -and $id -ne $prev) { return $id } }
    return $null
}

Step "01_repo" "Repositorio publico, variable y secreto ficticio" {
    gh auth status
    New-Item -ItemType Directory -Force .github\workflows | Out-Null
    Copy-Item workflow-src\contexts.yml .github\workflows\contexts.yml -Force
    if (-not (Test-Path .git)) { git init -b main }
    git add -A
    git commit -m "P10: workflow de contextos de GitHub Actions"
    gh repo view $Repo *> $null
    if ($LASTEXITCODE -ne 0) { gh repo create $Repo --public --source=. --remote=origin } else { "El repositorio ya existe: se reutiliza" }
    gh variable set PRACTICE_LABEL --body "P10-TSCD"
    "secreto-ficticio-p10" | gh secret set DEMO_SECRET
    gh variable list
    gh secret list
}

$prev0 = LastRunId
Step "02_push" "Ejecucion 1: evento push" {
    git push -u origin main
}
$id1 = WaitNewRun $prev0
Step "03_run1_watch" "Esperando ejecucion 1 ($id1)" { gh run watch $id1 --exit-status }
Step "04_run1_log" "Log de la ejecucion 1 (push)" { gh run view $id1 --log }

Step "05_dispatch2" "Ejecucion 2: manual, staging + verbose" {
    gh workflow run contexts.yml -f environment=staging -f verbose=true -f message="hola; echo INYECCION `$(whoami)"
}
$id2 = WaitNewRun $id1
Step "06_run2_watch" "Esperando ejecucion 2 ($id2)" { gh run watch $id2 --exit-status }
Step "07_run2_log" "Log de la ejecucion 2 (staging, verbose)" { gh run view $id2 --log }

Step "08_dispatch3" "Ejecucion 3: manual, prod (dry-run)" {
    gh workflow run contexts.yml -f environment=prod -f verbose=false -f message="despliegue de prueba"
}
$id3 = WaitNewRun $id2
Step "09_run3_watch" "Esperando ejecucion 3 ($id3)" { gh run watch $id3 --exit-status }
Step "10_run3_log" "Log de la ejecucion 3 (prod, dry-run)" { gh run view $id3 --log }

Step "11_runs" "Resumen de ejecuciones" {
    gh run list --workflow contexts.yml --limit 10
    "--- jobs de la ejecucion 1 ---"
    gh run view $id1 --json jobs --jq ".jobs[] | [.name, .conclusion] | @tsv"
}

Step "12_cleanup" "Limpieza: se borran el secreto y la variable" {
    gh secret delete DEMO_SECRET
    gh variable delete PRACTICE_LABEL
    "--- secretos ---"; gh secret list
    "--- variables ---"; gh variable list
}
Write-Host ""; Write-Host "Terminado. Logs en .\logs" -ForegroundColor Green
Get-ChildItem -Recurse -File . | Where-Object { $_.FullName -notmatch "\\.git\\" } | Select-Object @{n="Ruta";e={$_.FullName.Substring($PWD.Path.Length+1)}}, Length
