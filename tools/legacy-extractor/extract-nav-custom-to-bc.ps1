param(
    [Parameter(Mandatory = $true)]
    [string] $ManifestPath,

    [switch] $WhatIfRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RequiredEnvironmentValue {
    param([string] $Name)

    $value = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "Missing required environment variable '$Name'."
    }

    return $value
}

function ConvertTo-FunctionalPayload {
    param(
        [hashtable] $Row,
        [pscustomobject] $TableConfig,
        [pscustomobject] $Manifest
    )

    $fields = [ordered] @{}
    foreach ($sourceField in $TableConfig.fieldMap.PSObject.Properties.Name) {
        $targetField = $TableConfig.fieldMap.$sourceField
        $fields[$targetField] = $Row[$sourceField]
    }

    $sourcePrimaryKeyValues = foreach ($keyField in $TableConfig.sourcePrimaryKey) {
        $Row[$keyField]
    }

    return [ordered] @{
        sourceSystem = $Manifest.sourceSystem
        sourceCompany = $Manifest.sourceCompany
        sourceTableId = $TableConfig.sourceTableId
        sourcePrimaryKey = ($sourcePrimaryKeyValues -join '|')
        targetTableId = $TableConfig.targetTableId
        targetTableName = $TableConfig.targetTableName
        fields = $fields
    }
}

function Get-AccessToken {
    param(
        [string] $TenantId,
        [string] $ClientId,
        [string] $ClientSecret
    )

    $body = @{
        client_id = $ClientId
        client_secret = $ClientSecret
        grant_type = 'client_credentials'
        scope = 'https://api.businesscentral.dynamics.com/.default'
    }

    $tokenResponse = Invoke-RestMethod -Method Post -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" -Body $body
    return $tokenResponse.access_token
}

function Publish-StagingEntry {
    param(
        [string] $AccessToken,
        [string] $TenantId,
        [string] $Environment,
        [string] $CompanyId,
        [string] $BatchNo,
        [pscustomobject] $Payload
    )

    $uri = "https://api.businesscentral.dynamics.com/v2.0/$TenantId/$Environment/api/bql/legacyMigration/v1.0/companies($CompanyId)/legacyMigrationStagingEntries"
    $body = @{
        batchNo = $BatchNo
        sourceTableId = $Payload.sourceTableId
        sourceTableName = [string] $Payload.sourceTableId
        sourcePrimaryKey = $Payload.sourcePrimaryKey
        targetTableId = $Payload.targetTableId
        targetTableName = $Payload.targetTableName
        payloadTransferText = ($Payload | ConvertTo-Json -Depth 20 -Compress)
    } | ConvertTo-Json -Depth 20

    Invoke-RestMethod -Method Post -Uri $uri -Headers @{ Authorization = "Bearer $AccessToken" } -ContentType 'application/json' -Body $body
}

$manifest = Get-Content -Path $ManifestPath -Raw | ConvertFrom-Json
$tenantId = Get-RequiredEnvironmentValue -Name 'BC_TENANT_ID'
$clientId = Get-RequiredEnvironmentValue -Name 'BC_CLIENT_ID'
$clientSecret = Get-RequiredEnvironmentValue -Name 'BC_CLIENT_SECRET'
$environment = Get-RequiredEnvironmentValue -Name 'BC_ENVIRONMENT'
$companyId = Get-RequiredEnvironmentValue -Name 'BC_COMPANY_ID'
$connectionString = Get-RequiredEnvironmentValue -Name 'NAV_SQL_CONNECTION_STRING'

if (-not $WhatIfRun) {
    $accessToken = Get-AccessToken -TenantId $tenantId -ClientId $clientId -ClientSecret $clientSecret
}

foreach ($table in $manifest.tables) {
    Write-Host "Extracting table $($table.sourceSqlName) for batch $($manifest.batchNo)."

    # Replace this block with Invoke-Sqlcmd, dbatools or a corporate SQL client module.
    # The important part is that each row becomes a hashtable keyed by legacy SQL field name.
    $rows = @()

    foreach ($row in $rows) {
        $payload = ConvertTo-FunctionalPayload -Row $row -TableConfig $table -Manifest $manifest

        if ($WhatIfRun) {
            $payload | ConvertTo-Json -Depth 20 -Compress | Write-Host
        }
        else {
            Publish-StagingEntry -AccessToken $accessToken -TenantId $tenantId -Environment $environment -CompanyId $companyId -BatchNo $manifest.batchNo -Payload $payload
        }
    }
}
