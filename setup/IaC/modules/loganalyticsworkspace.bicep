// Use one trusted tag set for the workspace and both workbooks.
param mandatoryTags object
param subscriptionId string
param rg string
param logAnalyticsWorkspaceName  string
param location  string
param deployLAW bool
param GRDocsBaseUrl string
param newDeployment bool = true
param updateWorkbook bool = false
param updateCoreResources bool = false
param mfaGracePeriod string
var wb = loadTextContent('gr.workbook')
var wbWithMfaGrace = replace(wb, '__MFA_GRACE_PERIOD__', mfaGracePeriod)
// The French workbook translates headings, labels, summaries and query-generated MFA messages.
// Both workbooks keep recorded item names and compliance comments in the language selected
// by GuardRailsLocale at audit time. The English workbook fixes query-generated MFA messages
// to English even for French-locale tenants; the Automation language setting stays unchanged.
var wbFr = loadTextContent('gr-fr.workbook')
var wbFrWithMfaGrace = replace(wbFr, '__MFA_GRACE_PERIOD__', mfaGracePeriod)
var wbConfig2='"/subscriptions/${subscriptionId}/resourceGroups/${rg}/providers/Microsoft.OperationalInsights/workspaces/${logAnalyticsWorkspaceName}"]}'
//var wbConfig3='''
//'''
// var wbConfig='${wbConfig1}${wbConfig2}${wbConfig3}'
//var wbConfig='${wb}${wbConfig2}'
var wbConfig='${wbWithMfaGrace}${wbConfig2}'
var wbConfigFr='${wbFrWithMfaGrace}${wbConfig2}'

resource guardrailsLogAnalytics 'Microsoft.OperationalInsights/workspaces@2021-06-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: logAnalyticsWorkspaceName
  location: location
  tags: mandatoryTags
  properties: {
    retentionInDays:90
    sku: {
      name: 'PerGB2018'
    }
  }
}

// Custom tables required by DCR-based log ingestion; must exist before DCR is created
resource dcrTableGuardrailsCompliance 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GuardrailsCompliance_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GuardrailsCompliance_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'ControlName_s'
          type: 'string'
        }
        { 
          name: 'ItemName_s'
          type: 'string'
        }
        { 
          name: 'ComplianceStatus_b'
          type: 'boolean'
        }
        { 
          name: 'ComplianceStatus_s'
          type: 'string'
        }
        { 
          name: 'Comments_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'itsgcode_s'
          type: 'string'
        }
        { 
          name: 'Required_s'
          type: 'string'
        }
        { 
          name: 'Profile_d'
          type: 'real'
        }
        { 
          name: 'DisplayName_s'
          type: 'string'
        }
        { 
          name: 'SubscriptionName_s'
          type: 'string'
        }
        { 
          name: 'VNETName_s'
          type: 'string'
        }
        { 
          name: 'DocumentName_s'
          type: 'string'
        }
        { 
          name: 'Id_g'
          type: 'guid'
        }
        { 
          name: 'MitigationCommands_s'
          type: 'string'
        }
        { 
          name: 'Name_s'
          type: 'string'
        }
        { 
          name: 'SubnetName_s'
          type: 'string'
        }
        { 
          name: 'Type_s'
          type: 'string'
        }
        { 
          name: 'ADLicenseType_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGuardrailsComplianceException 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GuardrailsComplianceException_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GuardrailsComplianceException_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'Message'
          type: 'string'
        }
        { 
          name: 'moduleName_s'
          type: 'string'
        }
        { 
          name: 'severity_s'
          type: 'string'
        }
        { 
          name: 'locale_s'
          type: 'string'
        }
        { 
          name: 'reportTime_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGR_TenantInfo 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GR_TenantInfo_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GR_TenantInfo_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'RawData'
          type: 'string'
        }
        { 
          name: 'TenantDomain_s'
          type: 'string'
        }
        { 
          name: 'DepartmentTenantID_g'
          type: 'guid'
        }
        { 
          name: 'DepartmentTenantName_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'DepartmentName_s'
          type: 'string'
        }
        { 
          name: 'DepartmentNumber_s'
          type: 'string'
        }
        { 
          name: 'cloudUsageProfiles_s'
          type: 'string'
        }
        { 
          name: 'Locale_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGR_Results 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GR_Results_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GR_Results_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'ControlName_s'
          type: 'string'
        }
        { 
          name: 'ItemName_s'
          type: 'string'
        }
        { 
          name: 'ComplianceStatus_b'
          type: 'boolean'
        }
        { 
          name: 'ComplianceStatus_s'
          type: 'string'
        }
        { 
          name: 'Comments_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'itsgcode_s'
          type: 'string'
        }
        { 
          name: 'Required_s'
          type: 'string'
        }
        { 
          name: 'Profile_d'
          type: 'real'
        }
        { 
          name: 'DisplayName_s'
          type: 'string'
        }
        { 
          name: 'SubscriptionName_s'
          type: 'string'
        }
        { 
          name: 'VNETName_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGR_VersionInfo 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GR_VersionInfo_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GR_VersionInfo_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'RawData'
          type: 'string'
        }
        { 
          name: 'DeployedVersion_s'
          type: 'string'
        }
        { 
          name: 'AvailableVersion_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'UpdateNeeded_b'
          type: 'boolean'
        }
      ]
    }
  }
}
resource dcrTableGRITSGControls 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GRITSGControls_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GRITSGControls_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'RawData'
          type: 'string'
        }
        { 
          name: 'Name_s'
          type: 'string'
        }
        { 
          name: 'Definition_s'
          type: 'string'
        }
        { 
          name: 'itsgcode_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGuardrailsTenantsCompliance 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GuardrailsTenantsCompliance_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GuardrailsTenantsCompliance_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'RawData'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableCaCDebugMetrics 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'CaCDebugMetrics_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'CaCDebugMetrics_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'GuardrailId_s'
          type: 'string'
        }
        { 
          name: 'RunbookName_s'
          type: 'string'
        }
        { 
          name: 'ModuleName_s'
          type: 'string'
        }
        { 
          name: 'ExecutionScope_s'
          type: 'string'
        }
        { 
          name: 'EventType_s'
          type: 'string'
        }
        { 
          name: 'CorrelationId'
          type: 'string'
        }
        { 
          name: 'JobId_g'
          type: 'guid'
        }
        { 
          name: 'RunSubscriptionId_g'
          type: 'guid'
        }
        { 
          name: 'RunTenantId_g'
          type: 'guid'
        }
        { 
          name: 'ErrorCount_d'
          type: 'real'
        }
        { 
          name: 'ItemCount_d'
          type: 'real'
        }
        { 
          name: 'CompliantCount_d'
          type: 'real'
        }
        { 
          name: 'NonCompliantCount_d'
          type: 'real'
        }
        { 
          name: 'DurationMsReal_d'
          type: 'real'
        }
        { 
          name: 'MemoryStartMb_d'
          type: 'real'
        }
        { 
          name: 'MemoryEndMb_d'
          type: 'real'
        }
        { 
          name: 'MemoryPeakMb_d'
          type: 'real'
        }
        { 
          name: 'MemoryDeltaMb_d'
          type: 'real'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'Message'
          type: 'string'
        }
        { 
          name: 'TenantRootManagementGroupId_g'
          type: 'guid'
        }
        { 
          name: 'TenantRootManagementGroupResourceId_s'
          type: 'string'
        }
        { 
          name: 'AadAppRoleAssignments_d'
          type: 'real'
        }
        { 
          name: 'Assignments_d'
          type: 'real'
        }
        { 
          name: 'RbacAssignments_d'
          type: 'real'
        }
        { 
          name: 'PermissionSnapshot_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGuardrailsUserRaw 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GuardrailsUserRaw_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GuardrailsUserRaw_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'id_g'
          type: 'guid'
        }
        { 
          name: 'userPrincipalName_s'
          type: 'string'
        }
        { 
          name: 'displayName_s'
          type: 'string'
        }
        { 
          name: 'mail_s'
          type: 'string'
        }
        { 
          name: 'createdDateTime_t'
          type: 'dateTime'
        }
        { 
          name: 'userType_s'
          type: 'string'
        }
        { 
          name: 'homeTenantId_g'
          type: 'guid'
        }
        { 
          name: 'homeTenantResolved_b'
          type: 'boolean'
        }
        { 
          name: 'accountEnabled_b'
          type: 'boolean'
        }
        { 
          name: 'guardrailsExcludedMfa_b'
          type: 'boolean'
        }
        {
          name: 'guardrailsExcludedAgentUser_b'
          type: 'boolean'
        }
        {
          name: 'guardrailsExcludedBookingsMailbox_b'
          type: 'boolean'
        }
        { 
          name: 'isMfaRegistered_b'
          type: 'boolean'
        }
        { 
          name: 'isMfaCapable_b'
          type: 'boolean'
        }
        { 
          name: 'isSsprEnabled_b'
          type: 'boolean'
        }
        { 
          name: 'isSsprRegistered_b'
          type: 'boolean'
        }
        { 
          name: 'isSsprCapable_b'
          type: 'boolean'
        }
        { 
          name: 'isPasswordlessCapable_b'
          type: 'boolean'
        }
        { 
          name: 'defaultMethod_s'
          type: 'string'
        }
        { 
          name: 'isSystemPreferredAuthenticationMethodEnabled_b'
          type: 'boolean'
        }
        { 
          name: 'userPreferredMethodForSecondaryAuthentication_s'
          type: 'string'
        }
        { 
          name: 'methodsRegistered_s'
          type: 'string'
        }
        { 
          name: 'systemPreferredAuthenticationMethods_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'signInActivity_lastSignInDateTime_t'
          type: 'dateTime'
        }
        { 
          name: 'signInActivity_lastSignInRequestId_g'
          type: 'guid'
        }
        { 
          name: 'signInActivity_lastNonInteractiveSignInDateTime_t'
          type: 'dateTime'
        }
        { 
          name: 'signInActivity_lastNonInteractiveSignInRequestId_g'
          type: 'guid'
        }
        { 
          name: 'signInActivity_lastSuccessfulSignInDateTime_t'
          type: 'dateTime'
        }
        { 
          name: 'signInActivity_lastSuccessfulSignInRequestId_g'
          type: 'guid'
        }
        { 
          name: 'customSecurityAttributes_GCCloudGuardrails_ExcludeFromMFA_b'
          type: 'boolean'
        }
        { 
          name: 'customSecurityAttributes_Guardrails_Excludedmfa_b'
          type: 'boolean'
        }
      ]
    }
  }
}
resource dcrTableGuardrailsCrossTenantAccess 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GuardrailsCrossTenantAccess_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GuardrailsCrossTenantAccess_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'PartnerTenantId_s'
          type: 'string'
        }
        { 
          name: 'PartnerTenantId_g'
          type: 'guid'
        }
        { 
          name: 'InboundTrustMfa_b'
          type: 'boolean'
        }
        { 
          name: 'InboundTrustCompliantDevice_b'
          type: 'boolean'
        }
        { 
          name: 'InboundTrustHybridAzureADJoined_b'
          type: 'boolean'
        }
        { 
          name: 'IsDefault_b'
          type: 'boolean'
        }
        { 
          name: 'HasGuestMfaPolicy_b'
          type: 'boolean'
        }
      ]
    }
  }
}
resource dcrTableGR2UsersWithoutGroups 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GR2UsersWithoutGroups_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GR2UsersWithoutGroups_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'UserId_s'
          type: 'string'
        }
        { 
          name: 'DisplayName_s'
          type: 'string'
        }
        { 
          name: 'GivenName_s'
          type: 'string'
        }
        { 
          name: 'UserPrincipalName_s'
          type: 'string'
        }
        { 
          name: 'Comments_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'itsgcode_s'
          type: 'string'
        }
      ]
    }
  }
}
resource dcrTableGR2ExternalUsers 'Microsoft.OperationalInsights/workspaces/tables@2022-10-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  parent: guardrailsLogAnalytics
  name: 'GR2ExternalUsers_CL'
  properties: {
    plan: 'Analytics'
    retentionInDays: 90
    totalRetentionInDays: 90
    schema: {
      name: 'GR2ExternalUsers_CL'
      columns: [
        { 
          name: 'TimeGenerated'
          type: 'dateTime'
        }
        { 
          name: 'Comments_s'
          type: 'string'
        }
        { 
          name: 'DisplayName_s'
          type: 'string'
        }
        { 
          name: 'ItemName_s'
          type: 'string'
        }
        { 
          name: 'Mail_s'
          type: 'string'
        }
        { 
          name: 'PrivilegedRole_s'
          type: 'string'
        }
        { 
          name: 'ReportTime_s'
          type: 'string'
        }
        { 
          name: 'Role_s'
          type: 'string'
        }
        { 
          name: 'Subscription_s'
          type: 'string'
        }
        { 
          name: 'itsgcode_s'
          type: 'string'
        }
      ]
    }
  }
}



