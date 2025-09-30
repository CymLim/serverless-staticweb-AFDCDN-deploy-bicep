@description('The primary Azure region for all resources except for the CDN.')
param location string = 'eastus'

@description('A unique prefix for all resource names to ensure global uniqueness.')
param resourcePrefix string = 'eportfolio-${uniqueString(resourceGroup().id)}'

// =================================================================================
// Module 1: Database (Cosmos DB)
// Deploys the NoSQL database to store the visitor counter.
// =================================================================================
module database 'modules/database.bicep' = {
  name: '${resourcePrefix}-database-deployment'
  params: {
    location: location
    accountName: '${resourcePrefix}-cosmos'
  }
}

// =================================================================================
// Module 2: Static Website Hosting (Azure Storage)
// Deploys the storage account and enables the static website feature.
// =================================================================================
module storage 'modules/storage.bicep' = {
  name: '${resourcePrefix}-storage-deployment'
  params: {
    location: location
    storageAccountName: '${resourcePrefix}sa'
  }
}

// =================================================================================
// Module 3: Serverless API (Azure Functions)
// Deploys the function app that will read from and write to Cosmos DB.
// It depends on the outputs from the database module.
// =================================================================================
module api 'modules/api.bicep' = {
  name: '${resourcePrefix}-api-deployment'
  params: {
    location: location
    functionAppName: '${resourcePrefix}-api'
    
    // Wire the database outputs directly into the function app's configuration.
    cosmosDbConnectionString: database.outputs.connectionString
    cosmosDbDatabaseName: database.outputs.databaseName
    cosmosDbContainerName: database.outputs.containerName
  }
}

// =================================================================================
// Module 4: CDN & Endpoint (Azure Front Door)
// Deploys the global CDN and points it to the static website as its origin.
// It depends on the output from the storage module.
// =================================================================================
module cdn 'modules/cdn.bicep' = {
  name: '${resourcePrefix}-cdn-deployment'
  params: {
    // The origin is now the primary web endpoint of the storage account.
    // We need to remove the 'https://' prefix for the originHostName property.
    originHostName: replace(storage.outputs.staticWebsitePrimaryEndpoint, 'https://', '')
  }
}

// =================================================================================
// Final Deployment Outputs
// Provides the key URLs needed to access the deployed application.
// =================================================================================

@description('The final, public-facing URL for the static website.')
output websiteUrl string = 'https://${cdn.outputs.endpointHostName}'

@description('The URL for the serverless API endpoint. The website\'s JavaScript will call this.')
output apiUrl string = 'https://${api.outputs.functionAppHostName}/api'

