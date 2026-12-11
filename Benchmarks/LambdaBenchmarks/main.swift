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

// Usage: LambdaBenchmarks [filter...]
// Runs the benchmarks whose URI contains one of the filters, or all of them.

guard #available(LambdaSwift 2.0, *) else {
    fatalError("The benchmarks require macOS 15 or later")
}

try await BenchmarkRunner().run(
    RunLoopBenchmarks.all,
    filters: Array(CommandLine.arguments.dropFirst())
)
