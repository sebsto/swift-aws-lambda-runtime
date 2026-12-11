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

import AWSLambdaRuntime
import Logging
import NIOCore
import NIOHTTP1

// Benchmarks of the invocation loop: `Lambda.runLoop` fetches each invocation from an
// in-memory runtime client instead of the Lambda Runtime API, so they measure the
// runtime's own per-invocation work (context and logger setup, event decoding,
// response encoding) without network I/O.

@available(LambdaSwift 2.0, *)
enum RunLoopBenchmarks {
    static var all: [Benchmark] {
        [
            Benchmark("runLoop", "streamingEcho", iterations: 100) { iterations in
                try await runInvocations(
                    iterations,
                    event: ByteBuffer(string: "hello"),
                    handler: StreamingClosureHandler { event, writer, _ in
                        try await writer.writeAndFinish(event)
                    }
                )
            },
            Benchmark("runLoop", "codableJSON", iterations: 100) { iterations in
                try await runInvocations(
                    iterations,
                    event: ByteBuffer(string: #"{"name":"Seb","age":50}"#),
                    handler: LambdaCodableAdapter(
                        handler: LambdaHandlerAdapter(
                            handler: ClosureHandler { (event: HelloRequest, _: LambdaContext) in
                                HelloResponse(
                                    greetings:
                                        "Hello \(event.name). You look \(event.age > 30 ? "younger" : "older") than your age."
                                )
                            }
                        )
                    )
                )
            },
            Benchmark("runLoop", "codableJSON[apiGatewayV2]", iterations: 100) { iterations in
                try await runInvocations(
                    iterations,
                    event: ByteBuffer(string: apiGatewayV2Event),
                    handler: LambdaCodableAdapter(
                        handler: LambdaHandlerAdapter(
                            handler: ClosureHandler { (event: APIGatewayV2Request, _: LambdaContext) in
                                APIGatewayV2Response(
                                    statusCode: 200,
                                    headers: ["content-type": "application/json"],
                                    body: event.body ?? "",
                                    isBase64Encoded: false
                                )
                            }
                        )
                    )
                )
            },
            Benchmark("invocationMetadata", "parseHeaders", iterations: 1000) { iterations in
                for _ in 0..<iterations {
                    blackHole(try InvocationMetadata(headers: invocationHeaders))
                }
            },
        ]
    }

    /// Runs `count` invocations of `event` through `Lambda.runLoop` with `handler`.
    static func runInvocations<Handler: StreamingLambdaHandler>(
        _ count: Int,
        event: ByteBuffer,
        handler: Handler
    ) async throws {
        let invocation = Invocation(metadata: try InvocationMetadata(headers: invocationHeaders), event: event)
        let client = InMemoryRuntimeClient(invocation: invocation, count: count)
        try await Lambda.runLoop(
            runtimeClient: client,
            handler: handler,
            loggingConfiguration: LoggingConfiguration(),
            logger: logger,
            isSingleConcurrencyMode: true
        )
        blackHole(client.writer.sink.bytesWritten)
    }

    static let logger = Logger(label: "LambdaBenchmarks")

    /// Headers of a `/next` invocation response from the Lambda Runtime API.
    static let invocationHeaders: HTTPHeaders = [
        "Content-Type": "application/json",
        "Lambda-Runtime-Aws-Request-Id": "8476a536-e9f4-11e8-9739-2dfe598c3fcd",
        "Lambda-Runtime-Deadline-Ms": "1542409706888",
        "Lambda-Runtime-Invoked-Function-Arn": "arn:aws:lambda:us-east-2:123456789012:function:custom-runtime",
        "Lambda-Runtime-Trace-Id": "Root=1-5bef4de7-ad49b0e87f6ef6c87fc2e700;Parent=9a9197af755a6419;Sampled=1",
        "Date": "Fri, 16 Nov 2018 23:08:26 GMT",
        "Content-Length": "23",
    ]
}

/// Serves the same invocation `count` times, then ends the run loop.
@available(LambdaSwift 2.0, *)
final class InMemoryRuntimeClient: LambdaRuntimeClientProtocol {
    let invocation: Invocation
    let writer = InMemoryWriter()
    private var remaining: Int

    init(invocation: Invocation, count: Int) {
        self.invocation = invocation
        self.remaining = count
    }

    func nextInvocation() async throws -> (Invocation, InMemoryWriter) {
        guard self.remaining > 0 else {
            // `Lambda.runLoop` returns normally on cancellation.
            throw CancellationError()
        }
        self.remaining -= 1
        return (self.invocation, self.writer)
    }
}

final class ByteSink {
    var bytesWritten = 0
}

struct InMemoryWriter: LambdaRuntimeClientResponseStreamWriter {
    let sink = ByteSink()

    func write(_ buffer: ByteBuffer, hasCustomHeaders: Bool) async throws {
        self.sink.bytesWritten += buffer.readableBytes
    }

    func finish() async throws {}

    func writeAndFinish(_ buffer: ByteBuffer) async throws {
        self.sink.bytesWritten += buffer.readableBytes
    }

    func reportError(_ error: any Error) async throws {
        fatalError("handler failed: \(error)")
    }
}

/// Keeps `value` alive so the optimizer does not remove the work that produced it.
@inline(never)
func blackHole<T>(_ value: T) {
    withExtendedLifetime(value) {}
}
