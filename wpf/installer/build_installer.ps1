$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$compiler = 'D:\apps\Inno Setup 7\ISCC.exe'
if (-not (Test-Path -LiteralPath $compiler -PathType Leaf)) {
    throw "Inno Setup compiler not found: $compiler"
}

$project = Join-Path $root 'src\SportApp\SportApp.csproj'
$output = Join-Path $root 'publish\app'
dotnet publish $project -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o $output
if ($LASTEXITCODE -ne 0) { throw 'dotnet publish failed' }

& $compiler (Join-Path $PSScriptRoot 'SportApp.iss')
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compilation failed' }