resource f2 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data'
    query: 'let itsgcodes=GRITSGControls_CL | summarize arg_max(TimeGenerated, *) by itsgcode_s;\nGuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\n| project ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")),\n    Comments=column_ifexists("Comments_s", ""),\n    Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'),\n    ["ITSG Control"]=column_ifexists("itsgcode_s", ""),\n    Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")),\n    Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource gr3 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data3'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data3'
    // Profile gating removed from this query so profile 1 rows are not hidden in workbook output.
    query: 'let itsgcodes=GRITSGControls_CL | summarize arg_max(TimeGenerated, *) by itsgcode_s;\nGuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\n| project ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")),\n    Comments=column_ifexists("Comments_s", ""),\n    Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'),\n    ["ITSG Control"]=column_ifexists("itsgcode_s", ""),\n    Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")),\n    Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data3'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource grpie 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_pie'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_pie'
    // NOTE: No interpolation used inside this query block. 
    query: '''
GuardrailsCompliance_CL
| where column_ifexists("ReportTime_s","") == ReportTime
| where column_ifexists("Required_s","") == tostring(Required)
| where column_ifexists("ControlName_s","") has ctrlprefix
| summarize
    Compliant=countif(column_ifexists("ComplianceStatus_b", bool(null)) == true),
    NonCompliant=countif(column_ifexists("ComplianceStatus_b", bool(null)) == false),
    NotApplicable=countif(isnull(column_ifexists("ComplianceStatus_b", bool(null))))
| extend TotalItems = Compliant + NonCompliant + NotApplicable
| extend ApplicableItems = Compliant + NonCompliant
| extend GuardrailStatus =
    case(
        TotalItems == 0, "Not Applicable",
        NonCompliant > 0, "Non-Compliant",
        "Compliant"
    )
| extend Message =
    case(
        TotalItems == 0,
            strcat("No applicable items."),

        ApplicableItems == 0,
            strcat("0 compliant items out of 0 applicable items."),

        strcat(
            tostring(Compliant),
            " compliant items out of ",
            tostring(ApplicableItems),
            " applicable items."
        )
    )
| project
    Guardrail=ctrlprefix,
    GuardrailStatus,
    Compliant,
    NonCompliant,
    NotApplicable,
    ApplicableItems,
    TotalItems,
    Message
'''
    functionAlias: 'gr_pie'
    functionParameters: 'ctrlprefix:string, ReportTime:string, Required:string'
    version: 2
  }
} 

resource grPieFrench 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_pie_french'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_pie_french'
    // NOTE: No interpolation used inside this query block. 
    query: '''
GuardrailsCompliance_CL
| where column_ifexists("ReportTime_s","") == ReportTime
| where column_ifexists("Required_s","") == tostring(Required)
| where column_ifexists("ControlName_s","") has ctrlprefix
| summarize
    Compliant=countif(column_ifexists("ComplianceStatus_b", bool(null)) == true),
    NonCompliant=countif(column_ifexists("ComplianceStatus_b", bool(null)) == false),
    NotApplicable=countif(isnull(column_ifexists("ComplianceStatus_b", bool(null))))
| extend TotalItems = Compliant + NonCompliant + NotApplicable
| extend ApplicableItems = Compliant + NonCompliant
| extend GuardrailStatus =
    case(
        TotalItems == 0, "Not Applicable",
        NonCompliant > 0, "Non-Compliant",
        "Compliant"
    )
| extend Message =
    case(
      TotalItems == 0,
        "Aucun élément applicable.",
      ApplicableItems == 0,
        "0 élément conforme sur 0 élément applicable.",
      strcat(
        tostring(Compliant),
        " éléments conformes sur ",
        tostring(ApplicableItems),
        " éléments applicables."
      )
    )
| project
    Guardrail=ctrlprefix,
    GuardrailStatus,
    Compliant,
    NonCompliant,
    NotApplicable,
    ApplicableItems,
    TotalItems,
    Message
'''
    functionAlias: 'gr_pie_french'
    functionParameters: 'ctrlprefix:string, ReportTime:string, Required:string'
    version: 2
  }
}

