param(
    [string]$ConfigPath = "$env:USERPROFILE\.gemini\config\mcp_config.json",
    [string]$NodeCommand = "node",
    [string]$QuartusRoot = $env:QUARTUS91_ROOT,
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PackageRoot = Resolve-Path (Join-Path $ScriptDir "..")
$ServerPath = Resolve-Path (Join-Path $PackageRoot "src\server.js")

function Resolve-Quartus91Root {
    param([string]$PathValue)

    if ([string]::IsNullOrWhiteSpace($PathValue)) {
        $defaultSibling = Join-Path $PackageRoot "..\quartus"
        if (Test-Path $defaultSibling) {
            $PathValue = $defaultSibling
        }
    }

    if ([string]::IsNullOrWhiteSpace($PathValue)) {
        throw "Quartus II 9.1 root was not found. Pass -QuartusRoot 'C:\path\to\quartus' or set QUARTUS91_ROOT."
    }

    $resolved = Resolve-Path $PathValue
    $root = $resolved.Path
    $quartusSh = Join-Path $root "bin\quartus_sh.exe"
    $quartusSh64 = Join-Path $root "bin64\quartus_sh.exe"
    if ((Test-Path $quartusSh) -or (Test-Path $quartusSh64)) {
        return $root
    }

    $childRoot = Join-Path $root "quartus"
    $childQuartusSh = Join-Path $childRoot "bin\quartus_sh.exe"
    $childQuartusSh64 = Join-Path $childRoot "bin64\quartus_sh.exe"
    if ((Test-Path $childQuartusSh) -or (Test-Path $childQuartusSh64)) {
        return (Resolve-Path $childRoot).Path
    }

    throw "Could not find quartus_sh.exe under '$root'. Pass the Quartus 9.1 'quartus' directory or its parent install directory."
}

$ResolvedQuartusRoot = Resolve-Quartus91Root $QuartusRoot

$configDir = Split-Path -Parent $ConfigPath
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir | Out-Null
}

if (-not (Test-Path $ConfigPath)) {
    # Initialize empty JSON object if file doesn't exist
    "{}" | Set-Content -Path $ConfigPath -Encoding UTF8
}

$rawContent = [string](Get-Content -Raw -Path $ConfigPath)
if ([string]::IsNullOrWhiteSpace($rawContent)) {
    $rawContent = "{}"
}

$config = $rawContent | ConvertFrom-Json

# Initialize mcpServers if not present
if ($null -eq $config.mcpServers) {
    $config | Add-Member -MemberType NoteProperty -Name "mcpServers" -Value (New-Object PSObject)
}

$mcpServers = $config.mcpServers

# Check if quartus91 server is already configured
if ($null -ne $mcpServers.quartus91) {
    if (-not $Force) {
        Write-Host "Antigravity MCP server 'quartus91' already exists in $ConfigPath"
        Write-Host "Run again with -Force to replace the existing configuration."
        exit 0
    }
}

# Create backup
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupPath = "$ConfigPath.bak.quartus91-$timestamp"
Copy-Item -Path $ConfigPath -Destination $backupPath

# Construct new server configuration
$serverConfig = [ordered]@{
    "command" = $NodeCommand
    "args"    = @($ServerPath.Path)
    "env"     = @{
        "QUARTUS91_ROOT" = $ResolvedQuartusRoot
    }
}

# Update or Add the quartus91 config
if ($null -eq $mcpServers.quartus91) {
    $mcpServers | Add-Member -MemberType NoteProperty -Name "quartus91" -Value $serverConfig
} else {
    $mcpServers.quartus91 = $serverConfig
}

# Convert back to JSON and write
$jsonConfig = ConvertTo-Json -InputObject $config -Depth 100
$jsonConfig | Set-Content -Path $ConfigPath -Encoding UTF8

Write-Host "Added Antigravity MCP server 'quartus91' to $ConfigPath"
Write-Host "Quartus root: $ResolvedQuartusRoot"
Write-Host "Backup created: $backupPath"
Write-Host "Restart Antigravity for the new MCP server to be loaded."
