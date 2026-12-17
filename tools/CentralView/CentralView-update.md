# CentralView update runbook

Each step lists what to do, what to **expect**, and what to do **if not**. If a step still doesn't match,
stop. Before section 4 (Update) nothing has changed; after it, use [Rollback](#6-rollback).

## 1. Per-tenant values

| Variable | Tenant |
|---|---|
| `$tenantId` | _fill in_ |
| `$subscriptionId` | _fill in_ |
| `$rg` | _fill in_ |
| `$funcApp` | _fill in_ |

To find the values: get `$rg` and `$funcApp` from the portal. Open the resource group's **Overview** to see
its subscription name, then run:

```powershell
Connect-AzAccount   # local pwsh only; Cloud Shell is already signed in
Get-AzSubscription | Select-Object Name, Id, TenantId
```

**Expected:** a row with that subscription name. `Id` = `$subscriptionId`, `TenantId` = `$tenantId`.

## 2. Portal navigation

**Open the Function App:** [portal.azure.com](https://portal.azure.com) > check the tenant under your
account name at the top right (change it with your account name > **Switch directory**) > type `$funcApp` in
the top search bar > select the result of type **Function App**.

**Open Kudu:** open the Function App > left menu **Development Tools** > **Advanced Tools** > **Go →**.
Kudu opens in a new tab. In Kudu, select **Debug console** > **CMD** to browse files.

**Open CentralView's workspace Logs:** type `$rg` in the top search bar > select the **Resource group** >
select the resource of type **Log Analytics workspace** > left menu **Logs**. Close any pop-up and switch
to **KQL mode** if needed.

## 3. Before you start

Use one `pwsh` 7.2+ session (local or Cloud Shell) for all PowerShell steps.

**If you use Cloud Shell:**
- It disconnects after about 20 minutes idle and loses your variables. After a reconnect, run
  `cd ~/azure-guardrails-solution-accelerator`, then redo steps 3.3–3.4 (and step 4.1 if
  you haven't published yet).
- Treat Cloud Shell storage as temporary. Keep the backup and screenshots on your **local machine**. To get
  a file out of Cloud Shell: toolbar > **Manage files** > **Download**.

### 3.1 Check the commands are available

```powershell
Get-Command Connect-AzAccount, Get-AzWebApp, Publish-AzWebApp, Restart-AzWebApp
```

**Expected:** four rows, Source `Az.Accounts` or `Az.Websites`.

**If not:** run `Install-Module Az.Websites -Scope CurrentUser`, open a new session, check again.

### 3.2 Get a clean checkout of the branch or tag

```powershell
git clone https://github.com/ssc-spc-ccoe-cei/azure-guardrails-solution-accelerator.git
cd azure-guardrails-solution-accelerator
git checkout '<branch or tag to deploy>'   # replace with the branch or tag name
git status
cat tools/CentralView/requirements.psd1
```

**Expected:**
- `git status` shows your branch or tag and `nothing to commit, working tree clean`.
- `requirements.psd1` lists the module versions this release expects. Keep its content for step 5.3.

**If not:** clone again into a new folder.

Don't add real values (for example in `setup/config.json`) under `tools/CentralView`. Everything in it is
published.

### 3.3 Set the variables

Use the values from [Per-tenant values](#1-per-tenant-values).

```powershell
$tenantId       = '<add value here>'
$subscriptionId = '<add value here>'
$rg             = '<add value here>'
$funcApp        = '<add value here>'
```

**Expected:** no output.

### 3.4 Sign in and find the Function App

```powershell
Connect-AzAccount -Tenant $tenantId   # local pwsh, or Cloud Shell opened in a different tenant
Set-AzContext -Subscription $subscriptionId
Get-AzWebApp -ResourceGroupName $rg -Name $funcApp |
    Select-Object Name, State, ResourceGroup
```

**Expected:** one row with your `$funcApp`, `State` = `Running`, and your `$rg`.

**If not:**
- Not found: check the variables against the portal.
- `State` is `Stopped`: stop and check with the team.

### 3.5 Check your role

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

### 3.6 Check the app settings

Open the Function App > left menu **Settings** > **Environment variables** > **App settings** tab.

**Expected:** `LOGS_INGESTION_ENDPOINT` and `DCR_IMMUTABLE_ID` are both listed.

**If not:** stop and check with the team.

### 3.7 Record a baseline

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

### 3.8 Back up the deployed code

1. Open Kudu > **Debug console** > **CMD** > select the **site** folder.
2. On the **wwwroot** row, select the download icon (down arrow).
3. Your browser saves it to your **local machine** (not Cloud Shell). Rename it, for example
   `centralview-backup-<tenant>-<date>.zip`, and keep it until the update is verified.
4. Open the zip on your machine.

**Expected:** `host.json`, `requirements.psd1`, `profile.ps1`, `grtimerfunction`, `grfunchttp` and
`Modules` at the top level.

**If not:** download it again.

## 4. Update

Run from the repo root, in the same session. Don't use `setup.ps1` to update.

### 4.1 Package the code

```powershell
$zip = Join-Path ([System.IO.Path]::GetTempPath()) 'sscview.zip'
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path ./tools/CentralView/* -DestinationPath $zip -Force
Get-Item $zip | Select-Object FullName, Length
```

**Expected:** `FullName` = `/tmp/sscview.zip` (Cloud Shell) or your temp folder (local), `Length` above 0.

**If not:** `cd` to the repo root and run again.

### 4.2 Confirm the target

```powershell
Get-AzContext | Select-Object @{n='Subscription';e={$_.Subscription.Name}}, @{n='TenantId';e={$_.Tenant.Id}}
[pscustomobject]@{ ResourceGroup = $rg; FunctionApp = $funcApp; Zip = $zip }
```

**Expected:** all values match [Per-tenant values](#1-per-tenant-values), and `Zip` is set.

**If not:** redo steps 3.3–3.4 and step 4.1. Don't continue until they match.

### 4.3 Publish and restart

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
- `401` / `403`: recheck your role (step 3.5). If it's correct, check with the team.
- Other error: check step 5.2. If the new deployment shows **Failed**, use [Rollback](#6-rollback).

## 5. Verify

Do these on the Function App in the portal.

### 5.1 App is running

Left menu **Overview** > **Status**.

**Expected:** **Running**.

**If not:** select **Start**. If it stops again, use [Rollback](#6-rollback).

### 5.2 Deployment succeeded

Left menu **Deployment** > **Deployment Center** > **Logs** tab.

**Expected:** newest row at your publish time (shown in your local time), status **Succeeded (Active)**,
message `OneDeploy`.

**If not:** run step 4.3 again.

### 5.3 New requirements deployed

Left menu **Functions** > **App files** > select `requirements.psd1` in the file dropdown.

**Expected:** the content matches `tools/CentralView/requirements.psd1` in your checkout (step 3.2).

**If not:** redo step 3.2, then steps 4.1–4.3.

### 5.4 Run the timer function

Wait 5 minutes after the restart, then:

1. Left menu **Overview** > **Functions** tab > **grtimerfunction**.
2. **Code + Test** tab > **Test/Run**.
3. **Input** tab: **Key** = **_master (Host key)**. Leave **Body** as is. Select **Run**.
4. Check the **Output** tab shows **202 Accepted** (the run is queued).
5. Wait 2–3 minutes, then go to the **Invocations** tab and select **Refresh**.
6. Select the newest row's date to open its log.

**Expected:**
- The new Invocations row has status **Success**.
- Its log contains, in order:
  - `PowerShell timer trigger function processed a request.`
  - `KV: <key vault name>`
  - `Report Time: <date and time>`
  - `Send-GuardrailsData: posted <n> bytes to 'Custom-GuardrailsTenantsCompliance'.` (only if the
    baseline had rows)
  - `PowerShell timer trigger function ran!`
- The log has **no** `Error connecting to Azure with SPN.`, no `Error running get-tenantdata`, and no
  other `Error` lines.

**If not:**
- **First run fails and its log ends right after a `Loaded Module` line:** expected once after an update that
  changes `requirements.psd1`. Wait 3 minutes and run again. If the second run also fails, check step 5.5.
- **No new row after 10 minutes:** run again.
- **Module load or cmdlet error:** check step 5.5. If step 5.5 is wrong, use [Rollback](#6-rollback).
- **`Error connecting to Azure with SPN.` or `Error running get-tenantdata`:** compare with the baseline. If it
  wasn't there before, use [Rollback](#6-rollback) and check with the team.

### 5.5 Modules installed

Only needed when the update changes `requirements.psd1`; otherwise skip to step 5.6.

Open Kudu > **Debug console** > **CMD** > **data** > **ManagedDependencies** > newest folder.

**Expected:** each module and version listed in `requirements.psd1` has a matching folder. A newer
`Az.Accounts` may also be there; that's fine.

**If not:** wait 5 minutes and refresh. Still missing after 15 minutes: run
`Restart-AzWebApp -ResourceGroupName $rg -Name $funcApp`, wait 5 minutes, check again. Still missing: use
[Rollback](#6-rollback).

### 5.6 Data reached CentralView

In CentralView's workspace Logs, run:

```kusto
GuardrailsTenantsCompliance_CL
| where TimeGenerated > ago(2h)
| summarize Rows = count(), LastIngested = max(TimeGenerated)
```

**Expected:** `Rows` above 0, similar to the baseline's daily count, and `LastIngested` after your test run.
`LastIngested` is in UTC; Invocations shows your local time.

**If not:** wait 10 minutes and run again. Still 0: if the baseline had rows, use [Rollback](#6-rollback) and
check with the team.

**All steps pass: the update is done.** Record the date, tenant and results.

## 6. Rollback

You need the backup zip from step 3.8, saved on your local machine.

### 6.1 Get the backup into your PowerShell session

- **Cloud Shell:** in the Cloud Shell toolbar, select **Manage files** > **Upload**, and pick the backup zip
  from your local machine. It uploads to your home folder. Keep the original on your local machine.
- **Local `pwsh`:** nothing to upload.

Then set the path and check the file (replace the file name or path with yours):

```powershell
# Cloud Shell: the uploaded file is in your home folder
$backupZip = (Resolve-Path '~/centralview-backup-<tenant>-<date>.zip').Path

# Local pwsh instead: use the full path where you saved it, for example
# $backupZip = (Resolve-Path 'C:\Users\<you>\Downloads\centralview-backup-<tenant>-<date>.zip').Path

Get-Item $backupZip | Select-Object FullName, Length
```

**Expected:** one row with the backup's full path and a `Length` above 0.

**If not:** `Cannot find path`: check the file name with `Get-ChildItem ~` (Cloud Shell) or your
Downloads folder (local), and set `$backupZip` again. In Cloud Shell, upload it again if it isn't listed.

### 6.2 Confirm the target

```powershell
Get-AzContext | Select-Object @{n='Subscription';e={$_.Subscription.Name}}, @{n='TenantId';e={$_.Tenant.Id}}
[pscustomobject]@{ ResourceGroup = $rg; FunctionApp = $funcApp; Backup = $backupZip }
```

**Expected:** all values match [Per-tenant values](#1-per-tenant-values), and `Backup` is your backup zip.

**If not:** redo steps 3.3–3.4 and 6.1, then check again.

### 6.3 Publish the backup and restart

```powershell
$publishBackup = @{
    ResourceGroupName = $rg
    Name              = $funcApp
    ArchivePath       = $backupZip
    Force             = $true
}
Publish-AzWebApp @publishBackup | Select-Object Name, State
Restart-AzWebApp -ResourceGroupName $rg -Name $funcApp | Select-Object Name, State
```

**Expected:** each command returns your `$funcApp` with `State` = `Running`, no errors.

**If not:** use the same list as step 4.3.

### 6.4 Verify the rollback

Repeat steps 5.2, 5.3, 5.4 and 5.6:
- 5.2: the newest row is the rollback publish, **Succeeded (Active)**.
- 5.3: matches the `requirements.psd1` in your backup.
- 5.4: matches the baseline. A first-run failure after a `Loaded Module` line: wait 3 minutes, run again.
- 5.6: matches the baseline.

**If not:** check with the team.

Report the rollback so the update can be fixed and rerun.

### 6.5 If the backup is lost

Republish from the branch or tag that was deployed before (for example `release/5.0.0` or `main`).

1. In a new folder, run step 3.2 with `git checkout '<previous branch or tag>'`.
2. Run steps 4.1–4.3.
3. Run step 6.4. Step 5.3 should match that branch's `requirements.psd1`.