resource grpieall 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_pie_all'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_pie_all'
    // NOTE: No interpolation used inside this query block. 
    query: '''
union 
    gr_pie("GUARDRAIL 1",ReportTime,  Required ),
    gr_pie("GUARDRAIL 2",ReportTime,  Required ),
    gr_pie("GUARDRAIL 3",ReportTime,  Required ),
    gr_pie("GUARDRAIL 4",ReportTime,  Required ),
    gr_pie("GUARDRAIL 5",ReportTime,  Required ),
    gr_pie("GUARDRAIL 6",ReportTime,  Required ),
    gr_pie("GUARDRAIL 7",ReportTime,  Required ),
    gr_pie("GUARDRAIL 8",ReportTime,  Required ),
    gr_pie("GUARDRAIL 9",ReportTime,  Required ),
    gr_pie("GUARDRAIL 10",ReportTime,  Required ),
    gr_pie("GUARDRAIL 11",ReportTime,  Required ),
    gr_pie("GUARDRAIL 12",ReportTime,  Required ),
    gr_pie("GUARDRAIL 13",ReportTime,  Required )
| where TotalItems > 0

| extend
    GuardrailStatus =
        case(
            NonCompliant > 0, "Non-compliant Guardrails",
            Compliant + NotApplicable > 0, "Compliant Guardrails",
            "Not Applicable Guardrails")

| summarize Total=count() by GuardrailStatus
    '''
    functionAlias: 'gr_pie_all'
    functionParameters: 'ReportTime:string, Required:string'
    version: 2
  }
}

resource grpieallFrench'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_pie_all_french'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_pie_all_french'
    // NOTE: No interpolation used inside this query block. 
    query: '''
union 
    gr_pie("GUARDRAIL 1",ReportTime,  Required ),
    gr_pie("GUARDRAIL 2",ReportTime,  Required ),
    gr_pie("GUARDRAIL 3",ReportTime,  Required ),
    gr_pie("GUARDRAIL 4",ReportTime,  Required ),
    gr_pie("GUARDRAIL 5",ReportTime,  Required ),
    gr_pie("GUARDRAIL 6",ReportTime,  Required ),
    gr_pie("GUARDRAIL 7",ReportTime,  Required ),
    gr_pie("GUARDRAIL 8",ReportTime,  Required ),
    gr_pie("GUARDRAIL 9",ReportTime,  Required ),
    gr_pie("GUARDRAIL 10",ReportTime,  Required ),
    gr_pie("GUARDRAIL 11",ReportTime,  Required ),
    gr_pie("GUARDRAIL 12",ReportTime,  Required ),
    gr_pie("GUARDRAIL 13",ReportTime,  Required )
| where TotalItems > 0

| extend
    GuardrailStatus =
        case(
            NonCompliant > 0, "Mesures de protection non conformes",
            Compliant + NotApplicable > 0, "Mesures de protection conformes",
            "Mesures de protection sans objet")

| summarize Total=count() by GuardrailStatus
    '''
    functionAlias: 'gr_pie_all_french'
    functionParameters: 'ReportTime:string, Required:string'
    version: 2
  }
}

resource grbar 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_bar'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_bar'
    // NOTE: No interpolation used inside this query block. 
    query: '''
GuardrailsCompliance_CL
| where column_ifexists("ReportTime_s", "") == ReportTime
  and column_ifexists("Required_s", "") == tostring(Required)
  and column_ifexists("ControlName_s", "") has ctrlprefix
| extend Status = case(
      column_ifexists("ComplianceStatus_b", bool(null)) == true,  'Compliant Items',
      column_ifexists("ComplianceStatus_b", bool(null)) == false, 'Non-compliant Items',
      'Not Applicable Items'
  ),
  Title = 'Items by Compliance'
| summarize Total = count() by Status, Title
'''
    functionAlias: 'gr_bar'
    functionParameters: 'ctrlprefix:string, ReportTime:string, Required:string'
    version: 2
  }
} 

resource grbarall 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_bar_all'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_bar_all'
    // NOTE: No interpolation used inside this query block. 
    query: '''
union 
    gr_bar("GUARDRAIL 1",ReportTime,  Required ),
    gr_bar("GUARDRAIL 2",ReportTime,  Required ),
    gr_bar("GUARDRAIL 3",ReportTime,  Required ),
    gr_bar("GUARDRAIL 4",ReportTime,  Required ),
    gr_bar("GUARDRAIL 5",ReportTime,  Required ),
    gr_bar("GUARDRAIL 6",ReportTime,  Required ),
    gr_bar("GUARDRAIL 7",ReportTime,  Required ),
    gr_bar("GUARDRAIL 8",ReportTime,  Required ),
    gr_bar("GUARDRAIL 9",ReportTime,  Required ),
    gr_bar("GUARDRAIL 10",ReportTime,  Required ),
    gr_bar("GUARDRAIL 11",ReportTime,  Required ),
    gr_bar("GUARDRAIL 12",ReportTime,  Required ),
    gr_bar("GUARDRAIL 13",ReportTime,  Required )
| summarize Total = sum(Total) by Status, Title
    '''
    functionAlias: 'gr_bar_all'
    functionParameters: 'ReportTime:string, Required:string'
    version: 2
  }
} 

