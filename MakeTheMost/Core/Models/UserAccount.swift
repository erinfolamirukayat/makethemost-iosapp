import Foundation

public struct UserAccount: Codable, Equatable {
    public var id: String
    public var fullName: String
    public let email: String // Immutable account email matching client & server rules
    public var partnerEmail: String
    public var passwordHash: String
    public var trialStartsAtMs: Int64
    public var createdAtMs: Int64
    public var schedulesJson: String?
    public var motivationCardsJson: String?
    public var complianceLogs: [DailyComplianceSummary]?
    
    public init(
        id: String = "usr_\(UUID().uuidString.prefix(8).lowercased())",
        fullName: String = "Member",
        email: String = "",
        partnerEmail: String = "",
        passwordHash: String = "",
        trialStartsAtMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        createdAtMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        schedulesJson: String? = nil,
        motivationCardsJson: String? = nil,
        complianceLogs: [DailyComplianceSummary]? = nil
    ) {
        self.id = id
        self.fullName = fullName
        self.email = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.partnerEmail = partnerEmail
        self.passwordHash = passwordHash
        self.trialStartsAtMs = trialStartsAtMs
        self.createdAtMs = createdAtMs
        self.schedulesJson = schedulesJson
        self.motivationCardsJson = motivationCardsJson
        self.complianceLogs = complianceLogs
    }
}

public struct DailyComplianceSummary: Codable, Equatable {
    public var dateIso: String
    public var makeTheMostScheduledMinutes: Int
    public var makeTheMostBypassedMinutes: Int
    public var brutalFastScheduledMinutes: Int
    public var brutalFastBrokenMinutes: Int
    
    public init(
        dateIso: String,
        makeTheMostScheduledMinutes: Int = 0,
        makeTheMostBypassedMinutes: Int = 0,
        brutalFastScheduledMinutes: Int = 0,
        brutalFastBrokenMinutes: Int = 0
    ) {
        self.dateIso = dateIso
        self.makeTheMostScheduledMinutes = makeTheMostScheduledMinutes
        self.makeTheMostBypassedMinutes = makeTheMostBypassedMinutes
        self.brutalFastScheduledMinutes = brutalFastScheduledMinutes
        self.brutalFastBrokenMinutes = brutalFastBrokenMinutes
    }
    
    public var combinedScheduledMinutes: Int {
        makeTheMostScheduledMinutes + brutalFastScheduledMinutes
    }
    
    public var combinedNonAdheredMinutes: Int {
        min(combinedScheduledMinutes, makeTheMostBypassedMinutes + brutalFastBrokenMinutes)
    }
    
    public var combinedAdheredMinutes: Int {
        max(0, combinedScheduledMinutes - combinedNonAdheredMinutes)
    }
}

public struct MonthlyComplianceReport: Equatable {
    public let combinedScheduledMinutes: Int
    public let combinedAdheredMinutes: Int
    public let combinedAdherencePercentage: Double
    
    public var hasMetMinimumScheduledHours: Bool {
        combinedScheduledMinutes >= 30 * 60
    }
    
    public var qualifiesForMonthlyGoal: Bool {
        hasMetMinimumScheduledHours && combinedAdherencePercentage >= 75.0
    }
    
    public static func calculate(from summaries: [DailyComplianceSummary]) -> MonthlyComplianceReport {
        let totalSched = summaries.reduce(0) { $0 + $1.combinedScheduledMinutes }
        let totalAdhered = summaries.reduce(0) { $0 + $1.combinedAdheredMinutes }
        let pct: Double
        if totalSched <= 0 {
            pct = 100.0
        } else {
            pct = min(100.0, max(0.0, (Double(totalAdhered) / Double(totalSched)) * 100.0))
        }
        return MonthlyComplianceReport(
            combinedScheduledMinutes: totalSched,
            combinedAdheredMinutes: totalAdhered,
            combinedAdherencePercentage: pct
        )
    }
}
