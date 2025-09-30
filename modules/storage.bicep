@description('The Azure region for the storage account.')
param location string

@description('The globally unique name for the storage account.')
param storageAccountName string

// --- Resource 1: The Storage Account ---
// This is the core resource that will hold the website files.
resource storageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageAccountName
  location: location
  // Standard_LRS is a cost-effective choice for website assets.
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    // Allow public access, as this is a public website.
    allowBlobPublicAccess: true
  }
}

// --- Resource 2: Enabling the Static Website Feature ---
// This is not a separate resource but a configuration of the storage account.
// It must be applied after the storage account is created.
resource staticWebsite 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  // Links this configuration to the parent storage account.
  parent: storageAccount
  name: 'default'
  properties: {
    staticWebsite: {
      enabled: true
      // These are the default files for the root and for 404 errors.
      indexDocument: 'index.html'
      error404Document: '404.html'
    }
  }
}

// =================================================================================
// Module Outputs
// =================================================================================

@description('The primary endpoint URL for the static website.')
// This URL is the direct address to the static content, which will serve as the origin for our CDN.
output staticWebsitePrimaryEndpoint string = storageAccount.properties.primaryEndpoints.web
