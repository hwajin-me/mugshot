// TestsView.swift — Settings › Tests: start each real authentication or lock by hand, and read the log.
import AppKit
import Combine
import CryptoTokenKit
@preconcurrency import LocalAuthentication
import OSLog
import Security
import SwiftUI

enum AuthTest: String, CaseIterable, Identifiable {
    case face, pattern, peer, admin, finder, keychain, touch, panel, sudo, card, lock
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .face: return "faceid"
        case .pattern: return "hand.draw"
        case .peer: return "desktopcomputer"
        case .finder: return "folder.badge.gearshape"
        case .admin: return "lock.shield"
        case .keychain: return "key"
        case .touch: return "touchid"
        case .panel: return "macwindow"
        case .sudo: return "terminal"
        case .card: return "simcard"
        case .lock: return "lock.display"
        }
    }
}

/// Starts the prompts themselves: what answers them is exactly what answers them elsewhere.
/// Nothing is changed on this Mac; the keychain test removes the item it makes.
@MainActor final class TestConsole: ObservableObject {
    @Published private(set) var lines: [String] = []
    @Published private(set) var running: AuthTest?
    private var since = Date()
    private var engineOffset: UInt64 = 0
    private var ping: EngineRequest?
    private static let engineLog = URL(fileURLWithPath: Paths.supportDir + "/logs/daemon.log")
    private static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    init() { engineOffset = Self.size() }

    var text: String { lines.joined(separator: "\n") }

    func clear() { lines = [] }

    private func add(_ line: String) {
        lines.append(line)
        if lines.count > 500 { lines.removeFirst(lines.count - 500) }
    }

    private func note(_ line: String) { add(Self.clock.string(from: Date()) + "  " + line) }

    private static func size() -> UInt64 {
        (try? FileManager.default.attributesOfItem(atPath: engineLog.path)[.size] as? UInt64) ?? 0
    }

