@description('The Azure region for the Cosmos DB account.')
param location string

@description('The globally unique name for the Cosmos DB account.')
param accountName string

@description('The name of the database to be created.')
param databaseName string = 'PortfolioDB'

@description('The name of the container that will store the counter.')
param containerName string = 'Counter'

// --- Resource 1: Cosmos DB Account ---
resource cosmosDbAccount 'Microsoft.DocumentDB/databaseAccounts@2024-05-15' = {
  name: accountName
  location: location
  kind: 'GlobalDocumentDB'
  properties: {
    // Serverless is the most cost-effective capacity mode for low-traffic applications.
    databaseAccountOfferType: 'Standard'
    locations: [
      {
        locationName: location
        failoverPriority: 0
      }
    ]
  }
}

// --- Resource 2: Cosmos DB SQL Database ---
resource sqlDatabase 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases@2024-05-15' = {
  parent: cosmosDbAccount
  name: databaseName
  properties: {
    resource: {
      id: databaseName
    }
  }
}

// --- Resource 3: Cosmos DB SQL Container ---
resource sqlContainer 'Microsoft.DocumentDB/databaseAccounts/sqlDatabases/containers@2024-05-15' = {
  parent: sqlDatabase
  name: containerName
  properties: {
    resource: {
      id: containerName
      // The partition key is essential for distributing data. 'id' is a good default.
      partitionKey: {
        paths: [
          '/id'
        ]
        kind: 'Hash'
      }
    }
  }
}

// =================================================================================
// Module Outputs
// =================================================================================

@description('The connection string for the Cosmos DB account, including the access key.')
// This output is marked as @secure because it contains sensitive keys.
@secure()
output connectionString string = listConnectionStrings(cosmosDbAccount.id, cosmosDbAccount.apiVersion).connectionStrings[0].connectionString

@description('The name of the Cosmos DB database.')
output databaseName string = databaseName

@description('The name of the Cosmos DB container.')
output containerName string = containerName
