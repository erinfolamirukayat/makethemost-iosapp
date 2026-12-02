import Foundation
import CryptoKit

/// Strict 1:1 Backend Networking Client matching Android's NeonCloudSyncClient.kt & server.mjs
/// Live endpoint: https://makethemost-backend.vercel.app
public final class NeonAPIClient {
    public static let shared = NeonAPIClient()
    
    public var baseUrl = "https://makethemost-backend.vercel.app"
    private let session: URLSession
    
    private init() {
        let configuration = URLSessionConfiguration.default
        // 15-second request timeout for Neon serverless cold starts
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 15
        self.session = URLSession(configuration: configuration)
    }
    
    // MARK: - 1. Lowercase 64-char hex SHA-256 Password Hashing
    public static func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.map { String(format: "%02x", $0) }.joined()
    }
    
    // MARK: - 2. Sign Up (POST /api/users/sync with isSignUp: true)
    /// Does NOT save locally until server responds 200..299. Maps HTTP 409 explicitly.
    public func registerUser(account: UserAccount) async throws -> UserAccount {
        guard let url = URL(string: "\(baseUrl)/api/users/sync") else {
            throw URLError(.badURL)
        }
        
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "fullName": account.fullName,
            "email": cleanEmail,
            "partnerEmail": account.partnerEmail,
            "passwordHash": account.passwordHash,
            "isSignUp": true
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw NSError(
                domain: "MakeTheMostNetwork",
                code: -1009,
                userInfo: [NSLocalizedDescriptionKey: "Unable to connect to server. Please check your internet connection."]
            )
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(
                domain: "MakeTheMostAuth",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Unable to create account. Please try again."]
            )
        }
        
        if (200...299).contains(httpResponse.statusCode) {
            AppGroupStorage.shared.saveUserAccount(account)
            return account
        } else {
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            let serverErr = (json?["error"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let errMsg: String
            if httpResponse.statusCode == 409 {
                errMsg = "An account with this email address already exists. Please sign in."
            } else if let serverErr = serverErr, !serverErr.isEmpty {
                errMsg = serverErr
            } else {
                errMsg = "Unable to create account (HTTP \(httpResponse.statusCode)). Please try again."
            }
            throw NSError(domain: "MakeTheMostAuth", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errMsg])
        }
    }
    
    // MARK: - 3. Background Account Sync (POST /api/users/sync without isSignUp)
    @discardableResult
    public func syncUser(account: UserAccount) async throws -> Bool {
        guard let url = URL(string: "\(baseUrl)/api/users/sync") else {
            throw URLError(.badURL)
        }
        
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "fullName": account.fullName,
            "email": cleanEmail,
            "partnerEmail": account.partnerEmail,
            "passwordHash": account.passwordHash
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        
        let (_, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else { return false }
        return (200...299).contains(httpResponse.statusCode)
    }
    
    // MARK: - 4. Sign In (POST /api/users/login)
    /// Sends strictly {"email": cleanEmail, "passwordHash": passwordHash}.
    /// Unified error on 401/404. Local account fallback ONLY on network connection failure.
    public func login(email: String, password: String) async throws -> UserAccount {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let passwordHash = Self.sha256(password)
        
        guard let url = URL(string: "\(baseUrl)/api/users/login") else {
            throw URLError(.badURL)
        }
        
        let payload: [String: Any] = [
            "email": cleanEmail,
            "passwordHash": passwordHash
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            // Fall back to local stored account ONLY on network connection failure
            if let local = AppGroupStorage.shared.loadCachedAccountForOfflineFallback(email: cleanEmail),
               local.passwordHash.lowercased() == passwordHash.lowercased() {
                AppGroupStorage.shared.saveUserAccount(local)
                return local
            }
            throw NSError(
                domain: "MakeTheMostNetwork",
                code: -1009,
                userInfo: [NSLocalizedDescriptionKey: "Unable to connect to server. Please check your internet connection."]
            )
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            let serverErr = (json?["error"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let errMsg: String
            switch httpResponse.statusCode {
            case 401, 404:
                errMsg = "Incorrect email address or password."
            case 503:
                errMsg = "Server database unavailable. Please check your connection."
            default:
                errMsg = (serverErr?.isEmpty == false) ? serverErr! : "Sign in failed (HTTP \(httpResponse.statusCode)). Please try again."
            }
            throw NSError(domain: "MakeTheMostAuth", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errMsg])
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw NSError(domain: "MakeTheMostAuth", code: -1, userInfo: [NSLocalizedDescriptionKey: "Malformed response from server."])
        }
        let userDict = (json["user"] as? [String: Any]) ?? json
        
        let fallbackId = "usr_\(UUID().uuidString.prefix(8).lowercased())"
        let deviceIdHash = (userDict["deviceIdHash"] as? String) ?? (userDict["id"] as? String) ?? fallbackId
        let fullName = (userDict["fullName"] as? String) ?? "Member"
        let returnedEmail = ((userDict["email"] as? String) ?? cleanEmail).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let partnerEmail = (userDict["partnerEmail"] as? String) ?? ""
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let trialStartsAtMs = (userDict["trialStartsAtMs"] as? NSNumber)?.int64Value ?? nowMs
        let createdAtMs = (userDict["createdAtMs"] as? NSNumber)?.int64Value ?? nowMs
        let schedulesJson = (userDict["schedulesJson"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let motivationCardsJson = (userDict["motivationCardsJson"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        
        var parsedCompliance: [DailyComplianceSummary] = []
        if let compArray = userDict["complianceLogs"] as? [[String: Any]] {
            for row in compArray {
                if let dateIso = row["dateIso"] as? String {
                    parsedCompliance.append(
                        DailyComplianceSummary(
                            dateIso: dateIso,
                            makeTheMostScheduledMinutes: (row["makeTheMostScheduledMinutes"] as? NSNumber)?.intValue ?? 0,
                            makeTheMostBypassedMinutes: (row["makeTheMostBypassedMinutes"] as? NSNumber)?.intValue ?? 0,
                            brutalFastScheduledMinutes: (row["brutalFastScheduledMinutes"] as? NSNumber)?.intValue ?? 0,
                            brutalFastBrokenMinutes: (row["brutalFastBrokenMinutes"] as? NSNumber)?.intValue ?? 0
                        )
                    )
                }
            }
        }
        
        let account = UserAccount(
            id: deviceIdHash,
            fullName: fullName,
            email: returnedEmail,
            partnerEmail: partnerEmail,
            passwordHash: passwordHash,
            trialStartsAtMs: trialStartsAtMs,
            createdAtMs: createdAtMs,
            schedulesJson: schedulesJson,
            motivationCardsJson: motivationCardsJson,
            complianceLogs: parsedCompliance
        )
        
        AppGroupStorage.shared.saveUserAccount(account)
        if !parsedCompliance.isEmpty {
            AppGroupStorage.shared.saveDailySummaries(parsedCompliance)
        }
        
        // Guard JSON deserialization cleanly and ONLY restore cloud schedules when local schedules are empty
        let currentLocalSchedules = AppGroupStorage.shared.loadSchedules()
        if currentLocalSchedules.isEmpty,
           let restoredSchedules = AppGroupStorage.shared.decodeSchedulesFromCloudJson(schedulesJson),
           !restoredSchedules.isEmpty {
            AppGroupStorage.shared.saveSchedules(restoredSchedules)
        }
        
        if let cardsStr = motivationCardsJson,
           let cardsData = cardsStr.data(using: .utf8),
           let syncedCards = try? JSONDecoder().decode([String].self, from: cardsData),
           !syncedCards.isEmpty {
            var merged = PresetCatalog.defaultMotivationCards
            for c in syncedCards where !merged.contains(c) {
                merged.append(c)
            }
            AppGroupStorage.shared.saveMotivationCards(merged)
        }
        
        return account
    }
    
    // MARK: - 5. Forgot Password (POST /api/users/forgot-password)
    public func requestPasswordReset(email: String) async throws -> String {
        guard let url = URL(string: "\(baseUrl)/api/users/forgot-password") else {
            throw URLError(.badURL)
        }
        
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let payload: [String: Any] = ["email": cleanEmail]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        
        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        if (200...299).contains(httpResponse.statusCode) {
            return (json?["message"] as? String) ?? "A password reset link has been sent to your email."
        } else {
            let serverErr = (json?["error"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let errMsg: String
            if let serverErr = serverErr, !serverErr.isEmpty {
                errMsg = serverErr
            } else if httpResponse.statusCode == 404 {
                errMsg = "No account found with this email address. Please check your spelling."
            } else {
                errMsg = "Unable to send reset link (HTTP \(httpResponse.statusCode)). Please try again."
            }
            throw NSError(domain: "MakeTheMostAuth", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errMsg])
        }
    }
    
    // MARK: - 6. Delete Account (POST /api/users/delete with deviceIdHash, email, AND passwordHash)
    @discardableResult
    public func deleteUserAccount(account: UserAccount) async -> Bool {
        guard let url = URL(string: "\(baseUrl)/api/users/delete") else { return false }
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "email": cleanEmail,
            "passwordHash": account.passwordHash
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        guard let (_, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse else {
            return false
        }
        return (200...299).contains(httpResponse.statusCode)
    }
    
    // MARK: - 7. Sync Daily Compliance (POST /api/compliance/sync)
    @discardableResult
    public func syncDailyCompliance(account: UserAccount, summary: DailyComplianceSummary) async -> Bool {
        guard let url = URL(string: "\(baseUrl)/api/compliance/sync") else { return false }
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "email": cleanEmail,
            "dateIso": summary.dateIso,
            "makeTheMostScheduledMinutes": summary.makeTheMostScheduledMinutes,
            "makeTheMostBypassedMinutes": summary.makeTheMostBypassedMinutes,
            "brutalFastScheduledMinutes": summary.brutalFastScheduledMinutes,
            "brutalFastBrokenMinutes": summary.brutalFastBrokenMinutes
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        guard let (_, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse else {
            return false
        }
        return (200...299).contains(httpResponse.statusCode)
    }
    
    // MARK: - 8. Schedule Backup (POST /api/users/sync-schedules)
    @discardableResult
    public func syncSchedules(account: UserAccount, schedules: [MakeTheMostSchedule], motivationCards: [String] = []) async -> Bool {
        guard let url = URL(string: "\(baseUrl)/api/users/sync-schedules") else { return false }
        
        let encoder = JSONEncoder()
        let schedulesJson = (try? encoder.encode(schedules)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        let cardsJson = (try? encoder.encode(motivationCards)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "email": cleanEmail,
            "schedulesJson": schedulesJson,
            "motivationCardsJson": cardsJson
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        
        guard let (_, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse else {
            return false
        }
        return (200...299).contains(httpResponse.statusCode)
    }
}
