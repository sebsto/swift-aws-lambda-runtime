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

import CodSpeedInstrumentHooks

#if canImport(Glibc)
import Glibc
#elseif canImport(Musl)
import Musl
#elseif canImport(Darwin)
import Darwin
#endif

/// A benchmark: `body(iterations)` runs the measured operation `iterations` times.
struct Benchmark {
    /// CodSpeed URI: `<file relative to the repository root>::<group>::<name>`.
    let uri: String
    let iterations: Int
    let body: (Int) async throws -> Void

    init(
        _ group: String,
        _ name: String,
        iterations: Int,
        fileID: String = #fileID,
        body: @escaping (Int) async throws -> Void
    ) {
        // `#fileID` is `<module>/<file>`, and the module directory lives in `Benchmarks/`.
        self.uri = "Benchmarks/\(fileID)::\(group)::\(name)"
        self.iterations = iterations
        self.body = body
    }
}

/// Minimal benchmark runner on top of the CodSpeed instrument-hooks library.
///
/// Under `codspeed run`, each benchmark is measured once between `start_benchmark` and
/// `stop_benchmark`, after one warm-up run. Without CodSpeed, it prints a rough timing
/// so the benchmarks can be checked locally.
struct BenchmarkRunner {
    private let hooks: OpaquePointer?
    private let isInstrumented: Bool

    init() {
        self.hooks = instrument_hooks_init()
        if let hooks = self.hooks {
            self.isInstrumented = instrument_hooks_is_instrumented(hooks)
            _ = instrument_hooks_set_integration(hooks, "swift-aws-lambda-runtime-benchmarks", "1.0.0")
        } else {
            self.isInstrumented = false
        }
    }

    /// Runs the benchmarks whose URI contains one of `filters`, or all of them when `filters` is empty.
    func run(_ benchmarks: [Benchmark], filters: [String]) async throws {
        let selected = benchmarks.filter { benchmark in
            filters.isEmpty || filters.contains { benchmark.uri.contains($0) }
        }
        for benchmark in selected {
            try await self.run(benchmark)
        }
    }

    private func run(_ benchmark: Benchmark) async throws {
        // Warm up: first-call costs (lazy globals, metadata instantiation) are not measured.
        try await benchmark.body(1)

        guard self.isInstrumented, let hooks = self.hooks else {
            let clock = ContinuousClock()
            let duration = try await clock.measure {
                try await benchmark.body(benchmark.iterations)
            }
            print("\(benchmark.uri): \(duration / benchmark.iterations) per iteration")
            return
        }

        precondition(instrument_hooks_start_benchmark_inline(hooks) == 0, "failed to start benchmark")
        try await __codspeed_root_frame__run(benchmark.body, benchmark.iterations)
        precondition(instrument_hooks_stop_benchmark_inline(hooks) == 0, "failed to stop benchmark")
        precondition(
            instrument_hooks_set_executed_benchmark(hooks, getpid(), benchmark.uri) == 0,
            "failed to report benchmark"
        )
        print("Measured \(benchmark.uri)")
    }
}

/// Root of the CodSpeed flame graphs: CodSpeed keeps the frames under a function whose
/// symbol starts with `__codspeed_root_frame__`, so the symbol is not mangled and the
/// function is never inlined.
@inline(never)
@_silgen_name("__codspeed_root_frame__run")
func __codspeed_root_frame__run(_ body: (Int) async throws -> Void, _ iterations: Int) async throws {
    try await body(iterations)
}
