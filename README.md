# Edgegap Unity SDK

This SDK is an optional starter kit for Unity users, which can be extended and customized later.
- [Getting Started With Matchmaking](https://docs.edgegap.com/unity/matchmaking)
- [Getting Started With Server Browser](https://docs.edgegap.com/unity/server-browser)

[![Getting Started With Matchmaking](https://img.youtube.com/vi/LupYTyzgz6g/0.jpg)](https://www.youtube.com/watch?v=LupYTyzgz6g)
[![Getting Started With Server Browser](https://img.youtube.com/vi/P8xWrD4UCxg/0.jpg)](https://www.youtube.com/watch?v=P8xWrD4UCxg)

This plugin has been tested, and supports Unity versions 2021.3.0f1+, including Unity 6 LTS. This plugin is provided 100% free of charge, under Terms and Conditions of Free Tier.

## Set up with the API

Create and start the matchmaker and the server browser the samples talk to with [Edgegap API v3](https://docs.edgegap.com/), then copy the printed URL and token into the sample's `BaseUrl` / `AuthToken` fields. Get an API token from the Edgegap dashboard (**Account > API tokens**) and keep it in your environment, never in the project.

```powershell
$env:EDGEGAP_API_TOKEN = "token <your API token>"
./scripts/edgegap-setup.ps1 -Name my-game -App my-game-server -AppVersion 20261216-1200
```

```bash
export EDGEGAP_API_TOKEN="token <your API token>"   # needs curl and jq
./scripts/edgegap-setup.sh --name my-game --app my-game-server --app-version 20261216-1200
```

The script creates a free matchmaker (`scripts/configs/matchmaker.json`, profile `custom-profile`, matching the Simple sample) and a free server browser (`scripts/configs/server-browser.json`, indices `policy_name` and `name`), reuses them when the name already exists, starts them, and prints the URL and tokens. Use `--only matchmaker` / `--only server-browser` for one of them, and `--delete` to remove both. Free instances stop after 3 hours: run the script again to start them. Edit the JSON files to change profiles, rules or indices, then delete and re-run (or `PATCH` the instance).

Which token goes where:

| Product | Printed fields | Use as |
|---|---|---|
| Matchmaker | `token` | `AuthToken` in the matchmaking samples; the server handler reads it from `MM_AUTH_TOKEN` |
| Server Browser | `client_token`, `server_token` | `AuthToken` in the client handlers (`client_token`) and the server handlers (`server_token`) |

The same calls with `curl` (`$EDGEGAP_API_TOKEN` as in the snippets above, `jq` for parsing):

```bash
API=https://api.edgegap.com/v3/managed-services
AUTH="Authorization: $EDGEGAP_API_TOKEN"

# 1. create (free tier: "tier": "free", "location": null); current service_version values: GET $API/<product>/templates
curl -X POST "$API/matchmaking/instances" -H "$AUTH" -H "Content-Type: application/json" -d '{
  "name": "my-game", "description": "Unity SDK samples", "tier": "free", "location": null,
  "service_version": "3.3.3", "config": '"$(cat scripts/configs/matchmaker.json)"' }'
curl -X POST "$API/server-browser/instances" -H "$AUTH" -H "Content-Type: application/json" -d '{
  "name": "my-game", "description": "Unity SDK samples", "tier": "free", "location": null,
  "service_version": "1.3.1", "config": '"$(cat scripts/configs/server-browser.json)"' }'

# 2. start, then read URL + token(s)
curl -X POST "$API/matchmaking/instances/$ID/start" -H "$AUTH"
curl "$API/matchmaking/instances/$ID/access" -H "$AUTH"
```

Replace `__EDGEGAP_APP__` and `__EDGEGAP_APP_VERSION__` in `matchmaker.json` with your Edgegap application and version first (the script does it from `--app` / `--app-version`). Prefer the dashboard? Create the same two services under **Matchmaking** and **Server Browser** and copy their URL and token from the service page.

## Requirements

Install a Git Client, for example [git-scm](https://git-scm.com/). A git client is needed for Unity to download and install this package automatically. You will not need to use git directly once it's installed.

## Installation

1. Open your Unity project,
2. Select toolbar option **Window** -> **Package Management** -> **Package Manager**,
3. Click the **+** icon and select **Add package from git URL...**,
4. Input the URL of our SDK when prompted:

```
https://github.com/edgegap/sdk-unity-sessions-matchmaker-server-browser.git
```

5. Click **Add** and wait until installation is completed.

## Verified Sources

Besides this repository:
- [OpenUPM source](https://openupm.com/packages/com.edgegap.unity-sdk/).

Do not trust unverified sources!

## Update Package

Navigate to Edgegap SDK in Unity Package Manager and click **Update**.

> [!WARNING]
> **Imported Samples are not updated automatically!** Back up any custom property values, delete the sample scripts used in your scene currently and re-import samples.

> [!NOTE]
> Some releases may contain breaking changes. This will be indicated by a new MAJOR version.

## Troubleshooting

> Unity Editor shows `[Package Manager Window] Error adding package: https://github.com/edgegap/sdk-unity-sessions-matchmaker-server-browser.git`

- If you’re adding our plugin via git URL, you will need to have a git client installed.

> Visual Studio shows `type or namespace name could not be found` for Edgegap namespace.

1. In your Unity Editor, navigate to **Edit / Preferences / External Tools / Generate .csproj files**.
2. Make sure you have enabled **Git packages**.
3. Click **Regenerate project files**.

## For Plugin Developers

This section is only for developers working on this plugin or other plugins interacting / integrating this plugin.

### CSharpier Code Frmatter

This project uses [CSharpier code formatter](https://csharpier.com/) to ensure consistent and readable formatting, configured in `/.config/dotnet-tools.json`.

See [Editor integration](https://csharpier.com/docs/Editors) for Visual Studio extensions, optionally configure `Reformat with CSharpier` on Save under Tools | Options | CSharpier | General. You may also configure [running formatting as a pre-commit git hook](https://csharpier.com/docs/Pre-commit).

### Tests

PlayMode tests in `Tests/Runtime` (`Edgegap.SDK.Tests` assembly) exercise the SDK against a local mock HTTP server, no Edgegap services are called. While the tests run, `Player Settings > Allow downloads over HTTP` is temporarily set to `Always allowed` and restored afterwards.

To run them when the SDK is installed as a package, add it to `testables` in your project's `Packages/manifest.json`:

```json
"testables": ["com.edgegap.unity-sdk"]
```

Then open **Window > General > Test Runner > PlayMode** and run `Edgegap.SDK.Tests`, or from the command line:

```
Unity -batchmode -projectPath <project> -runTests -testPlatform PlayMode -assemblyNames Edgegap.SDK.Tests -testResults results.xml
```
