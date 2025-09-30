@description('The Azure region for the function app.')
param location string

@description('The globally unique name for the function app.')
param functionAppName string

@description('The connection string for the Cosmos DB account.')
@secure()
param cosmosDbConnectionString string

@description('The name of the Cosmos DB database.')
param cosmosDbDatabaseName string

@description('The name of the Cosmos DB container.')
param cosmosDbContainerName string

// A storage account is required by Azure Functions for managing triggers and logging.
resource functionStorageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: '${functionAppName}sa'
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
}

// The App Service Plan on a Consumption (Y1) tier, which is serverless.
// You only pay when the function executes.
resource appServicePlan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: '${functionAppName}-plan'
  location: location
  sku: {
    name: 'Y1'
    tier: 'Dynamic'
  }
}

// The Function App resource itself.
resource functionApp 'Microsoft.Web/sites@2023-12-01' = {
  name: functionAppName
  location: location
  kind: 'functionapp'
  properties: {
    serverFarmId: appServicePlan.id
    siteConfig: {
      appSettings: [
        // These settings are passed to the function app as environment variables.
        // This is how the function code knows how to connect to the database.
        {
          name: 'AzureWebJobsStorage'
          value: 'DefaultEndpointsProtocol=https;AccountName=${functionStorageAccount.name};AccountKey=${listKeys(functionStorageAccount.id, functionStorageAccount.apiVersion).keys[0].value}'
        }
        {
          name: 'WEBSITE_RUN_FROM_PACKAGE'
          value: '1' // Enables deployment from a zip package.
        }
        {
          name: 'FUNCTIONS_EXTENSION_VERSION'
          value: '~4'
        }
        {
          name: 'FUNCTIONS_WORKER_RUNTIME'
          value: 'dotnet' // Assuming the function code is C# as in the document.
        }
        {
          name: 'CosmosDbConnectionString'
          value: cosmosDbConnectionString
        }
        {
          name: 'DatabaseName'
          value: cosmosDbDatabaseName
        }
        {
          name: 'ContainerName'
          value: cosmosDbContainerName
        }
      ]
      // Enable Cross-Origin Resource Sharing (CORS) to allow the static website
      // to call this API. '*' allows all origins.
      cors: {
        allowedOrigins: [
          '*'
        ]
      }
    }
    httpsOnly: true
  }
}

// =================================================================================
// Module Outputs
// =================================================================================

@description('The hostname of the deployed function app.')
output functionAppHostName string = functionApp.properties.defaultHostName
