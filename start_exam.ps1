[CmdletBinding()]
param(
    [string]$WorkDirectory = $PSScriptRoot,
    [string]$Server = $env:ADMISSION_SQL_SERVER,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'

function Find-SqlServer {
    param([string]$Preferred)

    if ($Preferred) {
        $instances = @($Preferred)
    } else {
        $registered = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL' -ErrorAction SilentlyContinue
        $instances = @('.', '.\SQLEXPRESS') + @($registered.Property | Where-Object { $_ -ne 'MSSQLSERVER' } | ForEach-Object { ".\$_" })
    }

    foreach ($candidate in ($instances | Select-Object -Unique)) {
        # Windows PowerShell 5.1 can wrap pipeline values in PSObject.
        $instance = $candidate.ToString()
        $builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
        $builder['Data Source'] = $instance
        $builder['Initial Catalog'] = 'master'
        $builder['Integrated Security'] = $true
        $builder['TrustServerCertificate'] = $true
        $builder['Connect Timeout'] = 3
        $connection = $null
        try {
            $connection = New-Object System.Data.SqlClient.SqlConnection $builder.ConnectionString
            $connection.Open()
            return $instance
        } catch {
            Write-Verbose $_.Exception.Message
        } finally {
            if ($connection) { $connection.Dispose() }
        }
    }
}

function Find-Ssms22 {
    $locator = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path -LiteralPath $locator) {
        $found = & $locator -products Microsoft.VisualStudio.Product.SSMS -version '[22.0,23.0)' -latest -property installationPath
        if ($found) { return $found }
    }
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (!$base) { continue }
        $folder = Join-Path $base 'Microsoft SQL Server Management Studio 22'
        if (Test-Path -LiteralPath (Join-Path $folder 'Release\Common7\IDE\Ssms.exe')) { return $folder }
    }
}

function Start-MicrosoftInstaller {
    param([string]$Url, [string]$Name)
    $cache = Join-Path $env:LOCALAPPDATA 'ExamAdmission\Installers'
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    $path = Join-Path $cache $Name
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Write-Host "Скачиваю $Name с сайта Microsoft..."
    Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $path
    $signature = Get-AuthenticodeSignature -LiteralPath $path
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch '(^|,\s*)O=Microsoft Corporation(,|$)') {
        throw "Подпись Microsoft для $Name не подтверждена."
    }
    $process = Start-Process -FilePath $path -Wait -PassThru
    if ($process.ExitCode -notin 0, 1641, 3010) { throw "$Name завершился с кодом $($process.ExitCode)." }
}