resource f1 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_geturl'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_geturl'
    //query: 'let baseurl="${GRDocsBaseUrl}";\nlet Link=strcat(baseurl,control,"-", replace_string(replace_string(itsgcode,"(","-"),")",""),".md");\nLink\n'
    query: 'let baseurl="${GRDocsBaseUrl}";\nlet Link=baseurl;\nLink\n'
    functionAlias: 'gr_geturl'
    functionParameters: 'control:string, itsgcode:string'
    version: 2
  }
}
resource f3 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data567'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data567'
    query: 'let itsgcodes=GRITSGControls_CL | summarize arg_max(TimeGenerated, *) by itsgcode_s;\nGuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\n| extend SubscriptionName = coalesce(column_ifexists("SubscriptionName_s", ""), iff(column_ifexists("Type_s", "") == "subscription", column_ifexists("DisplayName_s", ""), ""))\n| project ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")),\n    ["Subscription Name"]=SubscriptionName,\n    Comments=column_ifexists("Comments_s", ""),\n    Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'),\n    ["ITSG Control"]=column_ifexists("itsgcode_s", ""),\n    Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")),\n    Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data567'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource grdata56 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data56'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data56'
    // Profile gating removed from this query so run output rows are shown as emitted.
    query: 'let itsgcodes=GRITSGControls_CL | summarize arg_max(TimeGenerated, *) by itsgcode_s;\nGuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\n| extend SubscriptionName = coalesce(column_ifexists("SubscriptionName_s", ""), iff(column_ifexists("Type_s", "") == "subscription", column_ifexists("DisplayName_s", ""), ""))\n| project ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")),\n    ["Subscription Name"]=SubscriptionName,\n    Comments=column_ifexists("Comments_s", ""),\n    Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'),\n    ["ITSG Control"]=column_ifexists("itsgcode_s", ""),\n    Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")),\n    Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data56'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource grdata7 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data7'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data7'
    // Profile gating removed from this query so valid profile rows are not suppressed.
    query: 'let itsgcodes=GRITSGControls_CL | summarize arg_max(TimeGenerated, *) by itsgcode_s;\nGuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\n| extend SubscriptionName = coalesce(column_ifexists("SubscriptionName_s", ""), iff(column_ifexists("Type_s", "") == "subscription", column_ifexists("DisplayName_s", ""), ""))\n| project ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")),\n    ["Subscription Name"]=SubscriptionName,\n    Comments=column_ifexists("Comments_s", ""),\n    Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'),\n    ["ITSG Control"]=column_ifexists("itsgcode_s", ""),\n    Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")),\n    Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data7'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource grdata9 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data9'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data9'
    // Profile gating removed from this query so valid profile rows are not suppressed.
    query: 'let itsgcodes=GRITSGControls_CL | where TimeGenerated == toscalar(GRITSGControls_CL | summarize by TimeGenerated | top 2 by TimeGenerated desc | top 1 by TimeGenerated asc | project TimeGenerated);\n GuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix  and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\r\n| project ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")),\n ["Subscription Name"]=column_ifexists("SubscriptionName_s", ""), Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'), Comments=column_ifexists("Comments_s", ""), ["ITSG Control"]=column_ifexists("itsgcode_s", ""), Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")), Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data9'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource f4 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_data11'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_data11'
    query: 'let itsgcodes=GRITSGControls_CL | summarize arg_max(TimeGenerated, *) by itsgcode_s;\nGuardrailsCompliance_CL\n| where column_ifexists("ControlName_s", "") has ctrlprefix and column_ifexists("ReportTime_s", "") == ReportTime and column_ifexists("Required_s", "") != tostring(showNonRequired)\n|join kind=leftouter (itsgcodes) on itsgcode_s\n| project  ["Item Name"]=strcat(iff(column_ifexists("Required_s", "")=="False","(R) ", "(M) "), column_ifexists("ItemName_s", "")), ["Subscription Name"] = column_ifexists("SubscriptionName_s", ""), Comments=column_ifexists("Comments_s", ""), Status=case(column_ifexists("ComplianceStatus_b", bool(null)) == true, \'✔️\', column_ifexists("ComplianceStatus_b", bool(null)) == false, \'❌\', \'➖\'),["ITSG Control"]=column_ifexists("itsgcode_s", ""), Remediation=gr_geturl(replace_string(ctrlprefix," ",""),column_ifexists("itsgcode_s", "")), Profile=iff(isnotempty(column_ifexists("Profile_d", "")), tostring(toint(column_ifexists("Profile_d", ""))), "")\n'
    functionAlias: 'gr_data11'
    functionParameters: 'ctrlprefix:string, ReportTime:string, showNonRequired:string'
    version: 2
  }
}
resource f5 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_mfa_evaluation'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_mfa_evaluation'
    query: '''
let reportTime = ReportTime;
let mfaGracePeriodDays = toint(mfaGracePeriod);
let MfaGracePeriod = mfaGracePeriodDays * 1d;
// Main supplies the culture used by the current audit's localization catalogue.
// Older callers can omit auditLocale and keep using the backend-recorded tenant locale.
let tenantLocale = toscalar(
    GR_TenantInfo_CL
    | summarize arg_max(ReportTime_s, *) by TenantDomain_s    | project Locale_s
    | take 1
);
let locale = iff(isnotempty(auditLocale), auditLocale, tenantLocale);
let localizedMessages = case(
    locale == "fr-CA", dynamic({
        "allUsersHaveMFA": "Tous les comptes d'utilisateurs natifs ont 2+ méthodes d'authentification.",
        "usersWithoutMFA": "{0} utilisateurs n'ont pas d'AMF appropriée configurée sur {1} utilisateurs totaux",
        "noUsersFound": "Aucun utilisateur trouvé",
        "evaluationError": "Erreur d'évaluation: {0}",
        "dataCollectedForAnalysis": "Données collectées pour {0} utilisateurs. L'analyse détaillée de la conformité AMF sera effectuée dans le classeur."
    }),
    dynamic({
        "allUsersHaveMFA": "Native user accounts have been identified, and all users accounts have 2+ methods of authentication enabled.",
        "usersWithoutMFA": "{0} users do not have proper MFA configured out of {1} total users",
        "noUsersFound": "No users found",
        "evaluationError": "Evaluation error: {0}",
        "dataCollectedForAnalysis": "Data collected for {0} users. Detailed MFA compliance analysis will be performed in the workbook."
    })
);
// Cross-tenant MFA trust: Check if table exists and has data
let crossTenantDataExists = toscalar(
    union isfuzzy=true (
        GuardrailsCrossTenantAccess_CL | take 1 | summarize count()
    ), (
        print count_ = 0
    )
    | summarize sum(count_) > 0
);
let crossTenantRawData = union isfuzzy=true (
    GuardrailsCrossTenantAccess_CL
    | where column_ifexists("ReportTime_s", "") == reportTime
    | extend 
        PartnerTenantId = coalesce(
            tostring(column_ifexists("PartnerTenantId_g", dynamic(null))),
            column_ifexists("PartnerTenantId_s", "")
        ),
        InboundMfaTrust = tobool(coalesce(column_ifexists("InboundTrustMfa_b", bool(null)), false)),
        HasGuestMfaPolicy = tobool(coalesce(column_ifexists("HasGuestMfaPolicy_b", bool(null)), false))
    | where isnotempty(PartnerTenantId)
    | summarize arg_max(TimeGenerated, *) by PartnerTenantId
), (
    print PartnerTenantId_s = "", InboundTrustMfa_b = false, HasGuestMfaPolicy_b = false, TimeGenerated = datetime(null)
    | where 1 == 0  // Empty result if table doesn't exist
);
let crossTenantSettings = crossTenantRawData
| extend 
    PartnerTenantId = column_ifexists("PartnerTenantId_s", ""),
    InboundMfaTrust = tobool(coalesce(column_ifexists("InboundTrustMfa_b", bool(null)), false)),
    HasGuestMfaPolicy = tobool(coalesce(column_ifexists("HasGuestMfaPolicy_b", bool(null)), false))
| where isnotempty(PartnerTenantId);
let defaultMfaTrustSetting = toscalar(
    crossTenantSettings
    | where PartnerTenantId == "default"
    | project InboundMfaTrust
    | union (print InboundMfaTrust = false)
    | take 1
);
let hasGuestMfaPolicyConfigured = toscalar(
    crossTenantSettings
    | summarize HasPolicy = max(HasGuestMfaPolicy)
    | extend HasPolicy = coalesce(HasPolicy, false)
    | project HasPolicy
);
let crossTenantFeatureEnabled = crossTenantDataExists and hasGuestMfaPolicyConfigured;
let rawUserData = GuardrailsUserRaw_CL
| extend ReportTime = column_ifexists("ReportTime_s", ""),
         guardrailsExcluded = tobool(coalesce(column_ifexists("guardrailsExcludedMfa_b", bool(null)), false)),
         agentUserExcluded = tobool(coalesce(column_ifexists("guardrailsExcludedAgentUser_b", bool(null)), false)),
         bookingsMailboxExcluded = tobool(coalesce(column_ifexists("guardrailsExcludedBookingsMailbox_b", bool(null)), false)),
         userType = column_ifexists("userType_s", ""),
         homeTenantId = column_ifexists("homeTenantId_g", "")
| where ReportTime == reportTime
// Accounts Microsoft services create on demand. They cannot register MFA and cannot carry the exclusion attribute.
| extend systemAccountExcluded = agentUserExcluded or bookingsMailboxExcluded
// new logic for created Date
| extend CreatedDateTime_t = iff(isnull(createdDateTime_t), now(), todatetime(createdDateTime_t));
let excludedUsers = rawUserData
| where guardrailsExcluded == true;
let excludedAgentUsers = rawUserData
| where guardrailsExcluded == false and agentUserExcluded == true;
let excludedBookingsMailboxes = rawUserData
| where guardrailsExcluded == false and bookingsMailboxExcluded == true;
let externalUsers = rawUserData
| where guardrailsExcluded == false
| where systemAccountExcluded == false
| where systemAccountExcluded == false
| where homeTenantResolved_b == true
| where isnotempty(homeTenantId);
let internalUsers = rawUserData
| where guardrailsExcluded == false
| where systemAccountExcluded == false
| where systemAccountExcluded == false
| where homeTenantResolved_b == false or isempty(homeTenantId);
// Match each externally authenticated user to their home tenant's MFA trust setting (only if feature is enabled)
let externalUsersWithTrustInfo = externalUsers
| extend userHomeTenantId = tostring(homeTenantId)
| join kind=leftouter (
    crossTenantSettings
    | project PartnerTenantId, InboundMfaTrust
) on $left.userHomeTenantId == $right.PartnerTenantId
| extend 
    effectiveMfaTrust = iff(crossTenantFeatureEnabled, coalesce(InboundMfaTrust, defaultMfaTrustSetting, false), false),
    shouldExcludeExternalUser = iff(crossTenantFeatureEnabled,
        hasGuestMfaPolicyConfigured and coalesce(InboundMfaTrust, defaultMfaTrustSetting, false), 
        false);
let externalUsersToExclude = externalUsersWithTrustInfo
| where shouldExcludeExternalUser == true;
let externalUsersToEvaluate = externalUsersWithTrustInfo
| where shouldExcludeExternalUser == false
| project-away PartnerTenantId, InboundMfaTrust, effectiveMfaTrust, shouldExcludeExternalUser, userHomeTenantId;
let excludedExternalUserCount = toscalar(externalUsersToExclude | summarize count());
let userData = union internalUsers, externalUsersToEvaluate;
// users within grace
let usersWithinGrace = userData
| extend gracePeriodEnd = CreatedDateTime_t + MfaGracePeriod
| where now() < gracePeriodEnd;
let gracePeriodCount = toscalar(usersWithinGrace | summarize count());
let userDataFiltered = userData
| extend gracePeriodEnd = CreatedDateTime_t + MfaGracePeriod
| extend isWithinGracePeriod = now() < gracePeriodEnd
| where isWithinGracePeriod == false;
let validSystemMethods = dynamic(["Fido2", "HardwareOTP"]);
let validMfaMethods = dynamic(["microsoftAuthenticatorPush", "mobilePhone", "softwareOneTimePasscode", "hardwareOneTimePasscode", "passKeyDeviceBound", "windowsHelloForBusiness", "fido2SecurityKey", "passKeyDeviceBoundAuthenticator", "passKeyDeviceBoundWindowsHello", "temporaryAccessPass"]);
let mfaAnalysis = userDataFiltered
| extend 
    sysPreferredValue = column_ifexists("systemPreferredAuthenticationMethods_s", ""),
    methodsRegisteredValue = column_ifexists("methodsRegistered_s", ""),
    isSystemPreferredEnabled = tobool(column_ifexists("isSystemPreferredAuthenticationMethodEnabled_b", "false"))
| extend
    systemPreferredMethodsArray = iff(
        isnotempty(sysPreferredValue) and sysPreferredValue startswith "[",
        parse_json(sysPreferredValue),
        iff(isnotempty(sysPreferredValue), pack_array(sysPreferredValue), dynamic([]))
    ),
    methodsRegisteredArray = iff(isnotempty(methodsRegisteredValue), parse_json(methodsRegisteredValue), dynamic([]))
| extend
    hasValidSystemPreferred = iff(
        isSystemPreferredEnabled == true and isnotempty(systemPreferredMethodsArray),
        array_length(set_intersect(systemPreferredMethodsArray, validSystemMethods)) > 0,
        false
    ),
    hasMfaRegistered = tobool(column_ifexists("isMfaRegistered_b", "false"))
| extend
    validMfaMethodsCount = iff(
        hasMfaRegistered == true and isnotempty(methodsRegisteredArray),
        array_length(set_intersect(methodsRegisteredArray, validMfaMethods)),
        0
    )
| extend
    isMfaCompliant = hasValidSystemPreferred or (hasMfaRegistered == true and validMfaMethodsCount >= 1);
let summary = mfaAnalysis
| summarize 
    TotalUsers = count(),
    CompliantUsers = countif(isMfaCompliant == true),
    NonCompliantUsers = countif(isMfaCompliant == false) 
| extend 
    IsCompliant = NonCompliantUsers == 0,
    Comments = case(
        TotalUsers == 0, localizedMessages["noUsersFound"],
        NonCompliantUsers == 0, localizedMessages["allUsersHaveMFA"],
        NonCompliantUsers > 0, strcat(
            iff(locale == "fr-CA", 
                strcat(tostring(NonCompliantUsers), " utilisateurs n'ont pas d'AMF appropriée configurée sur ", tostring(TotalUsers), " utilisateurs totaux"),
                strcat(tostring(NonCompliantUsers), " users do not have proper MFA configured out of ", tostring(TotalUsers), " total users")
            ), 
            iff(locale == "fr-CA",
                strcat(" (", tostring(NonCompliantUsers), " non conformes, ", tostring(CompliantUsers), " conformes)"),
                strcat(" (", tostring(NonCompliantUsers), " non-compliant, ", tostring(CompliantUsers), " compliant)"))
        ),
        iff(locale == "fr-CA", "Erreur inconnue", "Unknown error")
    );
let excludedCount = toscalar(excludedUsers | summarize count());
let excludedAgentUserCount = toscalar(excludedAgentUsers | summarize count());
let excludedBookingsMailboxCount = toscalar(excludedBookingsMailboxes | summarize count());
let finalSummary = summary
| extend Comments = iff(coalesce(excludedCount, 0) > 0,
        strcat(Comments, "; ", iff(locale == "fr-CA",
            strcat("Exclusion de ", tostring(coalesce(excludedCount, 0)), " comptes de service via l'attribut de sécurité GCCloudGuardrails.ExcludeFromMFA"),
            strcat("Excluded ", tostring(coalesce(excludedCount, 0)), " service accounts via GCCloudGuardrails.ExcludeFromMFA custom security attribute"))),
        Comments)
| extend Comments = iff(coalesce(excludedAgentUserCount, 0) > 0,
        strcat(Comments, "; ", iff(locale == "fr-CA",
            strcat("Exclusion de ", tostring(coalesce(excludedAgentUserCount, 0)), " comptes d'utilisateur Agent ID, qui ne peuvent pas enregistrer d'AMF"),
            strcat("Excluded ", tostring(coalesce(excludedAgentUserCount, 0)), " Agent ID user accounts, which cannot register MFA"))),
        Comments)
| extend Comments = iff(coalesce(excludedBookingsMailboxCount, 0) > 0,
        strcat(Comments, "; ", iff(locale == "fr-CA",
            strcat("Exclusion de ", tostring(coalesce(excludedBookingsMailboxCount, 0)), " boîtes aux lettres de planification Microsoft Bookings, qui ne peuvent pas enregistrer d'AMF"),
            strcat("Excluded ", tostring(coalesce(excludedBookingsMailboxCount, 0)), " Microsoft Bookings scheduling mailboxes, which cannot register MFA"))),
        Comments)
| extend Comments = iff(crossTenantFeatureEnabled and excludedExternalUserCount > 0,
        strcat(Comments, "; ", iff(locale == "fr-CA",
            strcat("Exclusion de ", tostring(excludedExternalUserCount), " comptes externes avec confiance AMF inter-locataire et politique d'accès conditionnel"),
            strcat("Excluded ", tostring(excludedExternalUserCount), " externally authenticated accounts with cross-tenant MFA trust and conditional access policy"))),
        Comments)
| extend Comments = iff(gracePeriodCount > 0,
        strcat(Comments, "; ", iff(locale == "fr-CA",
            strcat("Exclusion de ", tostring(gracePeriodCount), " utilisateurs dans la période de grâce AMF de ", tostring(mfaGracePeriodDays), " jours"),
            strcat("Excluded ", tostring(gracePeriodCount), " Users as they are within the ", tostring(mfaGracePeriodDays), " Days MFA Grace Period"))),
        Comments);
finalSummary
| project 
    ControlName = iff(locale == "fr-CA", "GUARDRAIL 1: PROTÉGER LES COMPTES ET LES IDENTITÉS DES UTILISATEURS", "GUARDRAIL 1: PROTECT USER ACCOUNTS AND IDENTITIES"),
    ItemName = iff(locale == "fr-CA", "Vérification de l'AMF de tous les comptes d'utilisateurs infonuagiques", "All Cloud User Accounts MFA Check"),
    ReportTime = reportTime,
    ComplianceStatus = IsCompliant,
    Comments = Comments,
    itsgcode = "IA2(1)",
    TimeGenerated = now()
'''
    functionAlias: 'gr_mfa_evaluation'
    functionParameters: 'ReportTime:string, mfaGracePeriod:string, auditLocale:string = ""'
    version: 2
  }
}

