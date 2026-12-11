//===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftAWSLambdaRuntime open source project
//
// Copyright SwiftAWSLambdaRuntime project authors
// Copyright (c) Amazon.com, Inc. or its affiliates.
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftAWSLambdaRuntime project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//

// Event and response types used by the benchmarks.

/// Input of the `HelloJSON` example.
struct HelloRequest: Decodable {
    let name: String
    let age: Int
}

/// Output of the `HelloJSON` example.
struct HelloResponse: Encodable {
    let greetings: String
}

/// Subset of the API Gateway HTTP API (payload format 2.0) event, as decoded by the
/// `AWSLambdaEvents` package.
struct APIGatewayV2Request: Decodable {
    struct Context: Decodable {
        struct HTTP: Decodable {
            let method: String
            let path: String
            let `protocol`: String
            let sourceIp: String
            let userAgent: String
        }

        let accountId: String
        let apiId: String
        let domainName: String
        let domainPrefix: String
        let stage: String
        let requestId: String
        let http: HTTP
        let time: String
        let timeEpoch: UInt64
    }

    let version: String
    let routeKey: String
    let rawPath: String
    let rawQueryString: String
    let cookies: [String]?
    let headers: [String: String]
    let queryStringParameters: [String: String]?
    let pathParameters: [String: String]?
    let requestContext: Context
    let stageVariables: [String: String]?
    let body: String?
    let isBase64Encoded: Bool
}

struct APIGatewayV2Response: Encodable {
    let statusCode: Int
    let headers: [String: String]
    let body: String
    let isBase64Encoded: Bool
}

/// Sample API Gateway HTTP API event, from the AWS documentation.
let apiGatewayV2Event = """
    {
      "version": "2.0",
      "routeKey": "$default",
      "rawPath": "/my/path",
      "rawQueryString": "parameter1=value1&parameter1=value2&parameter2=value",
      "cookies": ["cookie1", "cookie2"],
      "headers": {
        "accept": "application/json",
        "accept-encoding": "gzip, deflate, br",
        "content-type": "application/json",
        "content-length": "48",
        "host": "r3pmxmplak.execute-api.us-east-2.amazonaws.com",
        "user-agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15",
        "x-amzn-trace-id": "Root=1-5e6722a7-cc56xmpl46db7ae02d4da47e",
        "x-forwarded-for": "205.255.255.176",
        "x-forwarded-port": "443",
        "x-forwarded-proto": "https"
      },
      "queryStringParameters": {
        "parameter1": "value1,value2",
        "parameter2": "value"
      },
      "requestContext": {
        "accountId": "123456789012",
        "apiId": "r3pmxmplak",
        "domainName": "r3pmxmplak.execute-api.us-east-2.amazonaws.com",
        "domainPrefix": "r3pmxmplak",
        "http": {
          "method": "POST",
          "path": "/my/path",
          "protocol": "HTTP/1.1",
          "sourceIp": "205.255.255.176",
          "userAgent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15"
        },
        "requestId": "JKJaXmPLvHcESHA=",
        "routeKey": "$default",
        "stage": "$default",
        "time": "10/Mar/2020:05:16:23 +0000",
        "timeEpoch": 1583817383220
      },
      "pathParameters": {
        "parameter1": "value1"
      },
      "stageVariables": {
        "stageVariable1": "value1",
        "stageVariable2": "value2"
      },
      "body": "{\\"message\\":\\"Hello from Lambda\\",\\"count\\":42}",
      "isBase64Encoded": false
    }
    """
