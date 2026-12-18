// Use the official mandatory values so this resource satisfies tag enforcement.
param mandatoryTags object
param storageAccountName string
param location string
param containername string
 
resource guardrailsStorage 'Microsoft.Storage/storageAccounts@2021-06-01' = {
  name: storageAccountName
  tags: mandatoryTags
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    allowBlobPublicAccess: false
    allowCrossTenantReplication: false
    // Use Entra-based blob access instead of Shared Key.
    allowSharedKeyAccess: false
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
  }
}
 
resource blobServices 'Microsoft.Storage/storageAccounts/blobServices@2021-06-01' = {
  name: 'default'
  parent: guardrailsStorage
  properties: {
    cors: {
      corsRules: []
    }
    deleteRetentionPolicy: {
      enabled: false
    }
  }
}
 
resource container1 'Microsoft.Storage/storageAccounts/blobServices/containers@2021-06-01' = {
  parent: blobServices
  name: containername
  properties: {
    immutableStorageWithVersioning: {
      enabled: false
    }
    denyEncryptionScopeOverride: false
    defaultEncryptionScope: '$account-encryption-key'
    publicAccess: 'None'
  }
}
 
resource container2 'Microsoft.Storage/storageAccounts/blobServices/containers@2021-06-01' = {
  parent: blobServices
  name: 'configuration'
  properties: {
    immutableStorageWithVersioning: {
      enabled: false
    }
    denyEncryptionScopeOverride: false
    defaultEncryptionScope: '$account-encryption-key'
    publicAccess: 'None'
  }
}
