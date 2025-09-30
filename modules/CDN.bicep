@description('The hostname of the origin server (the static website).')
param originHostName string

@description('The name of the CDN endpoint.')
param endpointName string = 'ep-${uniqueString(resourceGroup().id)}'

var profileName = 'cdn-${uniqueString(resourceGroup().id)}'
var originGroupName = '${endpointName}-og'
var routeName = 'default-route'
// The origin name should be descriptive.
var originName = 'static-website-storage'

// The CDN Profile remains the same.
resource cdnProfile 'Microsoft.Cdn/profiles@2024-05-01-preview' = {
  name: profileName
  location: 'global'
  sku: {
    name: 'Standard_AzureFrontDoor'
  }
}

// The Endpoint remains the same.
resource endpoint 'Microsoft.Cdn/profiles/afdEndpoints@2024-05-01-preview' = {
  parent: cdnProfile
  name: endpointName
  location: 'global'
  properties: {
    enabledState: 'Enabled'
  }
}

// The Origin Group now points to the static website.
resource originGroup 'Microsoft.Cdn/profiles/originGroups@2024-05-01-preview' = {
  parent: cdnProfile
  name: originGroupName
  properties: {
    // Health probe settings are less critical for storage but good to have.
    healthProbeSettings: {
      probePath: '/index.html' // Check for the index file.
      probeRequestType: 'HEAD'
      probeProtocol: 'Https'
      probeIntervalInSeconds: 100
    }
  }
}

// The Origin configuration is updated to reflect the storage endpoint.
resource origin 'Microsoft.Cdn/profiles/originGroups/origins@2024-05-01-preview' = {
  parent: originGroup
  name: originName
  properties: {
    // This now receives the storage account's web URL.
    hostName: originHostName
    httpPort: 80
    httpsPort: 443
    // The origin host header must match the storage endpoint for it to work.
    originHostHeader: originHostName
    enabledState: 'Enabled'
  }
}

// The Route remains largely the same, connecting the endpoint to the new origin group.
resource route 'Microsoft.Cdn/profiles/afdEndpoints/routes@2024-05-01-preview' = {
  parent: endpoint
  name: routeName
  properties: {
    originGroup:{
      id: originGroup.id
    }
    supportedProtocols: [
      'Http'
      'Https'
    ]
    patternsToMatch: [
      '/*'
    ]
    forwardingProtocol: 'MatchRequest'
    linkToDefaultDomain: 'Enabled'
    httpsRedirect: 'Enabled'
  }
  dependsOn: [
    origin
  ]
}

// =================================================================================
// Module Outputs
// =================================================================================

@description('The public host name of the CDN endpoint.')
output endpointHostName string = endpoint.properties.hostName