resource f6 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_non_mfa_users'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_non_mfa_users'
    query: '''
let reportTime = ReportTime;
let mfaGracePeriodDays = toint(mfaGracePeriod);
let MfaGracePeriod = mfaGracePeriodDays * 1d;
// Workbooks select the language of these query-generated messages explicitly. Other
// callers can omit workbookLocale to keep the existing tenant-locale behavior.
let tenantLocale = toscalar(
    GR_TenantInfo_CL
    | summarize arg_max(ReportTime_s, *) by TenantDomain_s
    | project Locale_s
    | take 1
);
let locale = iff(isnotempty(workbookLocale), workbookLocale, tenantLocale);
let localizedMessages = case(
    locale == "fr-CA", dynamic({
        "systemPreferred": "Authentification préférée du système : ",
        "mfaRegistered": "AMF enregistrée avec les méthodes : ",
        "onlyOneMethod": "Seulement 1 méthode AMF trouvée : ",
        "atLeastTwoRequired": ". Au moins 2 requises.",
        "noValidMethods": "Aucune méthode AMF valide trouvée. Au moins 2 requises.",
        "noMfaConfigured": "Aucune AMF configurée",
        "noMfaConfiguredGrace": "Aucune AMF configurée. L'utilisateur est dans la période de grâce",
        "neverSignedIn": "Jamais connecté",
        "noNonCompliantUsers": "Aucun utilisateur non conforme trouvé"
    }),
    dynamic({
        "systemPreferred": "System preferred authentication: ",
        "mfaRegistered": "MFA registered with methods: ",
        "onlyOneMethod": "Only 1 MFA method found: ",
        "atLeastTwoRequired": ". At least 2 required.",
        "noValidMethods": "No valid MFA methods found. At least 2 required.",
        "noMfaConfigured": "No MFA configured",
        "noMfaConfiguredGrace": "No MFA configured. User is within the grace period",
        "neverSignedIn": "Never Signed In",
        "noNonCompliantUsers": "No non-compliant users found"
    })
);
// Cross-tenant MFA trust: Check if table exists and has data
let crossTenantDataExists = toscalar(
    union isfuzzy=true (
        GuardrailsCrossTenantAccess_CL | take 1 | summarize count()
    ), (
        print count_ = 0
    )
    | summarize sum(count_) > 0
);
let crossTenantRawData = union isfuzzy=true (
    GuardrailsCrossTenantAccess_CL
    | where column_ifexists("ReportTime_s", "") == reportTime
    | extend 
        PartnerTenantId = coalesce(
            tostring(column_ifexists("PartnerTenantId_g", dynamic(null))),
            column_ifexists("PartnerTenantId_s", "")
        ),
        InboundMfaTrust = tobool(coalesce(column_ifexists("InboundTrustMfa_b", bool(null)), false)),
        HasGuestMfaPolicy = tobool(coalesce(column_ifexists("HasGuestMfaPolicy_b", bool(null)), false))
    | where isnotempty(PartnerTenantId)
    | summarize arg_max(TimeGenerated, *) by PartnerTenantId
), (
    print PartnerTenantId_s = "", InboundTrustMfa_b = false, HasGuestMfaPolicy_b = false, TimeGenerated = datetime(null)
    | where 1 == 0  // Empty result if table doesn't exist
);
let crossTenantSettings = crossTenantRawData
| extend 
    PartnerTenantId = column_ifexists("PartnerTenantId_s", ""),
    InboundMfaTrust = tobool(coalesce(column_ifexists("InboundTrustMfa_b", bool(null)), false)),
    HasGuestMfaPolicy = tobool(coalesce(column_ifexists("HasGuestMfaPolicy_b", bool(null)), false))
| where isnotempty(PartnerTenantId);
let defaultMfaTrustSetting = toscalar(
    crossTenantSettings
    | where PartnerTenantId == "default"
    | project InboundMfaTrust
    | union (print InboundMfaTrust = false)
    | take 1
);
let hasGuestMfaPolicyConfigured = toscalar(
    crossTenantSettings
    | summarize HasPolicy = max(HasGuestMfaPolicy)
    | extend HasPolicy = coalesce(HasPolicy, false)
    | project HasPolicy
);
let crossTenantFeatureEnabled = crossTenantDataExists and hasGuestMfaPolicyConfigured;
let userData = GuardrailsUserRaw_CL
| extend ReportTime = column_ifexists("ReportTime_s", ""),
         guardrailsExcluded = tobool(coalesce(column_ifexists("guardrailsExcludedMfa_b", bool(null)), false)),
         agentUserExcluded = tobool(coalesce(column_ifexists("guardrailsExcludedAgentUser_b", bool(null)), false)),
         bookingsMailboxExcluded = tobool(coalesce(column_ifexists("guardrailsExcludedBookingsMailbox_b", bool(null)), false)),
         userType = column_ifexists("userType_s", ""),
         homeTenantId = column_ifexists("homeTenantId_g", "")
| where ReportTime == reportTime
| where guardrailsExcluded == false
// Agent ID users and Bookings scheduling mailboxes cannot register MFA, so they are not remediable findings.
| where agentUserExcluded == false and bookingsMailboxExcluded == false
| extend CreatedDateTime_t = iff(isnull(createdDateTime_t), now(), todatetime(createdDateTime_t));
let validSystemMethods = dynamic(["Fido2", "HardwareOTP"]);
let validMfaMethods = dynamic(["microsoftAuthenticatorPush", "mobilePhone", "softwareOneTimePasscode", "hardwareOneTimePasscode", "passKeyDeviceBound", "windowsHelloForBusiness", "fido2SecurityKey", "passKeyDeviceBoundAuthenticator", "passKeyDeviceBoundWindowsHello", "temporaryAccessPass"]);
let mfaAnalysis = userData
| extend gracePeriodEnd = CreatedDateTime_t + MfaGracePeriod
| extend isWithinGracePeriod = now() < gracePeriodEnd
| extend 
    sysPreferredValue = column_ifexists("systemPreferredAuthenticationMethods_s", ""),
    methodsRegisteredValue = column_ifexists("methodsRegistered_s", ""),
    isSystemPreferredEnabled = tobool(column_ifexists("isSystemPreferredAuthenticationMethodEnabled_b", "false"))
| extend
    systemPreferredMethodsArray = iff(
        isnotempty(sysPreferredValue) and sysPreferredValue startswith "[",
        parse_json(sysPreferredValue),
        iff(isnotempty(sysPreferredValue), pack_array(sysPreferredValue), dynamic([]))
    ),
    methodsRegisteredArray = iff(isnotempty(methodsRegisteredValue), parse_json(methodsRegisteredValue), dynamic([]))
| extend
    hasValidSystemPreferred = iff(
        isSystemPreferredEnabled == true and isnotempty(systemPreferredMethodsArray),
        array_length(set_intersect(systemPreferredMethodsArray, validSystemMethods)) > 0,
        false
    ),
    hasMfaRegistered = tobool(column_ifexists("isMfaRegistered_b", "false"))
| extend
    validMfaMethodsCount = iff(
        hasMfaRegistered == true and isnotempty(methodsRegisteredArray),
        array_length(set_intersect(methodsRegisteredArray, validMfaMethods)),
        0
    )
| extend
    isMfaCompliant = hasValidSystemPreferred or (hasMfaRegistered == true and validMfaMethodsCount >= 1),
    complianceReason = case(
        hasValidSystemPreferred, strcat(tostring(localizedMessages["systemPreferred"]), strcat_array(set_intersect(systemPreferredMethodsArray, validSystemMethods), ", ")),
        hasMfaRegistered == true and validMfaMethodsCount >= 1, strcat(tostring(localizedMessages["mfaRegistered"]), strcat_array(set_intersect(methodsRegisteredArray, validMfaMethods), ", ")),
        hasMfaRegistered == true and validMfaMethodsCount == 0, tostring(localizedMessages["noValidMethods"]),
        hasMfaRegistered == false and isWithinGracePeriod == true, tostring(localizedMessages["noMfaConfiguredGrace"]),
        tostring(localizedMessages["noMfaConfigured"])
    );
let nonCompliantUsers = mfaAnalysis
// | where isWithinGracePeriod == false
| where isMfaCompliant == false
| extend userHomeTenantId = tostring(homeTenantId)
| join kind=leftouter (
    crossTenantSettings
    | project PartnerTenantId, InboundMfaTrust
) on $left.userHomeTenantId == $right.PartnerTenantId
| extend 
    effectiveMfaTrust = iff(crossTenantFeatureEnabled, coalesce(InboundMfaTrust, defaultMfaTrustSetting, false), false),
    shouldExcludeExternalUser = iff(crossTenantFeatureEnabled and isnotempty(homeTenantId),
        hasGuestMfaPolicyConfigured and coalesce(InboundMfaTrust, defaultMfaTrustSetting, false),
        false)
| where shouldExcludeExternalUser == false
| sort by signInActivity_lastSignInDateTime_t
| project 
    DisplayName = column_ifexists("displayName_s", ""), 
    UserPrincipalName = column_ifexists("userPrincipalName_s", ""), 
    UserType = column_ifexists("userType_s", ""), 
    CreatedTimeRaw = column_ifexists("createdDateTime_t", datetime(null)), 
    LastSignInRaw = column_ifexists("signInActivity_lastSignInDateTime_t", datetime(null)),
    Comments = complianceReason
| extend CreatedTime = iff(isnull(CreatedTimeRaw), "N/A", format_datetime(CreatedTimeRaw, 'yyyy-MM-dd HH:mm:ss')),
        LastSignIn = iff(isnull(LastSignInRaw), tostring(localizedMessages["neverSignedIn"]), format_datetime(LastSignInRaw, 'yyyy-MM-dd HH:mm:ss'))
| project DisplayName, UserPrincipalName, UserType, CreatedTime, LastSignIn, Comments
| take 100;
union
(
    nonCompliantUsers
),
(
    nonCompliantUsers
    | summarize count() 
    | where count_ == 0
    | project 
        DisplayName = "N/A", 
        UserPrincipalName = "N/A", 
        UserType = "N/A", 
        CreatedTime = "N/A", 
        LastSignIn = "N/A",
        Comments = tostring(localizedMessages["noNonCompliantUsers"])
)
'''
    functionAlias: 'gr_non_mfa_users'
    functionParameters: 'ReportTime:string, mfaGracePeriod:string, workbookLocale:string = ""'
    version: 2
  }
}
resource guarrailsWorkbooks 'Microsoft.Insights/workbooks@2021-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  location: location
  tags: mandatoryTags
  kind: 'shared'
  name: guid('guardrails')
  properties:{
    displayName: 'Guardrails'
    serializedData: wbConfig
    version: mandatoryTags.ReleaseVersion
    category: 'workbook'
    sourceId: guardrailsLogAnalytics.id
  }
}

