import CryptoKit
import Foundation

/// 家长密码：只存「盐 + SHA-256 摘要」，和 Windows / Android 端同一套逻辑，不联网
enum PinStore {
    private static let saltKey = "pin.salt"
    private static let hashKey = "pin.sha256"

    static var hasPin: Bool {
        UserDefaults.standard.string(forKey: saltKey) != nil
            && UserDefaults.standard.string(forKey: hashKey) != nil
    }

    static func set(_ pin: String) {
        let salt = (0 ..< 16).map { _ in String(format: "%02x", Int.random(in: 0 ... 255)) }.joined()
        UserDefaults.standard.set(salt, forKey: saltKey)
        UserDefaults.standard.set(hash(pin, salt: salt), forKey: hashKey)
    }

    static func verify(_ pin: String) -> Bool {
        guard let salt = UserDefaults.standard.string(forKey: saltKey),
              let stored = UserDefaults.standard.string(forKey: hashKey) else { return false }
        return hash(pin, salt: salt) == stored
    }

    static func remove() {
        UserDefaults.standard.removeObject(forKey: saltKey)
        UserDefaults.standard.removeObject(forKey: hashKey)
    }

    private static func hash(_ pin: String, salt: String) -> String {
        let data = Data("\(salt)|\(pin)".utf8)
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
