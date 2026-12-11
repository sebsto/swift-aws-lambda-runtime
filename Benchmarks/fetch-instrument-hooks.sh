#!/bin/bash
##===----------------------------------------------------------------------===##
##
## This source file is part of the SwiftAWSLambdaRuntime open source project
##
## Copyright SwiftAWSLambdaRuntime project authors
## Copyright (c) Amazon.com, Inc. or its affiliates.
## Licensed under Apache License v2.0
##
## See LICENSE.txt for license information
## See CONTRIBUTORS.txt for the list of SwiftAWSLambdaRuntime project authors
##
## SPDX-License-Identifier: Apache-2.0
##
##===----------------------------------------------------------------------===##

# Downloads the CodSpeed instrument-hooks C library (https://github.com/CodSpeedHQ/instrument-hooks)
# used by the LambdaBenchmarks executable to report measurements to the CodSpeed runner.
# The library is pinned to a commit and is not committed to this repository.

set -euo pipefail

INSTRUMENT_HOOKS_COMMIT="b8a85ec76ec832541cf0379a391d4014e63b1253"

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="$here/CodSpeedInstrumentHooks/vendor"
stamp="$target/.commit"

if [[ -f "$stamp" && "$(cat "$stamp")" == "$INSTRUMENT_HOOKS_COMMIT" ]]; then
    exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL "https://github.com/CodSpeedHQ/instrument-hooks/archive/$INSTRUMENT_HOOKS_COMMIT.tar.gz" \
    | tar -xz -C "$tmp" --strip-components=1

rm -rf "$target"
mkdir -p "$target"
cp -R "$tmp/dist" "$tmp/includes" "$tmp/LICENSE-APACHE" "$tmp/LICENSE-MIT" "$target/"
echo "$INSTRUMENT_HOOKS_COMMIT" > "$stamp"
echo "instrument-hooks $INSTRUMENT_HOOKS_COMMIT downloaded to $target"