// Keep the existing English workbook ID, including saved links and access assignments.
// The additional French workbook is created or refreshed by the same install/update
// switches and uses the same workspace and MFA grace-period setting as the English one.
// Use the same mandatory tags and release version so the French resource also satisfies
// the deployment's tag policy, which requires these tags on top-level resources.
resource guardrailsWorkbookFr 'Microsoft.Insights/workbooks@2021-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  location: location
  tags: mandatoryTags
  kind: 'shared'
  name: guid('guardrails-fr')
  properties: {
    displayName: 'Mesures de protection'
    serializedData: wbConfigFr
    version: mandatoryTags.ReleaseVersion
    category: 'workbook'
    sourceId: guardrailsLogAnalytics.id
  }
}

resource grSummaryByPrefix 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - TimeWindowHours: lookback window in hours
    //  - showNonRequired: string toggle; when "False", only mandatory (Required_s == "True")
    query: 'let base = GuardrailsCompliance_CL\n| where column_ifexists("ReportTime_s","") == ReportTime\n| where column_ifexists("ControlName_s","") has Guardrail\n| where isempty(showIfRequired) or column_ifexists("Required_s","") == tostring(showIfRequired);\nbase\n| extend ComplianceStatus = column_ifexists("ComplianceStatus_b", bool(null))\n| summarize TotalControls = count(), NonCompliantItems = countif(ComplianceStatus == false), UnknownItems = countif(isnull(ComplianceStatus))\n| extend HasNonCompliance = NonCompliantItems > 0\n| extend Status = iff(HasNonCompliance, "❌", "✔️")\n| project Guardrail, ["Total # Items"]=TotalControls, ["NonCompliant Items"]=NonCompliantItems, ["Unknown Items"]=UnknownItems, Status'
    functionAlias: 'gr_summary_by_prefix'
    functionParameters: 'Guardrail:string, ReportTime:string, showIfRequired:string'
    version: 2 
  }
}
resource grSummaryByPrefixa 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix_a'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix_a'
    // KQL function: summarize per Guardrail, nonCompliant number includes both mandatory and recommended controls, but status only reflects mandatory controls
    query: 'let base = GuardrailsCompliance_CL\n| where column_ifexists("ReportTime_s","") == ReportTime\n| where column_ifexists("ControlName_s","") has Guardrail\n| where isempty(showIfRequired) or column_ifexists("Required_s","") == tostring(showIfRequired);\nbase\n| extend ComplianceStatus = column_ifexists("ComplianceStatus_b", bool(null))\n| summarize TotalControls = count(), NonCompliantItems = countif(ComplianceStatus == false), NonCompliantItems1 = countif(ComplianceStatus == false  and column_ifexists("Required_s","") == "True"), UnknownItems = countif(isnull(ComplianceStatus))\n| extend HasNonCompliance = NonCompliantItems1 > 0\n| extend Status = iff(HasNonCompliance, "❌", "✔️")\n| project Guardrail, ["Total # Items"]=TotalControls, ["NonCompliant Items"]=NonCompliantItems, ["Unknown Items"]=UnknownItems, Status'
    functionAlias: 'gr_summary_by_prefix_a'
    functionParameters: 'Guardrail:string, ReportTime:string, showIfRequired:string'
    version: 2 
  }
}
resource grSummaryByPrefix3 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix3'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix3'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - TimeWindowHours: lookback window in hours
    //  - showNonRequired: string toggle; when "False", only mandatory (Required_s == "True")
    // Profile gating removed from this query to keep summary totals aligned to emitted rows.
    query: 'let base = GuardrailsCompliance_CL\n| where column_ifexists("ReportTime_s","") == ReportTime\n| where column_ifexists("ControlName_s","") has Guardrail\n| where isempty(showIfRequired) or column_ifexists("Required_s","") == tostring(showIfRequired);\nbase\n| extend ComplianceStatus = column_ifexists("ComplianceStatus_b", bool(null))\n| summarize TotalControls = count(), NonCompliantItems = countif(ComplianceStatus == false), UnknownItems = countif(isnull(ComplianceStatus))\n| extend HasNonCompliance = NonCompliantItems > 0\n| extend Status = iff(HasNonCompliance, "❌", "✔️")\n| project Guardrail, ["Total # Items"]=TotalControls, ["NonCompliant Items"]=NonCompliantItems, ["Unknown Items"]=UnknownItems, Status'
    functionAlias: 'gr_summary_by_prefix3'
    functionParameters: 'Guardrail:string, ReportTime:string, showIfRequired:string'
    version: 2 
  }
}
resource grSummaryByPrefix3a 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix3a'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix3a'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - TimeWindowHours: lookback window in hours
    //  - showNonRequired: string toggle; when "False", only mandatory (Required_s == "True")
    // status only reflects mandatory controls
    // Profile gating removed from this query to keep summary totals aligned to emitted rows.
    query: 'let base = GuardrailsCompliance_CL\n| where column_ifexists("ReportTime_s","") == ReportTime\n| where column_ifexists("ControlName_s","") has Guardrail\n| where isempty(showIfRequired) or column_ifexists("Required_s","") == tostring(showIfRequired);\nbase\n| extend ComplianceStatus = column_ifexists("ComplianceStatus_b", bool(null))\n| summarize TotalControls = count(), NonCompliantItems = countif(ComplianceStatus == false), NonCompliantItems1 = countif(ComplianceStatus == false and column_ifexists("Required_s","") == "True"), UnknownItems = countif(isnull(ComplianceStatus))\n| extend HasNonCompliance = NonCompliantItems1 > 0\n| extend Status = iff(HasNonCompliance, "❌", "✔️")\n| project Guardrail, ["Total # Items"]=TotalControls, ["NonCompliant Items"]=NonCompliantItems, ["Unknown Items"]=UnknownItems, Status'
    functionAlias: 'gr_summary_by_prefix3a'
    functionParameters: 'Guardrail:string, ReportTime:string, showIfRequired:string'
    version: 2 
  }
}
resource grSummaryByPrefix56 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix56'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix56'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - TimeWindowHours: lookback window in hours
    //  - showNonRequired: string toggle; when "False", only mandatory (Required_s == "True")
    // Profile gating removed from this query to keep summary totals aligned to emitted rows.
    query: 'let base = GuardrailsCompliance_CL\n| where column_ifexists("ReportTime_s","") == ReportTime\n| where column_ifexists("ControlName_s","") has Guardrail\n| where isempty(showIfRequired) or column_ifexists("Required_s","") == tostring(showIfRequired);\nbase\n| extend ComplianceStatus = column_ifexists("ComplianceStatus_b", bool(null))\n| summarize TotalControls = count(), NonCompliantItems = countif(ComplianceStatus == false), UnknownItems = countif(isnull(ComplianceStatus))\n| extend HasNonCompliance = NonCompliantItems > 0\n| extend Status = iff(HasNonCompliance, "❌", "✔️")\n| project Guardrail, ["Total # Items"]=TotalControls, ["NonCompliant Items"]=NonCompliantItems, ["Unknown Items"]=UnknownItems, Status'
    functionAlias: 'gr_summary_by_prefix56'
    functionParameters: 'Guardrail:string, ReportTime:string, showIfRequired:string'
    version: 2 
  }
}
resource grSummaryByPrefix56a 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix56a'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix56a'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - TimeWindowHours: lookback window in hours
    //  - showNonRequired: string toggle; when "False", only mandatory (Required_s == "True")
    // status only reflects mandatory controls
    // Profile gating removed from this query to keep summary totals aligned to emitted rows.
    query: 'let base = GuardrailsCompliance_CL\n| where column_ifexists("ReportTime_s","") == ReportTime\n| where column_ifexists("ControlName_s","") has Guardrail\n| where isempty(showIfRequired) or column_ifexists("Required_s","") == tostring(showIfRequired);\nbase\n| extend ComplianceStatus = column_ifexists("ComplianceStatus_b", bool(null))\n| summarize TotalControls = count(), NonCompliantItems = countif(ComplianceStatus == false), NonCompliantItems1 = countif(ComplianceStatus == false and column_ifexists("Required_s","") == "True"), UnknownItems = countif(isnull(ComplianceStatus))\n| extend HasNonCompliance = NonCompliantItems1 > 0\n| extend Status = iff(HasNonCompliance, "❌", "✔️")\n| project Guardrail, ["Total # Items"]=TotalControls, ["NonCompliant Items"]=NonCompliantItems, ["Unknown Items"]=UnknownItems, Status'
    functionAlias: 'gr_summary_by_prefix56a'
    functionParameters: 'Guardrail:string, ReportTime:string, showIfRequired:string'
    version: 2 
  }
}
resource grSummaryByPrefixAll 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix_all'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix_all'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - showIfRequired: string toggle; when "False", only mandatory (Required_s == "True")
    query: '''
union
    gr_summary_by_prefix("GUARDRAIL 1", ReportTime, showIfRequired),
    gr_summary_by_prefix("GUARDRAIL 2", ReportTime, showIfRequired),
    gr_summary_by_prefix3("GUARDRAIL 3", ReportTime, showIfRequired),
    gr_summary_by_prefix("GUARDRAIL 4", ReportTime, showIfRequired),
    gr_summary_by_prefix56("GUARDRAIL 5", ReportTime, showIfRequired),
    gr_summary_by_prefix56("GUARDRAIL 6", ReportTime, showIfRequired),
    gr_summary_by_prefix3("GUARDRAIL 7", ReportTime, showIfRequired),
    gr_summary_by_prefix("GUARDRAIL 8", ReportTime, showIfRequired),
    gr_summary_by_prefix3("GUARDRAIL 9", ReportTime, showIfRequired),
    gr_summary_by_prefix3("GUARDRAIL 10", ReportTime, showIfRequired),
    gr_summary_by_prefix3("GUARDRAIL 11", ReportTime, showIfRequired),
    gr_summary_by_prefix("GUARDRAIL 12", ReportTime, showIfRequired),
    gr_summary_by_prefix3("GUARDRAIL 13", ReportTime, showIfRequired)
| order by toint(extract(@"\d+", 0, Guardrail)) asc
'''
    functionAlias: 'gr_summary_by_prefix_all'
    functionParameters: 'ReportTime:string, showIfRequired:string'
    version: 2
  }
}
resource grSummaryByPrefixAlla 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_by_prefix_alla'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_by_prefix_alla'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - showIfRequired: string toggle; when "False", only mandatory (Required_s == "True")
    // status only reflects mandatory controls
    query: '''
union
    gr_summary_by_prefix_a("GUARDRAIL 1", ReportTime, showIfRequired),
    gr_summary_by_prefix_a("GUARDRAIL 2", ReportTime, showIfRequired),
    gr_summary_by_prefix3a("GUARDRAIL 3", ReportTime, showIfRequired),
    gr_summary_by_prefix_a("GUARDRAIL 4", ReportTime, showIfRequired),
    gr_summary_by_prefix56a("GUARDRAIL 5", ReportTime, showIfRequired),
    gr_summary_by_prefix56a("GUARDRAIL 6", ReportTime, showIfRequired),
    gr_summary_by_prefix3a("GUARDRAIL 7", ReportTime, showIfRequired),
    gr_summary_by_prefix_a("GUARDRAIL 8", ReportTime, showIfRequired),
    gr_summary_by_prefix3a("GUARDRAIL 9", ReportTime, showIfRequired),
    gr_summary_by_prefix3a("GUARDRAIL 10", ReportTime, showIfRequired),
    gr_summary_by_prefix3a("GUARDRAIL 11", ReportTime, showIfRequired),
    gr_summary_by_prefix_a("GUARDRAIL 12", ReportTime, showIfRequired),
    gr_summary_by_prefix3a("GUARDRAIL 13", ReportTime, showIfRequired)
| order by toint(extract(@"\d+", 0, Guardrail)) asc
'''
    functionAlias: 'gr_summary_by_prefix_alla'
    functionParameters: 'ReportTime:string, showIfRequired:string'
    version: 2
  }
}
resource grSummaryAll 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_all'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_all'
    // KQL function: summarize for all Guardrail (e.g., GR1, GR2, ...)
    // status only reflects mandatory controls
    query: '''
union isfuzzy=true
  (gr_summary_by_prefix_a("GUARDRAIL 1",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix_a("GUARDRAIL 2",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix3a("GUARDRAIL 3", ReportTime, showIfRequired)),
  (gr_summary_by_prefix_a("GUARDRAIL 4",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix56a("GUARDRAIL 5", ReportTime, showIfRequired)),
  (gr_summary_by_prefix56a("GUARDRAIL 6", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3a("GUARDRAIL 7", ReportTime, showIfRequired)),
  (gr_summary_by_prefix_a("GUARDRAIL 8",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix3a("GUARDRAIL 9", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3a("GUARDRAIL 10", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3a("GUARDRAIL 11", ReportTime, showIfRequired)),
  (gr_summary_by_prefix_a("GUARDRAIL 12", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3a("GUARDRAIL 13", ReportTime, showIfRequired))
| project
    TotalControls_norm     = tolong(column_ifexists("TotalControls",      column_ifexists("Total # Items", 0))),
    NonCompliantItems_norm = tolong(column_ifexists("NonCompliantItems",  column_ifexists("NonCompliant Items", 0))),
    UnknownItems_norm      = tolong(column_ifexists("UnknownItems",       column_ifexists("Unknown Items", 0)))
| summarize
    TotalControls     = sum(TotalControls_norm),
    NonCompliantItems = sum(NonCompliantItems_norm),
    UnknownItems      = sum(UnknownItems_norm)
| extend HasNonCompliance = NonCompliantItems > 0
| extend Status = iff(HasNonCompliance, "❌", "✔️")
| project ["Guardrail"] = "All Guardrails",
         ["Total # Items"] = TotalControls,
         ["NonCompliant Items"] = NonCompliantItems,
         ["Unknown Items"] = UnknownItems,
         Status
'''


    functionAlias: 'gr_summary_all'
    functionParameters: 'ReportTime:string, showIfRequired:string'
    version: 2
  }
}
resource grSummaryMandatory 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_mandatory'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_mandatory'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - showIfRequired: string toggle; when "False", only mandatory (Required_s == "True")
    query: '''
union isfuzzy=true
  (gr_summary_by_prefix("GUARDRAIL 1",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 2",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 3", ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 4",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix56("GUARDRAIL 5", ReportTime, showIfRequired)),
  (gr_summary_by_prefix56("GUARDRAIL 6", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 7", ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 8",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 9", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 10", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 11", ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 12", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 13", ReportTime, showIfRequired))
| project
    TotalControls_norm     = tolong(column_ifexists("TotalControls",      column_ifexists("Total # Items", 0))),
    NonCompliantItems_norm = tolong(column_ifexists("NonCompliantItems",  column_ifexists("NonCompliant Items", 0))),
    UnknownItems_norm      = tolong(column_ifexists("UnknownItems",       column_ifexists("Unknown Items", 0)))
| summarize
    TotalControls     = sum(TotalControls_norm),
    NonCompliantItems = sum(NonCompliantItems_norm),
    UnknownItems      = sum(UnknownItems_norm)
| extend HasNonCompliance = NonCompliantItems > 0
| extend Status = iff(HasNonCompliance, "❌", "✔️")
| project ["Guardrail"] = "Mandatory Guardrails",
         ["Total # Items"] = TotalControls,
         ["NonCompliant Items"] = NonCompliantItems,
         ["Unknown Items"] = UnknownItems,
         Status
'''


    functionAlias: 'gr_summary_mandatory'
    functionParameters: 'ReportTime:string, showIfRequired:string'
    version: 2
  }
}
resource grSummaryRecommended 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary_recommended'
  parent: guardrailsLogAnalytics

  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary_recommended'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - showIfRequired: string toggle; when "False", only mandatory (Required_s == "True")
    query: '''
union isfuzzy=true
  (gr_summary_by_prefix("GUARDRAIL 1",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 2",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 3", ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 4",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix56("GUARDRAIL 5", ReportTime, showIfRequired)),
  (gr_summary_by_prefix56("GUARDRAIL 6", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 7", ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 8",  ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 9", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 10", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 11", ReportTime, showIfRequired)),
  (gr_summary_by_prefix("GUARDRAIL 12", ReportTime, showIfRequired)),
  (gr_summary_by_prefix3("GUARDRAIL 13", ReportTime, showIfRequired))
| project
    TotalControls_norm     = tolong(column_ifexists("TotalControls",      column_ifexists("Total # Items", 0))),
    NonCompliantItems_norm = tolong(column_ifexists("NonCompliantItems",  column_ifexists("NonCompliant Items", 0))),
    UnknownItems_norm      = tolong(column_ifexists("UnknownItems",       column_ifexists("Unknown Items", 0)))
| summarize
    TotalControls     = sum(TotalControls_norm),
    NonCompliantItems = sum(NonCompliantItems_norm),
    UnknownItems      = sum(UnknownItems_norm)
| extend HasNonCompliance = NonCompliantItems > 0
| extend Status = iff(HasNonCompliance, "❌", "✔️")
| project ["Guardrail"] = "Recommended Guardrails",
         ["Total # Items"] = TotalControls,
         ["NonCompliant Items"] = NonCompliantItems,
         ["Unknown Items"] = UnknownItems,
         Status
'''


    functionAlias: 'gr_summary_recommended'
    functionParameters: 'ReportTime:string, showIfRequired:string'
    version: 2
  }
}
resource grSummary 'Microsoft.OperationalInsights/workspaces/savedSearches@2020-08-01' = if ((deployLAW && newDeployment) || updateWorkbook || updateCoreResources) {
  name: 'gr_summary'
  parent: guardrailsLogAnalytics
  properties: {
    category: 'gr_functions'
    displayName: 'gr_summary'
    // KQL function: summarize per Guardrail (e.g., GR1, GR2, ...)
    // Parameters:
    //  - ReportTime: exact report timestamp (string) to match records
    //  - showIfRequired: string toggle; when "False", only mandatory (Required_s == "True")
    query: '''
union
    gr_summary_all(ReportTime, ""),
    gr_summary_mandatory(ReportTime, true),
    gr_summary_recommended(ReportTime, false)
'''
    functionAlias: 'gr_summary'
    functionParameters: 'ReportTime:string'
    version: 2
  }
}
#disable-next-line BCP318
output logAnalyticsWorkspaceId string = guardrailsLogAnalytics.properties.customerId 
#disable-next-line BCP318
output logAnalyticsResourceId string = guardrailsLogAnalytics.id
