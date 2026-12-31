import Foundation

/// The value that pairs a token identity with an account, in its AuthenticationAuthority.
enum TokenIdentity {
    /// nil unless `hash` is exactly a SHA-1 in hex: it ends up in an account record.
    static func value(_ hash: String) -> String? {
        let hash = hash.trimmingCharacters(in: .whitespacesAndNewlines)
        guard hash.utf8.count == 40, hash.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) }) else { return nil }
        return ";tokenidentity;" + hash
    }

    /// Of the values we once added, those the record still has. Anything else in the record (the
    /// password, Kerberos, someone's real smart card) is never ours to touch.
    static func ours(recorded: [String], record: [String]) -> [String] {
        recorded.filter { $0.hasPrefix(";tokenidentity;") && record.contains($0) }
    }

    enum Restored { case ready, repaired, unpaired, failed }

    /// Replacing the app can make macOS drop the token while the account stays paired with it. Every
    /// administrator prompt then asks for the PIN of a card that is gone ("SmartCard initialization
    /// error") and refuses even the login password. Pair again, or go back to the password.
    static func restore(refresh: () -> Bool, pair: () -> Bool, unpair: () -> Bool) -> Restored {
        if refresh() { return .ready }
        if pair() { return .repaired }
        return unpair() ? .unpaired : .failed
    }
}
