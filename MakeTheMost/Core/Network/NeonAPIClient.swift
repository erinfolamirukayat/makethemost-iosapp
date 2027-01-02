import Foundation
import CryptoKit

/// Strict 1:1 Backend Networking Client matching Android v1.0.4 NeonCloudSyncClient.kt & server.mjs
/// Live endpoint: https://makethemost-backend.vercel.app
/// Note: In V1, focus schedules are strictly device-local (no /api/users/sync-schedules upload or cloud schedule restore).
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
    
    // MARK: - 2. Sign Up (POST /api/users/sync with isSignUp: true & optional referralCode)
    /// Does NOT save locally until server responds 200..299. Maps HTTP 409 explicitly.
    public func registerUser(account: UserAccount, referralCode: String = "") async throws -> (UserAccount, ReferralStatus?) {
        guard let url = URL(string: "\(baseUrl)/api/users/sync") else {
            throw URLError(.badURL)
        }
        
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanRef = ReferralHelper.normalizeReferralCode(referralCode)
        var payload: [String: Any] = [
            "deviceIdHash": account.id,
            "fullName": account.fullName,
            "email": cleanEmail,
            "partnerEmail": account.partnerEmail,
            "passwordHash": account.passwordHash,
            "isSignUp": true
        ]
        if !cleanRef.isEmpty {
            payload["referralCode"] = cleanRef
        }
        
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
            AppGroupStorage.shared.saveSchedules([], forEmail: cleanEmail)
            let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
            let parsedReferral = Self.parseReferralSummary(json?["referralSummary"] as? [String: Any], fallbackAccount: account)
            if let ref = parsedReferral {
                AppGroupStorage.shared.saveReferralStatus(ref, forEmail: cleanEmail)
            }
            AppGroupStorage.shared.pendingSignupReferralCode = nil
            return (account, parsedReferral)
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
    /// Ignores any cloud `schedulesJson` so every device manages its own strictly local schedules.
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
        
        // Strictly ignore any server `schedulesJson` in V1 so schedules remain 100% device-local
        let account = UserAccount(
            id: deviceIdHash,
            fullName: fullName,
            email: returnedEmail,
            partnerEmail: partnerEmail,
            passwordHash: passwordHash,
            trialStartsAtMs: trialStartsAtMs,
            createdAtMs: createdAtMs,
            schedulesJson: nil,
            motivationCardsJson: motivationCardsJson,
            complianceLogs: parsedCompliance
        )
        
        AppGroupStorage.shared.saveUserAccount(account)
        if let parsedReferral = Self.parseReferralSummary(userDict["referralSummary"] as? [String: Any], fallbackAccount: account) {
            AppGroupStorage.shared.saveReferralStatus(parsedReferral, forEmail: returnedEmail)
        }
        if !parsedCompliance.isEmpty {
            AppGroupStorage.shared.saveDailySummaries(parsedCompliance)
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

    // MARK: - 8. 5-Friend Referrals Status & 48h Post-Signup Apply (/api/referrals/status & /api/referrals/apply)

    public func fetchReferralStatus(account: UserAccount) async -> ReferralStatus? {
        guard let url = URL(string: "\(baseUrl)/api/referrals/status") else { return nil }
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "email": cleanEmail
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        guard let (data, response) = try? await session.data(for: request),
              let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let parsed = Self.parseReferralSummary(json["referralSummary"] as? [String: Any], fallbackAccount: account) else {
            return nil
        }
        AppGroupStorage.shared.saveReferralStatus(parsed, forEmail: cleanEmail)
        return parsed
    }

    public func applyReferralCode(account: UserAccount, referralCode: String) async throws -> (String, ReferralStatus?) {
        guard let url = URL(string: "\(baseUrl)/api/referrals/apply") else {
            throw URLError(.badURL)
        }
        let cleanEmail = account.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let cleanCode = ReferralHelper.normalizeReferralCode(referralCode)
        let payload: [String: Any] = [
            "deviceIdHash": account.id,
            "email": cleanEmail,
            "referralCode": cleanCode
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
            throw URLError(.badServerResponse)
        }
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        if (200...299).contains(httpResponse.statusCode) {
            let msg = ((json?["message"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
                ?? "Referral code applied!"
            let summary = Self.parseReferralSummary(json?["referralSummary"] as? [String: Any], fallbackAccount: account)
            if let summary = summary {
                AppGroupStorage.shared.saveReferralStatus(summary, forEmail: cleanEmail)
            }
            return (msg, summary)
        } else {
            let errMsg = ((json?["error"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
                ?? "Unable to apply referral code."
            throw NSError(domain: "MakeTheMostReferrals", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errMsg])
        }
    }

    public static func parseReferralSummary(_ dict: [String: Any]?, fallbackAccount: UserAccount? = nil) -> ReferralStatus? {
        guard let dict = dict else { return nil }
        let rawTarget = (dict["targetCount"] as? NSNumber)?.intValue ?? ReferralHelper.referralsRequiredForBadge
        let target = rawTarget > 0 ? rawTarget : ReferralHelper.referralsRequiredForBadge
        let validated = max(0, (dict["validatedCount"] as? NSNumber)?.intValue ?? 0)
        let pending = max(0, (dict["pendingCount"] as? NSNumber)?.intValue ?? 0)
        let hasBadge = (dict["hasAmbassadorBadge"] as? Bool) ?? (validated >= target)
        let rawApplied = (dict["appliedReferralCode"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let applied = (rawApplied?.isEmpty == false && rawApplied != "null") ? rawApplied : nil
        let canApply = (dict["canApplyReferralCode"] as? Bool) ?? false
        var code = (dict["referralCode"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if code.isEmpty, let acc = fallbackAccount {
            code = ReferralHelper.generateLocalReferralCode(fullName: acc.fullName, userId: acc.id, email: acc.email)
        }
        return ReferralStatus(
            referralCode: code,
            targetCount: target,
            validatedCount: validated,
            pendingCount: pending,
            hasAmbassadorBadge: hasBadge,
            appliedReferralCode: applied,
            canApplyReferralCode: canApply
        )
    }
}
