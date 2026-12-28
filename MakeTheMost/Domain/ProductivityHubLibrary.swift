import Foundation

// MARK: - 1. Verse of the Day Editorial Model (YouVersion-Inspired)

public struct VerseOfTheDayDevotion: Identifiable, Codable, Equatable {
    public var id: String { reference }
    public let themeTag: String
    public let reference: String
    public let verseText: String
    public let reflection: String
    public let prayerFocus: String
    
    public init(
        themeTag: String,
        reference: String,
        verseText: String,
        reflection: String,
        prayerFocus: String
    ) {
        self.themeTag = themeTag
        self.reference = reference
        self.verseText = verseText
        self.reflection = reflection
        self.prayerFocus = prayerFocus
    }
}

// MARK: - 2. Language Spark Flashcards & 1-Tap Quiz Model

public struct LanguageSparkCard: Identifiable, Codable, Equatable {
    public var id: String { "\(language.rawValue)_\(phrase)" }
    public let language: LanguageSparkLanguage
    public let categoryTag: String
    public let phrase: String
    public let pronunciation: String
    public let englishMeaning: String
    public let exampleSentence: String
    public let exampleTranslation: String
    public let quizOptions: [String] // 3 distinct options including `englishMeaning`
    
    public init(
        language: LanguageSparkLanguage,
        categoryTag: String,
        phrase: String,
        pronunciation: String,
        englishMeaning: String,
        exampleSentence: String,
        exampleTranslation: String,
        quizOptions: [String]
    ) {
        self.language = language
        self.categoryTag = categoryTag
        self.phrase = phrase
        self.pronunciation = pronunciation
        self.englishMeaning = englishMeaning
        self.exampleSentence = exampleSentence
        self.exampleTranslation = exampleTranslation
        self.quizOptions = quizOptions
    }
}

// MARK: - 3. 1-Minute Book & Wisdom Insights Model

public struct BookInsightCard: Identifiable, Codable, Equatable {
    public var id: String { title }
    public let categoryTag: String
    public let title: String
    public let sourceInspiration: String
    public let insightBody: String
    public let oneMinuteAction: String
    
    public init(
        categoryTag: String,
        title: String,
        sourceInspiration: String,
        insightBody: String,
        oneMinuteAction: String
    ) {
        self.categoryTag = categoryTag
        self.title = title
        self.sourceInspiration = sourceInspiration
        self.insightBody = insightBody
        self.oneMinuteAction = oneMinuteAction
    }
}

public enum ProductivityHubLibrary {
    
    /// Deterministic daily index from Gregorian day-of-year so "Verse of the Day", "Phrase of the Day",
    /// and "1-Min Insight" rotate automatically every morning while allowing instant 0ms offline browsing.
    public static func dayOfYearSeed(for date: Date = Date()) -> Int {
        let cal = Calendar(identifier: .gregorian)
        let day = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        return max(0, day - 1)
    }
    
    /// 100 curated NKJV Verse of the Day devotionals
    public static let versesOfTheDay: [VerseOfTheDayDevotion] = ProductivityHubOfflinePack.loaded.verses
    
    /// 150 curated Language Spark flashcards (30 each across Spanish, French, German, Yoruba, Italian)
    public static let languageCards: [LanguageSparkLanguage: [LanguageSparkCard]] = {
        var mapped: [LanguageSparkLanguage: [LanguageSparkCard]] = [:]
        for (rawKey, list) in ProductivityHubOfflinePack.loaded.languages {
            if let lang = LanguageSparkLanguage(rawValue: rawKey) {
                mapped[lang] = list
            }
        }
        return mapped
    }()
    
    /// 60 curated 1-Minute Book & Focus Insights
    public static let bookInsights: [BookInsightCard] = ProductivityHubOfflinePack.loaded.bookInsights
    
    public static func verseForToday(offset: Int = 0, date: Date = Date()) -> VerseOfTheDayDevotion {
        let idx = (dayOfYearSeed(for: date) + max(0, offset)) % versesOfTheDay.count
        return versesOfTheDay[idx]
    }
    
    public static func languageCard(for language: LanguageSparkLanguage, offset: Int = 0, date: Date = Date()) -> LanguageSparkCard {
        let list = languageCards[language] ?? languageCards[.spanish]!
        let idx = (dayOfYearSeed(for: date) + max(0, offset)) % list.count
        return list[idx]
    }
    
    public static func bookInsightForToday(offset: Int = 0, date: Date = Date()) -> BookInsightCard {
        let idx = (dayOfYearSeed(for: date) + max(0, offset)) % bookInsights.count
        return bookInsights[idx]
    }
}