    /// New lines from the engine's log and from the app's own messages.
    func collect() {
        let size = Self.size()
        if size < engineOffset { engineOffset = 0 }   // rotated
        if size > engineOffset, let file = try? FileHandle(forReadingFrom: Self.engineLog) {
            defer { try? file.close() }
            if (try? file.seek(toOffset: engineOffset)) != nil, let data = try? file.readToEnd() {
                engineOffset += UInt64(data.count)
                String(decoding: data, as: UTF8.self).split(separator: "\n").forEach { add(String($0)) }
            }
        }
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier),
              let entries = try? store.getEntries(at: store.position(date: since),
                                                  matching: NSPredicate(format: "subsystem == %@", "us.myong.mugshot")) else { return }
        for case let entry as OSLogEntryLog in entries where entry.date > since {
            since = entry.date
            add(Self.clock.string(from: entry.date) + "  [" + entry.category + "] " + entry.composedMessage)
        }
    }

    func run(_ test: AuthTest) {
        #if !MUGSHOT_CANVAS
        guard running == nil else { return }
        running = test
        note("▶︎ " + test.rawValue)
        switch test {
        case .face, .pattern:
            let request = EngineRequest()
            ping = request
            // The system-password scan is one an app may ask for that wants the pattern and finger shape.
            request.start(test == .face ? "VERIFY" : "VERIFY_DIALOG system", timeout: 90) { reply in
                Task { @MainActor in self.finish(test, reply == "OK", reply ?? "no reply") }
            }
        case .peer:
            var nonce = Data(count: 32)
            guard nonce.withUnsafeMutableBytes({ SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }) == errSecSuccess
            else { return finish(test, false, "no random bytes") }
            PeerApproval.shared.request(nonce: nonce) { ok in
                Task { @MainActor in
                    self.finish(test, ok, ok ? "approved" : "refused, or no paired Mac is required and in reach")
                }
            }
        case .touch:
            let context = LAContext()
            context.localizedFallbackTitle = ""
            var error: NSError?
            let policy = LAPolicy.deviceOwnerAuthenticationWithBiometrics
            guard context.canEvaluatePolicy(policy, error: &error), context.biometryType == .touchID else {
                context.invalidate()
                return finish(test, false, error.map { "\($0.domain) \($0.code) \($0.localizedDescription)" } ?? "Touch ID unavailable")
            }
            context.evaluatePolicy(policy, localizedReason: L("tests.reason")) { ok, error in
                context.invalidate()
                let detail = error.map { "\(($0 as NSError).domain) \(($0 as NSError).code) \($0.localizedDescription)" } ?? "OK"
                Task { @MainActor in self.finish(test, ok, detail) }
            }
        case .panel:
            let context = LAContext()
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: L("tests.reason")) { ok, error in
                context.invalidate()
                Task { @MainActor in self.finish(test, ok, error?.localizedDescription ?? "OK") }
            }
        case .lock:
            finish(test, Self.lockScreen(), "SACLockScreenImmediate")
        case .admin, .finder, .keychain, .sudo, .card:
            DispatchQueue.global(qos: .userInitiated).async {
                let result: (Bool, String)
                switch test {
                case .admin: result = Self.right("system.privilege.admin")
                case .finder: result = Self.right("com.apple.desktopservices")
                case .keychain: result = Self.keychainPrompt()
                case .sudo: result = Self.sudo()
                default: result = Self.smartCard()
                }
                Task { @MainActor in self.finish(test, result.0, result.1) }
            }
        }
        #endif
    }

    private func finish(_ test: AuthTest, _ ok: Bool, _ detail: String) {
        collect()
        note((ok ? "✅ " : "❌ ") + test.rawValue + ": " + detail)
        running = nil
        announce(L("tests." + test.rawValue) + ": " + L(ok ? "tests.passed" : "tests.failed"))
    }

    /// The administrator dialog, for a right that is asked for and dropped at once.
    private nonisolated static func right(_ right: String) -> (Bool, String) {
        var authorization: AuthorizationRef?
        guard AuthorizationCreate(nil, nil, [], &authorization) == errAuthorizationSuccess, let authorization else {
            return (false, "AuthorizationCreate")
        }
        defer { AuthorizationFree(authorization, [.destroyRights]) }
        let status = right.withCString { name -> OSStatus in
            var item = AuthorizationItem(name: name, valueLength: 0, value: nil, flags: 0)
            return withUnsafeMutablePointer(to: &item) { pointer in
                var rights = AuthorizationRights(count: 1, items: pointer)
                return AuthorizationCopyRights(authorization, &rights, nil,
                                               [.interactionAllowed, .extendRights, .destroyRights], nil)
            }
        }
        return (status == errAuthorizationSuccess, "OSStatus \(status)")
    }

    /// Runs a tool with no input, and returns its status and last line of error text.
    private nonisolated static func tool(_ path: String, _ arguments: [String]) -> (Int32, String) {
        let process = Process(), errors = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice   // never the secret a tool prints
        process.standardError = errors
        do { try process.run() } catch { return (-1, error.localizedDescription) }
        let data = errors.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let last = String(decoding: data, as: UTF8.self).split(separator: "\n").last.map(String.init) ?? ""
        return (process.terminationStatus, last)
    }

    /// An item that trusts no program, so reading it asks in the keychain dialog.
    private nonisolated static func keychainPrompt() -> (Bool, String) {
        let item = ["-s", "us.myong.mugshot.test", "-a", UUID().uuidString]
        let security = "/usr/bin/security"
        let added = tool(security, ["add-generic-password"] + item + ["-w", "test", "-T", ""])
        guard added.0 == 0 else { return (false, added.1) }
        defer { _ = tool(security, ["delete-generic-password"] + item) }
        let read = tool(security, ["find-generic-password"] + item + ["-w"])
        return (read.0 == 0, "exit \(read.0) \(read.1)")
    }

    /// `-k` asks again even right after another sudo. With no password to read, only Face ID or
    /// Touch ID can let it through.
    private nonisolated static func sudo() -> (Bool, String) {
        let result = tool("/usr/bin/sudo", ["-k", "-S", "-p", "", "/usr/bin/true"])
        return (result.0 == 0, "exit \(result.0) \(result.1)")
    }

    /// One signature with the paired card's key: macOS asks for its PIN.
    private nonisolated static func smartCard() -> (Bool, String) {
        guard let token = TKTokenWatcher().tokenIDs.first(where: { $0.hasPrefix("us.myong.mugshot.tokenhost.token:") }) else {
            return (false, "no Mugshot smart card")
        }
        var found: CFTypeRef?
        let query: [String: Any] = [kSecClass as String: kSecClassKey, kSecAttrTokenID as String: token,
                                    kSecReturnRef as String: true]
        let status = SecItemCopyMatching(query as CFDictionary, &found)
        guard status == errSecSuccess, let found, CFGetTypeID(found) == SecKeyGetTypeID() else {
            return (false, "key: OSStatus \(status)")
        }
        var error: Unmanaged<CFError>?
        let signature = SecKeyCreateSignature(found as! SecKey, .ecdsaSignatureMessageX962SHA256,
                                              Data("Mugshot test".utf8) as CFData, &error)
        return (signature != nil, error.map { $0.takeRetainedValue().localizedDescription } ?? "signed")
    }

    private static func lockScreen() -> Bool {
        guard let library = dlopen("/System/Library/PrivateFrameworks/login.framework/login", RTLD_NOW),
              let symbol = dlsym(library, "SACLockScreenImmediate") else { return false }
        typealias Lock = @convention(c) () -> Int32
        return unsafeBitCast(symbol, to: Lock.self)() == 0
    }
}

struct AuthenticationTests: View {
    @StateObject private var console = TestConsole()
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Section {
            ForEach(AuthTest.allCases) { test in
                HStack(spacing: 10) {
                    Label {
                        SettingLabel(title: L("tests." + test.rawValue), detail: L("tests." + test.rawValue + ".desc"))
                    } icon: {
                        SidebarTile(symbol: test.symbol, color: .indigo)
                    }
                    Spacer(minLength: 8)
                    if console.running == test {
                        ProgressView().controlSize(.small).accessibilityLabel(L("tests." + test.rawValue))
                    }
                    Button(L("tests.run")) { console.run(test) }
                        .disabled(console.running != nil || (test == .card && !Status.tokenActive))
                        .accessibilityLabel(L("tests.run") + " " + L("tests." + test.rawValue))
                }
            }
        } footer: {
            Text(L("tests.note")).foregroundStyle(.secondary)
        }
        Section(L("tests.log")) {
            ScrollViewReader { scroll in
                ScrollView {
                    Text(console.text)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Color.clear.frame(height: 1).id("end")
                }
                .frame(height: 240)
                .onChange(of: console.lines.count) { _ in scroll.scrollTo("end") }
            }
            HStack {
                Spacer()
                Button(L("tests.copy")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(console.text, forType: .string)
                }
                .disabled(console.lines.isEmpty)
                Button(L("tests.clear")) { console.clear() }.disabled(console.lines.isEmpty)
            }
        }
        .onReceive(tick) { _ in console.collect() }
    }
}