try {
    $work = (Resolve-Path -LiteralPath $WorkDirectory).Path
    $instance = $null
    if (!$CheckOnly) {
        $project = @(Get-ChildItem -LiteralPath (Join-Path $work 'wpf\src\SportApp') -Filter '*.csproj' -File)
        if ($project.Count -ne 1) { throw 'В папке wpf\src\SportApp должен быть один WPF-проект.' }
        $selection = Join-Path $env:LOCALAPPDATA ('ExamAdmission\' + $project[0].BaseName)
        $selectionFile = Join-Path $selection 'server.txt'
        if (!$Server -and (Test-Path -LiteralPath $selectionFile -PathType Leaf)) {
            $saved = [IO.File]::ReadAllText($selectionFile).Trim()
            if ($saved) { $instance = Find-SqlServer $saved }
        }
    }
    if (!$instance) { $instance = Find-SqlServer $Server }
    $ssms = Find-Ssms22

    if ($CheckOnly) {
        Write-Host "SQL Server: $(if ($instance) { $instance } else { 'подключение отсутствует' })"
        Write-Host "SSMS 22: $(if ($ssms) { $ssms } else { 'не найден' })"
        if ($instance -and $ssms) { exit 0 }
        exit 1
    }

    if (!$instance) {
        $registered = Get-Item -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Microsoft SQL Server\Instance Names\SQL' -ErrorAction SilentlyContinue
        if (!$Server -and $registered.Property) {
            $stopped = @(Get-Service -Name 'MSSQLSERVER','MSSQL$*' -ErrorAction SilentlyContinue |
                Where-Object { $_.Status -eq 'Stopped' })
            if ($stopped.Count -eq 1) {
                $name = $stopped[0].Name
                if ((Read-Host "Служба $name остановлена. Запустить её? [y/N]") -match '^[yYдД]$') {
                    try {
                        Start-Service -Name $name
                    } catch {
                        if ($name -notmatch '^(MSSQLSERVER|MSSQL\$[A-Za-z0-9_]+)$') { throw }
                        $command = "Start-Service -Name '$name' -ErrorAction Stop"
                        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
                        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList "-NoProfile -EncodedCommand $encoded" -Wait
                    }
                    $instance = Find-SqlServer ''
                }
            }
        }
        if (!$instance -and ($Server -or $registered.Property)) {
            throw 'SQL Server найден или задан явно, но подключение не удалось. Проверьте запуск службы и права своего пользователя Windows. Можно указать имя работающего экземпляра через -Server.'
        }
        if (!$instance) {
            Write-Host 'Установщик SQL Server 2025 Standard Developer откроется в отдельном окне. Выберите Basic, чтобы установить локальный сервер.'
            Start-MicrosoftInstaller 'https://go.microsoft.com/fwlink/?linkid=2344626' 'SQL2025-SSEI-StdDev.exe'
            $instance = Find-SqlServer ''
            if (!$instance) { throw 'Подключение пока недоступно. Завершите установку SQL Server и повторно запустите start_exam.cmd.' }
        }
    }

    if (!$ssms) {
        Write-Host 'В открывшемся Visual Studio Installer установите SQL Server Management Studio 22.'
        Start-MicrosoftInstaller 'https://aka.ms/ssms/22/release/vs_SSMS.exe' 'vs_SSMS.exe'
        if (!(Find-Ssms22)) { throw 'Завершите установку SSMS 22 и повторно запустите start_exam.cmd.' }
    }

    $exe = Join-Path $work ('wpf\publish\' + $project[0].BaseName + '.exe')
    $env:ADMISSION_SQL_SERVER = $instance
    New-Item -ItemType Directory -Path $selection -Force | Out-Null
    [IO.File]::WriteAllText($selectionFile, $instance)
    Write-Host "SQL Server: [$instance]. Для ExamShop.sql введите имя без скобок в SSMS и выберите проверку подлинности Windows."
    if (Test-Path -LiteralPath $exe -PathType Leaf) {
        Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
        exit 0
    }

    $dotnet = Get-Command dotnet.exe -ErrorAction SilentlyContinue
    if (!$dotnet -or !((& $dotnet.Source --list-sdks) -match '^10\.0\.')) {
        Start-MicrosoftInstaller 'https://builds.dotnet.microsoft.com/dotnet/Sdk/10.0.404/dotnet-sdk-10.0.404-win-x64.exe' 'dotnet-sdk-10.0.404-win-x64.exe'
        $dotnet = Get-Command dotnet.exe -ErrorAction SilentlyContinue
        if (!$dotnet) { $dotnet = Get-Item -LiteralPath (Join-Path $env:ProgramFiles 'dotnet\dotnet.exe') }
    }
    $dotnetPath = if ($dotnet -is [IO.FileInfo]) { $dotnet.FullName } else { $dotnet.Source }
    if (!((& $dotnetPath --list-sdks) -match '^10\.0\.')) { throw 'SDK .NET 10 недоступен. Проверьте установку и повторите запуск.' }
    Push-Location -LiteralPath $work
    try {
        & $dotnetPath run --project $project[0].FullName
    } finally {
        Pop-Location
    }
    exit $LASTEXITCODE
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
