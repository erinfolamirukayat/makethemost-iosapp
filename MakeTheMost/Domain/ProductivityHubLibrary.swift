import Foundation

// MARK: - 1. Verse of the Day Editorial Library (YouVersion-Inspired)

public struct VerseOfTheDayDevotion: Identifiable, Equatable {
    public var id: String { reference }
    public let themeTag: String
    public let reference: String
    public let verseText: String
    public let reflection: String
    public let prayerFocus: String
}

// MARK: - 2. Language Spark Flashcards & 1-Tap Quiz

public struct LanguageSparkCard: Identifiable, Equatable {
    public var id: String { "\(language.rawValue)_\(phrase)" }
    public let language: LanguageSparkLanguage
    public let categoryTag: String
    public let phrase: String
    public let pronunciation: String
    public let englishMeaning: String
    public let exampleSentence: String
    public let exampleTranslation: String
    public let quizOptions: [String] // 3 options including `englishMeaning`
}

// MARK: - 3. 1-Minute Book & Wisdom Insights

public struct BookInsightCard: Identifiable, Equatable {
    public var id: String { title }
    public let categoryTag: String
    public let title: String
    public let sourceInspiration: String
    public let insightBody: String
    public let oneMinuteAction: String
}

public enum ProductivityHubLibrary {
    
    /// Deterministic daily index from Gregorian day-of-year so "Verse of the Day" & "Phrase of the Day"
    /// feel fresh every morning while allowing "Next" browsing anytime.
    public static func dayOfYearSeed(for date: Date = Date()) -> Int {
        let cal = Calendar(identifier: .gregorian)
        let day = cal.ordinality(of: .day, in: .year, for: date) ?? 1
        return max(0, day - 1)
    }
    
    // MARK: - Curated Verse of the Day Devotionals
    
    public static let versesOfTheDay: [VerseOfTheDayDevotion] = [
        VerseOfTheDayDevotion(
            themeTag: "INTENTIONAL TIME",
            reference: "Ephesians 5:15–16 (NKJV)",
            verseText: "“See then that you walk circumspectly, not as fools but as wise, redeeming the time, because the days are evil.”",
            reflection: "Distraction steals life in five-minute fragments we barely notice. Redeeming the time means trading passive scrolling for presence with God and the work set before you right now.",
            prayerFocus: "Lord, anchor my attention in what matters today and guard my mind from restless noise."
        ),
        VerseOfTheDayDevotion(
            themeTag: "PEACE OVER NOISE",
            reference: "Isaiah 26:3 (NKJV)",
            verseText: "“You will keep him in perfect peace, whose mind is stayed on You, because he trusts in You.”",
            reflection: "Endless feeds promise relief from boredom or stress, yet leave the mind more scattered than before. True calm returns the moment our attention rests back on God.",
            prayerFocus: "Father, quiet every anxious impulse in me and steady my thoughts in Your peace."
        ),
        VerseOfTheDayDevotion(
            themeTag: "RENEWED FOCUS",
            reference: "Philippians 4:8 (NKJV)",
            verseText: "“Whatever things are true, whatever things are noble, whatever things are just, whatever things are pure, whatever things are lovely, whatever things are of good report… meditate on these things.”",
            reflection: "Whatever fills your screen shapes the tone of your spirit. Choosing one true, noble thought right now resets the trajectory of your whole hour.",
            prayerFocus: "Help me feed my mind with what is pure, life-giving, and worthy of attention."
        ),
        VerseOfTheDayDevotion(
            themeTag: "STRENGTH & SELF-CONTROL",
            reference: "2 Timothy 1:7 (NKJV)",
            verseText: "“For God has not given us a spirit of fear, but of power and of love and of a sound mind.”",
            reflection: "A sound, disciplined mind is already yours—not something you have to earn by willpower alone. Pause, breathe, and step back into this moment with clarity.",
            prayerFocus: "Thank You for giving me a sound, steady mind to walk in purpose today."
        ),
        VerseOfTheDayDevotion(
            themeTag: "WHOLEHEARTED WORK",
            reference: "Colossians 3:23 (NKJV)",
            verseText: "“And whatever you do, do it heartily, as to the Lord and not to men.”",
            reflection: "Even ordinary tasks become sacred when done with undivided focus. Give the next thirty minutes your full heart rather than divided attention.",
            prayerFocus: "Receive my work and study in this next hour as an offering of excellence."
        ),
        VerseOfTheDayDevotion(
            themeTag: "STILLNESS & TRUST",
            reference: "Psalm 46:10 (NKJV)",
            verseText: "“Be still, and know that I am God; I will be exalted among the nations, I will be exalted in the earth!”",
            reflection: "Stillness feels unfamiliar when our thumbs are trained to reach for constant stimulation. Let thirty seconds of quiet remind you that you don't need a feed to feel grounded.",
            prayerFocus: "Teach me to welcome quiet moments instead of rushing to fill them with noise."
        ),
        VerseOfTheDayDevotion(
            themeTag: "GUARDING YOUR HEART",
            reference: "Proverbs 4:23, 25 (NKJV)",
            verseText: "“Keep your heart with all diligence, for out of it spring the issues of life… Let your eyes look straight ahead, and your eyelids look right before you.”",
            reflection: "Where your eyes wander, your desires soon follow. Looking straight ahead at your calling today protects both your peace and your momentum.",
            prayerFocus: "Keep my eyes fixed straight ahead on the priorities You have placed in my hands."
        ),
        VerseOfTheDayDevotion(
            themeTag: "DAILY WISDOM",
            reference: "Psalm 90:12 (NKJV)",
            verseText: "“So teach us to number our days, that we may gain a heart of wisdom.”",
            reflection: "Wisdom grows when we treat today's hours as a gift rather than something to burn through. This single pause just saved you minutes you can invest meaningfully.",
            prayerFocus: "Grant me wisdom to invest this hour in something I will be glad I did tonight."
        ),
        VerseOfTheDayDevotion(
            themeTag: "COMMITTED PLANS",
            reference: "Proverbs 16:3 (NKJV)",
            verseText: "“Commit your works to the Lord, and your thoughts will be established.”",
            reflection: "Scattered thoughts often settle once we commit our next concrete step to God and begin moving on it.",
            prayerFocus: "I commit my next task into Your hands—establish my focus as I begin."
        ),
        VerseOfTheDayDevotion(
            themeTag: "NEW MERCIES",
            reference: "Lamentations 3:22–23 (NKJV)",
            verseText: "“Through the Lord’s mercies we are not consumed, because His compassions fail not. They are new every morning; great is Your faithfulness.”",
            reflection: "No matter how distracted earlier hours felt, every pause is a clean slate to restart your focus with grace.",
            prayerFocus: "Thank You for fresh mercy right now to make the most of the rest of today."
        )
    ]
    
