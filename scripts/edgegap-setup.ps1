<#
Creates (or reuses) and starts an Edgegap matchmaker and server browser through API v3,
then prints the URL + token to paste into the SDK samples (BaseUrl / AuthToken).

  $env:EDGEGAP_API_TOKEN = "token <your API token>"   # Edgegap dashboard > Account > API tokens
  ./scripts/edgegap-setup.ps1 -Name my-game -App my-game-server -AppVersion 20261216-1200

Parameters (env fallback): -Name (EDGEGAP_NAME, default sdk-samples), -App (EDGEGAP_APP),
-AppVersion (EDGEGAP_APP_VERSION), -Only matchmaker|server-browser, -Delete (removes both instances).
Free tier instances run 3 h; re-run the script to start them again.
URL and tokens are printed only, never written to tracked files.
#>
param(
  [string]$Name = $(if ($env:EDGEGAP_NAME) { $env:EDGEGAP_NAME } else { 'sdk-samples' }),
  [string]$App = $(if ($env:EDGEGAP_APP) { $env:EDGEGAP_APP } else { 'my-game-server' }),
  [string]$AppVersion = $(if ($env:EDGEGAP_APP_VERSION) { $env:EDGEGAP_APP_VERSION } else { 'my-version' }),
  [ValidateSet('both', 'matchmaker', 'server-browser')][string]$Only = 'both',
  [switch]$Delete
)
$ErrorActionPreference = 'Stop'
if (-not $env:EDGEGAP_API_TOKEN) { throw 'Set EDGEGAP_API_TOKEN (value starts with "token ").' }
$auth = $env:EDGEGAP_API_TOKEN
if ($auth -notmatch '^(token|Bearer) ') { $auth = "token $auth" }
$h = @{ Authorization = $auth }
$base = 'https://api.edgegap.com/v3/managed-services'
$cfg = Join-Path $PSScriptRoot 'configs'

function Api($method, $url, $body) {
  $p = @{ Method = $method; Uri = $url; Headers = $h; ContentType = 'application/json' }
  if ($body) { $p.Body = $body }
  try { Invoke-RestMethod @p } catch {
    $msg = $_.ErrorDetails.Message
    if (-not $msg -and $_.Exception.Response) { $msg = (New-Object IO.StreamReader($_.Exception.Response.GetResponseStream())).ReadToEnd() }
    throw "$method $url -> $msg"
  }
}

function Ensure($kind, $version, $file) {
  $name = "$Name"
  $list = (Api GET "$base/$kind/instances?limit=100").data
  $inst = $list | Where-Object { $_.name -eq $name } | Select-Object -First 1
  if ($Delete) {
    if ($inst) {
      if ($inst.status -ne 'stopped') {
        Api POST "$base/$kind/instances/$($inst.id)/stop" | Out-Null
        for ($i = 0; $i -lt 60 -and (Api GET "$base/$kind/instances/$($inst.id)").status -ne 'stopped'; $i++) { Start-Sleep -Seconds 5 }
      }
      Api DELETE "$base/$kind/instances/$($inst.id)" | Out-Null; Write-Host "$kind '$name' deleted"
    }
    return
  }
  if (-not $inst) {
    $config = (Get-Content (Join-Path $cfg $file) -Raw).Replace('__EDGEGAP_APP__', $App).Replace('__EDGEGAP_APP_VERSION__', $AppVersion) | ConvertFrom-Json
    $body = @{ name = $name; description = 'Edgegap Unity SDK samples'; config = $config; tier = 'free'; location = $null; service_version = $version } | ConvertTo-Json -Depth 30
    $inst = Api POST "$base/$kind/instances" $body
    Write-Host "$kind '$name' created"
  } else { Write-Host "$kind '$name' reused" }
  if ($inst.status -ne 'running') { Api POST "$base/$kind/instances/$($inst.id)/start" | Out-Null }
  for ($i = 0; $i -lt 60; $i++) {
    $a = Api GET "$base/$kind/instances/$($inst.id)/access"
    if ($a.url) { break }
    Start-Sleep -Seconds 5
  }
  if (-not $a.url) { throw "$kind '$name' did not start in time" }
  Write-Host "  $kind URL:   $($a.url)"
  foreach ($prop in $a.PSObject.Properties) {
    if ($prop.Name -notin 'name', 'url') { Write-Host "  $kind $($prop.Name): $($prop.Value)" }
  }
}

if ($Only -ne 'server-browser') { Ensure 'matchmaking' '3.3.3' 'matchmaker.json' }
if ($Only -ne 'matchmaker') { Ensure 'server-browser' '1.3.1' 'server-browser.json' }


