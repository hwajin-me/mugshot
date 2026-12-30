#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/main.swift" <<'SWIFT'
import CryptoKit
import Foundation
import LocalAuthentication
import Security
SWIFT
sed -n '/^\/\/ MARK: - Native biometric gate/,/^struct NativeSecurityGate/{ /^struct NativeSecurityGate/!p; }' menubar/SecuritySettings.swift >> "$tmp/main.swift"
cat >> "$tmp/main.swift" <<'SWIFT'
for enabled in [false, true] {
    for verified in [false, true] {
        precondition(NativeGateState.resolve(enabled: enabled, busy: true, verified: verified) == .verifying)
        let expected: NativeGateState = enabled ? (verified ? .open : .locked) : .off
        precondition(NativeGateState.resolve(enabled: enabled, busy: false, verified: verified) == expected)
    }
}
let left = Date()
precondition(!NativeGateState.relocks(leftAt: nil, now: left))
precondition(!NativeGateState.relocks(leftAt: left, now: left.addingTimeInterval(59)))
precondition(NativeGateState.relocks(leftAt: left, now: left.addingTimeInterval(60)))
precondition(NativeGateState.relocks(leftAt: left, now: left.addingTimeInterval(-1)))
// Without a biometric match the Enclave must refuse to sign, and no prompt may appear.
let unverified = LAContext()
unverified.interactionNotAllowed = true
precondition(!NativeProof.verify(unverified))
print("native gate: ok")
SWIFT
swift -module-cache-path "$tmp/cache" "$tmp/main.swift"
