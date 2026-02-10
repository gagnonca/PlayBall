//
//  KeychainManager.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import Foundation
import Security

@MainActor
class KeychainManager {
    static let shared = KeychainManager()
    
    private init() {}
    
    // MARK: - Keys
    
    private enum Keys {
        static let deviceId = "app.playball.deviceId"
        static let coachId = "app.playball.coachId"
        static let linkedAt = "app.playball.linkedAt"
    }
    
    // MARK: - Device ID
    
    func getDeviceId() -> String {
        if let existing = getString(forKey: Keys.deviceId) {
            return existing
        }
        
        // Generate new device ID
        let deviceId = generateDeviceId()
        setString(deviceId, forKey: Keys.deviceId)
        return deviceId
    }
    
    private func generateDeviceId() -> String {
        let randomBytes = (0..<18).map { _ in UInt8.random(in: 0...255) }
        let base64 = Data(randomBytes).base64EncodedString()
        let urlSafe = base64
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return "d_" + String(urlSafe.prefix(24))
    }
    
    // MARK: - Coach ID
    
    func getCoachId() -> String? {
        return getString(forKey: Keys.coachId)
    }
    
    func setCoachId(_ coachId: String) {
        setString(coachId, forKey: Keys.coachId)
    }
    
    func clearCoachId() {
        deleteItem(forKey: Keys.coachId)
    }
    
    // MARK: - Linked At
    
    func getLinkedAt() -> Date? {
        guard let string = getString(forKey: Keys.linkedAt) else { return nil }
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: string)
    }
    
    func setLinkedAt(_ date: String) {
        setString(date, forKey: Keys.linkedAt)
    }
    
    // MARK: - Clear All
    
    func clearAllTrainingData() {
        clearCoachId()
        deleteItem(forKey: Keys.linkedAt)
    }
    
    // MARK: - Keychain Operations
    
    private func getString(forKey key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        
        return string
    }
    
    private func setString(_ value: String, forKey key: String) {
        guard let data = value.data(using: .utf8) else { return }
        
        // Try to update first
        let updateQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        let updateAttributes: [String: Any] = [
            kSecValueData as String: data
        ]
        
        let updateStatus = SecItemUpdate(updateQuery as CFDictionary, updateAttributes as CFDictionary)
        
        if updateStatus == errSecItemNotFound {
            // Item doesn't exist, add it
            let addQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: key,
                kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
            ]
            
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }
    
    private func deleteItem(forKey key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        
        SecItemDelete(query as CFDictionary)
    }
}
