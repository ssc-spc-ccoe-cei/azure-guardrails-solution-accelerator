# CentralView update runbook

Each step lists what to do, what to **expect**, and what to do **if not**. If a step still doesn't match,
stop. Before **Update** nothing has changed; after it, use [Rollback](#rollback).

## Per-tenant values

| Variable | Tenant |
|---|---|
| `$tenantId` | _fill in_ |
| `$subscriptionId` | _fill in_ |
| `$rg` | _fill in_ |
| `$funcApp` | _fill in_ |

To find the values: get `$rg` and `$funcApp` from the portal. Open the resource group's **Overview** to see
its subscription name, then run:

```powershell
Connect-AzAccount
Get-AzSubscription | Select-Object Name, Id, TenantId
```

**Expected:** a row with that subscription name. `Id` = `$subscriptionId`, `TenantId` = `$tenantId`.

## Portal navigation

**Open the Function App:** [portal.azure.com](https://portal.azure.com) > check the tenant under your
account name at the top right (change it with your account name > **Switch directory**) > type `$funcApp` in
the top search bar > select the result of type **Function App**.

**Open Kudu:** open the Function App > left menu **Development Tools** > **Advanced Tools** > **Go →**.
Kudu opens in a new tab. In Kudu, select **Debug console** > **CMD** to browse files.

**Open CentralView's workspace Logs:** type `$rg` in the top search bar > select the **Resource group** >
select the resource of type **Log Analytics workspace** > left menu **Logs**. Close any pop-up and switch
to **KQL mode** if needed.

## Before you start

Use one `pwsh` 7.2+ session (local or Cloud Shell) for all PowerShell steps.

### 1. Check the commands are available

```powershell
Get-Command Connect-AzAccount, Get-AzWebApp, Publish-AzWebApp, Restart-AzWebApp
```

**Expected:** four rows, Source `Az.Accounts` or `Az.Websites`.

**If not:** run `Install-Module Az.Websites -Scope CurrentUser`, open a new session, check again.

### 2. Get a clean checkout of the branch or tag

```bash
git clone https://github.com/ssc-spc-ccoe-cei/azure-guardrails-solution-accelerator.git
cd azure-guardrails-solution-accelerator
git checkout <branch or tag to deploy>
git status
cat tools/CentralView/requirements.psd1
```

**Expected:**
- `git status` shows that branch or tag and `nothing to commit, working tree clean`.
- `requirements.psd1` lists the module versions this release expects. Keep its content for Verify step 3.

**If not:** clone again into a new folder.

### 3. Set the variables

Use the values from [Per-tenant values](#per-tenant-values).

```powershell
$tenantId       = '<add value here>'
$subscriptionId = '<add value here>'
$rg             = '<add value here>'
$funcApp        = '<add value here>'
```

**Expected:** no output.

### 4. Sign in and find the Function App

```powershell
Connect-AzAccount -Tenant $tenantId
Set-AzContext -Subscription $subscriptionId
Get-AzWebApp -ResourceGroupName $rg -Name $funcApp |
    Select-Object Name, State, ResourceGroup
```

**Expected:** one row with your `$funcApp`, `State` = `Running`, and your `$rg`.

**If not:**
- Not found: check the variables against the portal.
- `State` is `Stopped`: stop and check with the team.

### 5. Check your role

```powershell
$myId    = (Get-AzADUser -SignedIn).Id
$rgScope = "/subscriptions/$subscriptionId/resourceGroups/$rg"
Get-AzRoleAssignment -ObjectId $myId -ExpandPrincipalGroups |
    Where-Object {
        $_.Scope -eq $rgScope -or
        $_.Scope -like "$rgScope/*" -or
        $rgScope -like "$($_.Scope.TrimEnd('/'))/*" -or
        $_.Scope -like '/providers/Microsoft.Management/managementGroups/*'
    } |
    Select-Object RoleDefinitionName, Scope
```

**Expected:** at least one row with **Owner** or **Contributor**. Ignore other rows.

**If not:** activate Contributor on the resource group in PIM (portal > **Privileged Identity Management** >
**My roles** > **Azure resources** > **Eligible assignments** > **Activate**), then run again. If you have
no eligible role, request access.

Global Admin, Security Admin and elevate access are not needed.

### 6. Check the app settings

Open the Function App > left menu **Settings** > **Environment variables** > **App settings** tab.

**Expected:** `LOGS_INGESTION_ENDPOINT` and `DCR_IMMUTABLE_ID` are both listed.

**If not:** stop and check with the team.

### 7. Record a baseline

1. Open the Function App > left menu **Overview** > **Functions** tab > **grtimerfunction** >
   **Invocations** tab. Note the status of the last 3 runs.
2. In CentralView's workspace Logs, run:

   ```kusto
   GuardrailsTenantsCompliance_CL
   | where TimeGenerated > ago(7d)
   | summarize Rows = count() by Day = bin(TimeGenerated, 1d), DepartmentTenantName_s
   | order by Day desc
   ```

3. Screenshot both. Verify compares against them.

**Expected:** recent runs are **Success**, with rows each day.

**If not:** note it down. It's an existing issue; you can continue, but don't treat it as caused by the
update.

### 8. Back up the deployed code

1. Open Kudu > **Debug console** > **CMD** > select the **site** folder.
2. On the **wwwroot** row, select the download icon (down arrow).
3. Rename the file, for example `centralview-backup-<tenant>-<date>.zip`, and keep it.
4. Open the zip in File Explorer.

**Expected:** `host.json`, `requirements.psd1`, `profile.ps1`, `grtimerfunction`, `grfunchttp` and
`Modules` at the top level.

**If not:** download it again. If the files are inside a `wwwroot` folder, re-zip the contents of that
folder so `host.json` is at the top level.

## Update

Run from the repo root, in the same session. Don't use `setup.ps1` to update.

### 1. Package the code

```powershell
$zip = Join-Path ([System.IO.Path]::GetTempPath()) 'sscview.zip'
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path ./tools/CentralView/* -DestinationPath $zip -Force
Get-Item $zip | Select-Object FullName, Length
```

**Expected:** `FullName` = `/tmp/sscview.zip` (Linux/Cloud Shell) and `Length` above 0 (a few tens of KB).

**If not:** `cd` to the repo root and run again.

### 2. Confirm the target

```powershell
Get-AzContext | Select-Object @{n='Subscription';e={$_.Subscription.Name}}, @{n='TenantId';e={$_.Tenant.Id}}
[pscustomobject]@{ ResourceGroup = $rg; FunctionApp = $funcApp; Zip = $zip }
```

**Expected:** all values match [Per-tenant values](#per-tenant-values), and `Zip` is set.

**If not:** redo Before you start steps 3–4 and Update step 1. Don't continue until they match.

### 3. Publish and restart

```powershell
$publish = @{
    ResourceGroupName = $rg
    Name              = $funcApp
    ArchivePath       = $zip
    Force             = $true
}
Publish-AzWebApp @publish | Select-Object Name, State
Restart-AzWebApp -ResourceGroupName $rg -Name $funcApp | Select-Object Name, State
```

**Expected:** each command returns your `$funcApp` with `State` = `Running`, no errors.

**If not:**
- `401` / `403`: recheck your role (Before you start step 5). If it's correct, check with the team.
- `409 Conflict`: wait 2 minutes and run the block again.
- Other error: check Verify step 2. If the new deployment shows **Failed**, use [Rollback](#rollback).

## Verify

Do these on the Function App in the portal.

### 1. App is running

Left menu **Overview** > **Status**.

**Expected:** **Running**.

**If not:** select **Start**. If it stops again, use [Rollback](#rollback).

### 2. Deployment succeeded

Left menu **Deployment** > **Deployment Center** > **Logs** tab.

**Expected:** newest row at your publish time, status **Succeeded (Active)**, message `OneDeploy`.

**If not:** run Update step 3 again.

### 3. New requirements deployed

Left menu **Functions** > **App files** > select `requirements.psd1` in the file dropdown.

**Expected:** the content matches `tools/CentralView/requirements.psd1` in your checkout (Before you start,
step 2).

**If not:** redo Before you start step 2, then Update steps 1–3.

### 4. Run the timer function

Wait 5 minutes after the restart, then:

1. Left menu **Overview** > **Functions** tab > **grtimerfunction**.
2. **Code + Test** tab > **Test/Run**.
3. **Input** tab: **Key** = **_master (Host key)**. Leave **Body** as is. Select **Run**.
4. Wait 2–3 minutes, then go to the **Invocations** tab and select **Refresh**.
5. Select the newest row's date to open its log.

**Expected:**
- **Output** tab shows **202 Accepted**.
- The new Invocations row has status **Success**.
- Its log contains, in order:
  - `PowerShell timer trigger function processed a request.`
  - `KV: <key vault name>`
  - `Report Time: <date and time>`
  - `Send-GuardrailsData: posted <n> bytes to 'Custom-GuardrailsTenantsCompliance'.`
  - `PowerShell timer trigger function ran!`
- The log has **no** `Error connecting to Azure with SPN.`, no `Error running get-tenantdata`, and no
  other `Error` lines.

**If not:**
- **First run fails and its log ends right after a `Loaded Module` line:** expected once after an update that
  changes `requirements.psd1`. Wait 3 minutes and run again. If the second run also fails, check step 5.
- **No new row after 10 minutes:** run again.
- **Module load or cmdlet error:** check step 5. If step 5 is wrong, use [Rollback](#rollback).
- **`Error connecting to Azure with SPN.` or `Error running get-tenantdata`:** compare with the baseline. If it
  wasn't there before, use [Rollback](#rollback) and check with the team.

### 5. Modules installed

Only needed when the update changes `requirements.psd1`; otherwise skip to step 6.

Open Kudu > **Debug console** > **CMD** > **data** > **ManagedDependencies** > newest folder.

**Expected:** each module and version listed in `requirements.psd1` has a matching folder. A newer
`Az.Accounts` may also be there; that's fine.

**If not:** wait 5 minutes and refresh. Still missing after 15 minutes: run
`Restart-AzWebApp -ResourceGroupName $rg -Name $funcApp`, wait 5 minutes, check again. Still missing: use
[Rollback](#rollback).

### 6. Data reached CentralView

In CentralView's workspace Logs, run:

```kusto
GuardrailsTenantsCompliance_CL
| where TimeGenerated > ago(2h)
| summarize Rows = count(), LastIngested = max(TimeGenerated)
```

**Expected:** `Rows` above 0, similar to the baseline's daily count, and `LastIngested` (UTC) after your
test run.

**If not:** wait 10 minutes and run again. Still 0: if the baseline had rows, use [Rollback](#rollback) and
check with the team.

**All steps pass: the update is done.** Record the date, tenant and results.

## Rollback

In the same session (or redo Before you start steps 3–4 first):

```powershell
$publishBackup = @{
    ResourceGroupName = $rg
    Name              = $funcApp
    ArchivePath       = '<path to backup zip>'
    Force             = $true
}
Publish-AzWebApp @publishBackup | Select-Object Name, State
Restart-AzWebApp -ResourceGroupName $rg -Name $funcApp | Select-Object Name, State
```

**Expected:** each command returns your `$funcApp` with `State` = `Running`, no errors.

Then repeat Verify steps 3, 4 and 6:
- Step 3 matches the `requirements.psd1` in your backup.
- Steps 4 and 6 match the baseline.

**If not:** check with the team.

Report the rollback so the update can be fixed and rerun.