    public static func verseForToday(offset: Int = 0, date: Date = Date()) -> VerseOfTheDayDevotion {
        let idx = (dayOfYearSeed(for: date) + max(0, offset)) % versesOfTheDay.count
        return versesOfTheDay[idx]
    }
    
    // MARK: - Curated Language Spark Cards (5 Languages with Mini-Quizzes)
    
    public static let languageCards: [LanguageSparkLanguage: [LanguageSparkCard]] = [
        .spanish: [
            LanguageSparkCard(
                language: .spanish,
                categoryTag: "DAILY FOCUS",
                phrase: "Paso a paso",
                pronunciation: "PAH-soh ah PAH-soh",
                englishMeaning: "Step by step",
                exampleSentence: "Vamos a lograrlo paso a paso.",
                exampleTranslation: "We are going to achieve it step by step.",
                quizOptions: ["Step by step", "Side by side", "Time after time"]
            ),
            LanguageSparkCard(
                language: .spanish,
                categoryTag: "CONVERSATION",
                phrase: "Vale la pena",
                pronunciation: "BAH-leh lah PEH-nah",
                englishMeaning: "It is worth it",
                exampleSentence: "El esfuerzo de hoy vale la pena.",
                exampleTranslation: "Today's effort is worth it.",
                quizOptions: ["It is too late", "It is worth it", "Wait a moment"]
            ),
            LanguageSparkCard(
                language: .spanish,
                categoryTag: "EVERYDAY PHRASE",
                phrase: "Aprovechar el día",
                pronunciation: "ah-proh-beh-CHAR el DEE-ah",
                englishMeaning: "Make the most of the day",
                exampleSentence: "Quiero aprovechar el día sin distracciones.",
                exampleTranslation: "I want to make the most of the day without distractions.",
                quizOptions: ["Close the door", "Make the most of the day", "Remember the past"]
            ),
            LanguageSparkCard(
                language: .spanish,
                categoryTag: "ESSENTIAL",
                phrase: "En seguida vuelvo",
                pronunciation: "en seh-GEE-dah BWEL-boh",
                englishMeaning: "I will be right back",
                exampleSentence: "Termino esta tarea y en seguida vuelvo.",
                exampleTranslation: "I'll finish this task and be right back.",
                quizOptions: ["I will be right back", "I completely agree", "Have a safe trip"]
            )
        ],
        .french: [
            LanguageSparkCard(
                language: .french,
                categoryTag: "DAILY FOCUS",
                phrase: "Petit à petit",
                pronunciation: "puh-TEE tah puh-TEE",
                englishMeaning: "Little by little",
                exampleSentence: "Petit à petit, l'oiseau fait son nid.",
                exampleTranslation: "Little by little, the bird builds its nest.",
                quizOptions: ["All at once", "Little by little", "Sooner or later"]
            ),
            LanguageSparkCard(
                language: .french,
                categoryTag: "CONVERSATION",
                phrase: "Ça vaut le coup",
                pronunciation: "sah voh luh KOO",
                englishMeaning: "It is worth a try",
                exampleSentence: "Reste concentré, ça vaut le coup.",
                exampleTranslation: "Stay focused, it is worth it.",
                quizOptions: ["It is worth a try", "It is raining outside", "What time is it"]
            ),
            LanguageSparkCard(
                language: .french,
                categoryTag: "EVERYDAY PHRASE",
                phrase: "Allons-y maintenant",
                pronunciation: "ah-lohn-ZEE man-tuh-NAHN",
                englishMeaning: "Let us go right now",
                exampleSentence: "Le plan est prêt, allons-y maintenant.",
                exampleTranslation: "The plan is ready, let's go right now.",
                quizOptions: ["See you tomorrow", "Let us go right now", "Thank you kindly"]
            )
        ],
        .german: [
            LanguageSparkCard(
                language: .german,
                categoryTag: "DAILY FOCUS",
                phrase: "Schritt für Schritt",
                pronunciation: "SHRIT fyoor SHRIT",
                englishMeaning: "Step by step",
                exampleSentence: "Wir kommen Schritt für Schritt ans Ziel.",
                exampleTranslation: "We reach the goal step by step.",
                quizOptions: ["Step by step", "Day and night", "Early in the morning"]
            ),
            LanguageSparkCard(
                language: .german,
                categoryTag: "ESSENTIAL",
                phrase: "Es lohnt sich",
                pronunciation: "es LOHNT zikh",
                englishMeaning: "It pays off / is worth it",
                exampleSentence: "Tiefe Konzentration lohnt sich immer.",
                exampleTranslation: "Deep concentration always pays off.",
                quizOptions: ["It is closed today", "It pays off / is worth it", "Please repeat that"]
            ),
            LanguageSparkCard(
                language: .german,
                categoryTag: "CONVERSATION",
                phrase: "Bleib dran",
                pronunciation: "BLYBE drahn",
                englishMeaning: "Stick with it",
                exampleSentence: "Du machst Fortschritte — bleib dran!",
                exampleTranslation: "You're making progress — stick with it!",
                quizOptions: ["Turn around", "Stick with it", "Take a seat"]
            )
        ],
        .yoruba: [
            LanguageSparkCard(
                language: .yoruba,
                categoryTag: "WISDOM & FOCUS",
                phrase: "Ìgbésẹ̀ kọ̀ọ̀kan",
                pronunciation: "ee-gbeh-SEH koh-oh-KAHN",
                englishMeaning: "One step at a time",
                exampleSentence: "Ìgbésẹ̀ kọ̀ọ̀kan ni a fi ń gun òkè.",
                exampleTranslation: "One step at a time is how we climb a mountain.",
                quizOptions: ["One step at a time", "Good morning friend", "Welcome back home"]
            ),
            LanguageSparkCard(
                language: .yoruba,
                categoryTag: "ENCOURAGEMENT",
                phrase: "Má ṣe juwọ́ sílẹ̀",
                pronunciation: "MAH sheh joo-WOH see-LEH",
                englishMeaning: "Do not give up",
                exampleSentence: "Má ṣe juwọ́ sílẹ̀ lórí èròǹgbà rẹ.",
                exampleTranslation: "Do not give up on your goal.",
                quizOptions: ["Come and eat", "Do not give up", "Where are you going"]
            ),
            LanguageSparkCard(
                language: .yoruba,
                categoryTag: "INTENTIONALITY",
                phrase: "Àkókò ṣeyebíye",
                pronunciation: "ah-KOH-koh sheh-yeh-BEE-yeh",
                englishMeaning: "Time is precious",
                exampleSentence: "Àkókò ṣeyebíye, lo tirẹ̀ dáadáa.",
                exampleTranslation: "Time is precious, use yours well.",
                quizOptions: ["Time is precious", "The weather is cool", "Thank you very much"]
            )
        ],
        .italian: [
            LanguageSparkCard(
                language: .italian,
                categoryTag: "DAILY FOCUS",
                phrase: "Un passo alla volta",
                pronunciation: "oon PAH-soh AH-lah VOHL-tah",
                englishMeaning: "One step at a time",
                exampleSentence: "Facciamo tutto un passo alla volta.",
                exampleTranslation: "Let's do everything one step at a time.",
                quizOptions: ["Once upon a time", "One step at a time", "See you tonight"]
            ),
            LanguageSparkCard(
                language: .italian,
                categoryTag: "CONVERSATION",
                phrase: "Ne vale la pena",
                pronunciation: "neh VAH-leh lah PEH-nah",
                englishMeaning: "It is well worth it",
                exampleSentence: "Studiare con calma ne vale la pena.",
                exampleTranslation: "Studying calmly is well worth it.",
                quizOptions: ["It is well worth it", "Excuse me please", "Where is the station"]
            )
        ]
    ]
    
    public static func languageCard(for language: LanguageSparkLanguage, offset: Int = 0, date: Date = Date()) -> LanguageSparkCard {
        let list = languageCards[language] ?? languageCards[.spanish]!
        let idx = (dayOfYearSeed(for: date) + max(0, offset)) % list.count
        return list[idx]
    }
    
    // MARK: - Curated 1-Minute Book & Focus Insights
    
    public static let bookInsights: [BookInsightCard] = [
        BookInsightCard(
            categoryTag: "DEEP WORK",
            title: "Attention Residue Costs More Than 30 Seconds",
            sourceInspiration: "Cognitive Focus Principle",
            insightBody: "A " + "\"quick 30-second check\"" + " of a social feed leaves attention residue in working memory for up to 15 minutes afterward. Protecting uninterrupted blocks is what makes complex work feel effortless instead of exhausting.",
            oneMinuteAction: "Pick one single task and stay with it for the next 15 minutes before switching tabs."
        ),
        BookInsightCard(
            categoryTag: "HABIT ARCHITECTURE",
            title: "Urges Peak and Pass Within 90 Seconds",
            sourceInspiration: "Behavioral Neuroscience",
            insightBody: "Most phone-checking is triggered by a micro-moment of friction—a hard sentence, waiting for a page to load, or mild fatigue. When you don't feed that urge immediately, it fades within 60 to 90 seconds.",
            oneMinuteAction: "Notice what triggered reaching for your phone right now, take one slow breath, and return to what was in front of you."
        ),
        BookInsightCard(
            categoryTag: "COMPOUNDING DISCIPLINE",
            title: "Votes for the Person You Are Becoming",
            sourceInspiration: "Identity-Based Habits",
            insightBody: "Every time you intercept an automatic scroll and choose an intentional action instead, you cast a concrete vote for being a focused, purposeful person. Small wins compound faster than dramatic resolutions.",
            oneMinuteAction: "Write down or finish the smallest two-minute piece of your most important priority today."
        ),
        BookInsightCard(
            categoryTag: "REST & CLARITY",
            title: "Real Rest Is Quiet, Not High-Stimulation",
            sourceInspiration: "Digital Minimalism",
            insightBody: "Rapid-fire short videos feel like a break, yet force your brain to process dozens of emotional context switches per minute. Genuine mental recovery comes from low-stimulation pauses: stretching, prayer, water, or looking out a window.",
            oneMinuteAction: "Look away from all screens at something 20 feet away for 20 seconds and relax your shoulders."
        ),
        BookInsightCard(
            categoryTag: "ESSENTIALISM",
            title: "Trade Popularity of Inputs for Quality of Output",
            sourceInspiration: "Creative Stewardship",
            insightBody: "Consuming what everyone else is watching makes you think like everyone else. Guarding quiet hours for reading, reflection, and creation builds depth that noisy feeds can never replicate.",
            oneMinuteAction: "Read two pages of a book you actually care about—or jot down one original thought."
        )
    ]
    
    public static func bookInsightForToday(offset: Int = 0, date: Date = Date()) -> BookInsightCard {
        let idx = (dayOfYearSeed(for: date) + max(0, offset)) % bookInsights.count
        return bookInsights[idx]
    }
}
