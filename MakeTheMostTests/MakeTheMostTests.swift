import XCTest
@testable import MakeTheMost

final class MakeTheMostTests: XCTestCase {

    // MARK: - 1. First/Last Name Split, Strict Email Validation, & 8+ Char Sign-Up Password

    func testSplitAndCombineFullName() throws {
        let splitTwo = AuthValidators.splitFullName("Erin Folami")
        XCTAssertEqual(splitTwo.firstName, "Erin")
        XCTAssertEqual(splitTwo.lastName, "Folami")

        let splitMulti = AuthValidators.splitFullName("  Ada   Lovelace Byron  ")
        XCTAssertEqual(splitMulti.firstName, "Ada")
        XCTAssertEqual(splitMulti.lastName, "Lovelace Byron")

        let splitSingle = AuthValidators.splitFullName("Cher")
        XCTAssertEqual(splitSingle.firstName, "Cher")
        XCTAssertEqual(splitSingle.lastName, "")

        let splitEmpty = AuthValidators.splitFullName(nil)
        XCTAssertEqual(splitEmpty.firstName, "")
        XCTAssertEqual(splitEmpty.lastName, "")

        // Missing First Name
        switch AuthValidators.validateAndCombineName(firstName: "   ", lastName: "Folami") {
        case .success:
            XCTFail("Expected missing first name error")
        case .failure(let err):
            XCTAssertEqual(err.message, "Please enter your first name.")
        }

        // Missing Last Name
        switch AuthValidators.validateAndCombineName(firstName: "Erin", lastName: "  ") {
        case .success:
            XCTFail("Expected missing last name error")
        case .failure(let err):
            XCTAssertEqual(err.message, "Please enter your last name.")
        }

        // Valid combination
        let combined = try AuthValidators.validateAndCombineName(firstName: "  Erin ", lastName: " Folami  ").get()
        XCTAssertEqual(combined, "Erin Folami")
    }

    func testStrictEmailValidation() {
        let validEmails = [
            "erin@example.com",
            "user.name+tag@celebron.co",
            "o'connor_123@sub.domain.org",
            "a@bc.de",
            "TEAM@MAKETHEMOST.APP"
        ]
        for email in validEmails {
            XCTAssertTrue(AuthValidators.isValidEmailAddress(email), "Expected valid email: \(email)")
        }

        let invalidEmails = [
            "",
            "a@b",
            "user@gmail",
            "user@gmail,com",
            "user@.com",
            "user@domain..com",
            ".user@domain.com",
            "user.@domain.com",
            "user..name@domain.com",
            "user@-domain.com",
            "user@domain-.com",
            "user@domain.c",
            "user@domain.123",
            "user name@domain.com",
            "user@@domain.com",
            "@domain.com",
            "user@"
        ]
        for email in invalidEmails {
            XCTAssertFalse(AuthValidators.isValidEmailAddress(email), "Expected invalid email: \(email)")
        }
    }

    func testSignUpPasswordStrengthAndLegacySignInHashCompatibility() {
        // Sign Up enforces >= 8 chars with >= 1 letter and >= 1 number
        XCTAssertEqual(
            AuthValidators.validateNewPasswordStrength("Abc1234"),
            "Password must be at least 8 characters long."
        )
        XCTAssertEqual(
            AuthValidators.validateNewPasswordStrength("Abcdefgh"),
            "Password must include at least 1 letter and 1 number."
        )
        XCTAssertEqual(
            AuthValidators.validateNewPasswordStrength("12345678"),
            "Password must include at least 1 letter and 1 number."
        )
        XCTAssertNil(AuthValidators.validateNewPasswordStrength("Focus2026"))
        XCTAssertNil(AuthValidators.validateNewPasswordStrength("makethemost1"))

        // Legacy tester password ("pass") still hashes cleanly to 64-char lowercase SHA-256 for Sign In
        let legacyHash = NeonAPIClient.sha256("pass")
        XCTAssertEqual(legacyHash.count, 64)
        XCTAssertEqual(legacyHash, legacyHash.lowercased())
    }

    // MARK: - 2 & 3. 5-Second Password-Free Sign-Out & Strictly Device-Local Schedules

    func testFiveSecondSignOutAndDeviceLocalSchedulesPersistence() {
        XCTAssertEqual(AuthValidators.signOutCoolingSeconds, 5)
        XCTAssertEqual(AppState.signOutCoolingSeconds, 5)
        XCTAssertFalse(AuthValidators.canExecuteSignOutAfterCooling(elapsedCoolingSeconds: 4))
        XCTAssertTrue(AuthValidators.canExecuteSignOutAfterCooling(elapsedCoolingSeconds: 5))

        // Verify cloud `schedulesJson` is strictly ignored on Sign In
        let localSchedule = MakeTheMostSchedule(id: "local-1", name: "Morning Focus")
        let fakeCloudJson = "[{\"id\":\"cloud-99\",\"name\":\"Android Cloud Schedule\"}]"

        let resolvedWithLocal = AppState.resolveLocalSchedulesOnSignIn(
            localSchedules: [localSchedule],
            cloudSchedulesJson: fakeCloudJson
        )
        XCTAssertEqual(resolvedWithLocal.map(\.id), ["local-1"])

        let resolvedWhenEmpty = AppState.resolveLocalSchedulesOnSignIn(
            localSchedules: [],
            cloudSchedulesJson: fakeCloudJson
        )
        XCTAssertTrue(resolvedWhenEmpty.isEmpty, "Empty local device must NOT restore cloud schedulesJson in V1")

        // Verify isolated UserDefaults preserves local schedules across Sign Out -> Sign In
        let suiteName = "com.makethemost.tests.\(UUID().uuidString)"
        let isolatedDefaults = UserDefaults(suiteName: suiteName)!
        defer { isolatedDefaults.removePersistentDomain(forName: suiteName) }

        let storage = AppGroupStorage(defaults: isolatedDefaults)
        let user = UserAccount(
            id: "usr_test1234",
            fullName: "Erin Folami",
            email: "erin@celebron.co",
            partnerEmail: "",
            passwordHash: NeonAPIClient.sha256("Focus2026")
        )
        storage.saveUserAccount(user)
        storage.saveSchedules([localSchedule], forEmail: user.email)
        XCTAssertEqual(storage.loadSchedules(forEmail: user.email).count, 1)

        // Sign out pauses active session while preserving local schedules on device
        storage.clearActiveUserSession()
        XCTAssertNil(storage.loadUserAccount())
        XCTAssertTrue(storage.loadSchedules().isEmpty, "Active extension mirror should pause while signed out")

        // Signing back in restores the user's device-local schedules
        storage.saveUserAccount(user)
        let reloaded = storage.loadSchedules(forEmail: user.email)
        XCTAssertEqual(reloaded.map(\.name), ["Morning Focus"])
    }

    // MARK: - 4. Word-Highlighted Typing Challenges + Chat-Friendly Punctuation

    func testWordSequenceAlignmentHighlightingAndCorrectionHints() {
        let target = "Let your eyes look straight ahead."

        // 1. Typo in word 2 ("yuor") followed by accurate words ("eyes look"):
        //    "your" must highlight .error without turning "eyes" or "look" red!
        let midTypo = ChallengeEngine.validateTyping(
            targetText: target,
            previousInput: "Let yuor eyes loo",
            newInput: "Let yuor eyes look "
        )
        XCTAssertFalse(midTypo.isComplete)
        XCTAssertEqual(midTypo.errorWordCount, 1)
        XCTAssertEqual(midTypo.wordSpans[0].status, .correct) // "Let"
        XCTAssertEqual(midTypo.wordSpans[1].status, .error)   // "your" (typed "yuor")
        XCTAssertEqual(midTypo.wordSpans[2].status, .correct) // "eyes" stays Emerald!
        XCTAssertEqual(midTypo.wordSpans[3].status, .correct) // "look" stays Emerald!
        XCTAssertEqual(midTypo.wordSpans[4].status, .activePrefix) // "straight" cursor
        XCTAssertEqual(midTypo.wordSpans[5].status, .untyped) // "ahead."
        XCTAssertEqual(midTypo.errorHint, "Fix word: \"yuor\" → \"your\"")

        // 2. Skipped word ("your") highlights only "your" as skipped error, aligning "eyes" & "look" accurately
        let skipped = ChallengeEngine.validateTyping(
            targetText: target,
            previousInput: "Let eyes loo",
            newInput: "Let eyes look "
        )
        XCTAssertEqual(skipped.wordSpans[0].status, .correct)
        XCTAssertEqual(skipped.wordSpans[1].status, .error)
        XCTAssertTrue(skipped.wordSpans[1].isSkipped)
        XCTAssertEqual(skipped.wordSpans[2].status, .correct)
        XCTAssertEqual(skipped.wordSpans[3].status, .correct)
        XCTAssertEqual(skipped.errorHint, "Fix word: Skipped word: \"your\"")

        // 3. Valid active word prefix does not flash red
        let activeValid = ChallengeEngine.validateTyping(
            targetText: target,
            previousInput: "Let y",
            newInput: "Let yo"
        )
        XCTAssertTrue(activeValid.isValidPrefix)
        XCTAssertEqual(activeValid.errorWordCount, 0)
        XCTAssertNil(activeValid.errorHint)
        XCTAssertEqual(activeValid.wordSpans[1].status, .activePrefix)
        XCTAssertEqual(activeValid.wordSpans[1].activeMatchedPrefixLen, 2)

        // 4. Anti-paste / anti-autocomplete guard (> 2 chars inserted at once)
        let pasted = ChallengeEngine.validateTyping(
            targetText: target,
            previousInput: "Let ",
            newInput: "Let your"
        )
        XCTAssertTrue(pasted.pasteDetected)
        XCTAssertFalse(pasted.isComplete)

        // 5. Smart curly apostrophe normalization + strict case sensitivity
        XCTAssertEqual(ChallengeEngine.normalizeKeyboardTypography("don\u{2019}t"), "don't")
        let wrongCase = ChallengeEngine.validateTyping(
            targetText: target,
            previousInput: "le",
            newInput: "let "
        )
        XCTAssertEqual(wrongCase.wordSpans[0].status, .error)

        // 6. Exact completion on final word without needing a trailing space
        let complete = ChallengeEngine.validateTyping(
            targetText: target,
            previousInput: "Let your eyes look straight ahead",
            newInput: "Let your eyes look straight ahead."
        )
        XCTAssertTrue(complete.isComplete)
        XCTAssertEqual(complete.accuracyPercentage, 100)
        XCTAssertNil(complete.errorHint)
    }

    func testAllScriptureAndQuotePromptsUseStrictlyChatFriendlyPunctuation() {
        let allowedPattern = #"^[A-Za-z0-9 .,?]+$"#

        var totalScriptures = 0
        for (difficulty, list) in NkjvScriptureLibrary.passages {
            XCTAssertFalse(list.isEmpty, "Expected passages for \(difficulty)")
            for prompt in list {
                totalScriptures += 1
                XCTAssertNotNil(
                    prompt.text.range(of: allowedPattern, options: .regularExpression),
                    "Disallowed punctuation in Scripture \(prompt.reference): \(prompt.text)"
                )
            }
        }
        XCTAssertEqual(totalScriptures, 100)

        var totalQuotes = 0
        for (difficulty, list) in ProductivityQuoteLibrary.quotes {
            XCTAssertFalse(list.isEmpty, "Expected quotes for \(difficulty)")
            for quote in list {
                totalQuotes += 1
                XCTAssertNotNil(
                    quote.text.range(of: allowedPattern, options: .regularExpression),
                    "Disallowed punctuation in Quote by \(quote.author): \(quote.text)"
                )
            }
        }
        XCTAssertGreaterThanOrEqual(totalQuotes, 60)
    }

    // MARK: - 5. Randomized Cognitive Mental Math (Without Streak Reset to Problem 1)

    func testRandomizedMathGauntletCountsPositiveWholeAnswersAndNonMemorizableVariety() {
        XCTAssertEqual(
            ChallengeCategory.cognitiveMath.description,
            "Solve multi-step mental arithmetic problems to sharpen your focus"
        )
        XCTAssertEqual(ChallengeDifficulty.easy.displayName, "Standard")
        XCTAssertEqual(ChallengeDifficulty.medium.displayName, "Challenging")
        XCTAssertEqual(ChallengeDifficulty.brutal.displayName, "Intense")

        let standard = ChallengeEngine.generateMathGauntlet(difficulty: .easy)
        let challenging = ChallengeEngine.generateMathGauntlet(difficulty: .medium)
        let intense = ChallengeEngine.generateMathGauntlet(difficulty: .brutal)

        XCTAssertEqual(standard.count, 3)
        XCTAssertEqual(challenging.count, 5)
        XCTAssertEqual(intense.count, 8)

        for gauntlet in [standard, challenging, intense] {
            let uniqueExpressions = Set(gauntlet.map(\.expression))
            XCTAssertEqual(uniqueExpressions.count, gauntlet.count, "Expected non-duplicate problems within session")
            for problem in gauntlet {
                XCTAssertGreaterThan(problem.expectedAnswer, 0, "Expected positive whole-number answer for \(problem.expression)")
            }
        }

        // Verify sessions generate varied problems rather than a static memorizable list
        var distinctFirstExpressions = Set<String>()
        for _ in 0..<6 {
            distinctFirstExpressions.insert(ChallengeEngine.generateMathGauntlet(difficulty: .medium)[0].expression)
        }
        XCTAssertGreaterThan(distinctFirstExpressions.count, 1)
    }

    func testMathSubmissionKeepsCurrentProblemOnWrongAnswer() {
        // Wrong answer on Problem 2 (index 1 of 5) must stay on index 1 (NO reset to Problem 1!)
        let wrongEval = ChallengeEngine.evaluateMathSubmission(
            currentIndex: 1,
            totalProblems: 5,
            expectedAnswer: 84,
            rawAnswerInput: "99"
        )
        XCTAssertFalse(wrongEval.isCorrect)
        XCTAssertFalse(wrongEval.isGauntletComplete)
        XCTAssertEqual(wrongEval.nextProblemIndex, 1)
        XCTAssertEqual(wrongEval.feedbackMessage, "Incorrect — try Problem 2 again.")

        // Non-numeric input stays on Problem 2
        let blankEval = ChallengeEngine.evaluateMathSubmission(
            currentIndex: 1,
            totalProblems: 5,
            expectedAnswer: 84,
            rawAnswerInput: "   "
        )
        XCTAssertFalse(blankEval.isCorrect)
        XCTAssertEqual(blankEval.nextProblemIndex, 1)

        // Correct answer on Problem 2 advances to Problem 3 (index 2)
        let rightEval = ChallengeEngine.evaluateMathSubmission(
            currentIndex: 1,
            totalProblems: 5,
            expectedAnswer: 84,
            rawAnswerInput: "84"
        )
        XCTAssertTrue(rightEval.isCorrect)
        XCTAssertFalse(rightEval.isGauntletComplete)
        XCTAssertEqual(rightEval.nextProblemIndex, 2)
        XCTAssertEqual(rightEval.feedbackMessage, "Correct! Keep going.")

        // Correct answer on final problem completes gauntlet
        let finalEval = ChallengeEngine.evaluateMathSubmission(
            currentIndex: 4,
            totalProblems: 5,
            expectedAnswer: 120,
            rawAnswerInput: "120"
        )
        XCTAssertTrue(finalEval.isCorrect)
        XCTAssertTrue(finalEval.isGauntletComplete)
        XCTAssertEqual(finalEval.feedbackMessage, "All problems solved!")
    }

    // MARK: - 7. Troubleshooting Banner Visibility & 3-Distinct-Calendar-Days Auto-Close

    func testTroubleshootingBannerVisibilityAndThreeDistinctDaysAutoClose() {
        // Hidden when 0 schedules exist or Screen Time is off
        XCTAssertFalse(
            TroubleshootingHelper.shouldShowDashboardBanner(
                hasAtLeastOneSchedule: false,
                isScreenTimeAuthorized: true,
                isBannerDismissedByUser: false,
                verifiedInterceptionDayCount: 0
            )
        )
        XCTAssertFalse(
            TroubleshootingHelper.shouldShowDashboardBanner(
                hasAtLeastOneSchedule: true,
                isScreenTimeAuthorized: false,
                isBannerDismissedByUser: false,
                verifiedInterceptionDayCount: 0
            )
        )

        // Visible once >= 1 schedule exists & Screen Time is authorized (days 0, 1, 2)
        let suiteName = "com.makethemost.banner.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storage = AppGroupStorage(defaults: defaults)

        XCTAssertTrue(
            TroubleshootingHelper.shouldShowDashboardBanner(
                hasAtLeastOneSchedule: true,
                isScreenTimeAuthorized: true,
                isBannerDismissedByUser: storage.isTroubleshootingBannerDismissed,
                verifiedInterceptionDayCount: storage.verifiedInterceptionDayCount
            )
        )

        // Day 1 (including duplicate event on same calendar day) -> count = 1, still visible
        storage.recordVerifiedInterceptionDay(todayIso: "2026-12-09")
        storage.recordVerifiedInterceptionDay(todayIso: "2026-12-09")
        XCTAssertEqual(storage.verifiedInterceptionDayCount, 1)
        XCTAssertFalse(storage.isTroubleshootingBannerDismissed)

        // Day 2 -> count = 2, still visible
        storage.recordVerifiedInterceptionDay(todayIso: "2026-12-10")
        XCTAssertEqual(storage.verifiedInterceptionDayCount, 2)
        XCTAssertTrue(
            TroubleshootingHelper.shouldShowDashboardBanner(
                hasAtLeastOneSchedule: true,
                isScreenTimeAuthorized: true,
                isBannerDismissedByUser: storage.isTroubleshootingBannerDismissed,
                verifiedInterceptionDayCount: storage.verifiedInterceptionDayCount
            )
        )

        // Day 3 -> count = 3, auto-closes permanently!
        storage.recordVerifiedInterceptionDay(todayIso: "2026-12-11")
        XCTAssertEqual(storage.verifiedInterceptionDayCount, 3)
        XCTAssertTrue(storage.isTroubleshootingBannerDismissed)
        XCTAssertFalse(
            TroubleshootingHelper.shouldShowDashboardBanner(
                hasAtLeastOneSchedule: true,
                isScreenTimeAuthorized: true,
                isBannerDismissedByUser: storage.isTroubleshootingBannerDismissed,
                verifiedInterceptionDayCount: storage.verifiedInterceptionDayCount
            )
        )
    }

    // MARK: - 8. Upgrade 1: Single-App Active Call Safety (Never Globally Unshielding All Blocked Apps)

    func testVoipCallShieldPolicyNeverGloballyUnshieldsAppsDuringActiveCalls() {
        // Normal active focus window (no call): both apps & web domains are shielded
        let normalFocus = VoipCallShieldPolicy.evaluate(
            scheduleRequiresShield: true,
            isInRewardWindow: false,
            hasActiveVoipOrCellularCall: false
        )
        XCTAssertTrue(normalFocus.shouldShieldApplications)
        XCTAssertTrue(normalFocus.shouldShieldWebDomains)

        // Active cellular / VoIP / Google Meet call: global app & web shields MUST stay ON
        // (only the single calling ApplicationToken tapped via "Return to Active Call" is exempted per token!)
        let duringVoipCall = VoipCallShieldPolicy.evaluate(
            scheduleRequiresShield: true,
            isInRewardWindow: false,
            hasActiveVoipOrCellularCall: true
        )
        XCTAssertTrue(duringVoipCall.shouldShieldApplications)
        XCTAssertTrue(duringVoipCall.shouldShieldWebDomains)

        // Hang-up: full shields remain enforced
        let afterHangUp = VoipCallShieldPolicy.evaluate(
            scheduleRequiresShield: true,
            isInRewardWindow: false,
            hasActiveVoipOrCellularCall: false
        )
        XCTAssertTrue(afterHangUp.shouldShieldApplications)
        XCTAssertTrue(afterHangUp.shouldShieldWebDomains)

        // 15-minute reward window: both unshielded
        let inReward = VoipCallShieldPolicy.evaluate(
            scheduleRequiresShield: true,
            isInRewardWindow: true,
            hasActiveVoipOrCellularCall: false
        )
        XCTAssertFalse(inReward.shouldShieldApplications)
        XCTAssertFalse(inReward.shouldShieldWebDomains)
    }

    // MARK: - 9. Active Schedule Anti-Tamper Lock & Today-Anchored Time Picker

    func testActiveScheduleAntiTamperLockAndTimePickerTodayAnchoring() {
        let cal = Calendar.current
        let baseToday = Date()

        // 1. Verify TimeWheelPickerModal anchors strictly to today's date without Year-0001 LMT shifts
        for testMins in [0, 9 * 60, 11 * 60 + 5, 22 * 60 + 37, 23 * 60 + 59] {
            let anchored = TimeWheelPickerModal.dateAnchoredToday(minutesFromMidnight: testMins, referenceDate: baseToday)
            let comps = cal.dateComponents([.year, .hour, .minute], from: anchored)
            XCTAssertEqual(comps.year, cal.component(.year, from: baseToday))
            XCTAssertEqual((comps.hour ?? -1) * 60 + (comps.minute ?? -1), testMins)
        }

        // 2. Same-day schedule (9:00 AM - 5:00 PM): locked inside window, editable outside window
        let daytimeSchedule = MakeTheMostSchedule(
            id: "day-1",
            name: "Work Focus",
            startTimeMinutes: 9 * 60,
            endTimeMinutes: 17 * 60
        )
        let at1030Am = cal.date(bySettingHour: 10, minute: 30, second: 0, of: baseToday)!
        let at830Pm = cal.date(bySettingHour: 20, minute: 30, second: 0, of: baseToday)!

        XCTAssertTrue(ScheduleEvaluator.isScheduleCurrentlyActive(schedule: daytimeSchedule, now: at1030Am))
        XCTAssertFalse(ScheduleEvaluator.canEditScheduleSettings(schedule: daytimeSchedule, now: at1030Am))

        XCTAssertFalse(ScheduleEvaluator.isScheduleCurrentlyActive(schedule: daytimeSchedule, now: at830Pm))
        XCTAssertTrue(ScheduleEvaluator.canEditScheduleSettings(schedule: daytimeSchedule, now: at830Pm))

        // 3. Overnight schedule (10:00 PM - 6:00 AM): locked at 11:05 PM AND 2:05 AM, editable at 2:00 PM
        let overnightSchedule = MakeTheMostSchedule(
            id: "night-1",
            name: "Night Wind-Down",
            startTimeMinutes: 22 * 60,
            endTimeMinutes: 6 * 60
        )
        let at1105Pm = cal.date(bySettingHour: 23, minute: 5, second: 0, of: baseToday)!
        let at205Am = cal.date(bySettingHour: 2, minute: 5, second: 0, of: baseToday)!
        let at200Pm = cal.date(bySettingHour: 14, minute: 0, second: 0, of: baseToday)!

        XCTAssertTrue(ScheduleEvaluator.isScheduleCurrentlyActive(schedule: overnightSchedule, now: at1105Pm))
        XCTAssertFalse(ScheduleEvaluator.canEditScheduleSettings(schedule: overnightSchedule, now: at1105Pm))

        XCTAssertTrue(ScheduleEvaluator.isScheduleCurrentlyActive(schedule: overnightSchedule, now: at205Am))
        XCTAssertFalse(ScheduleEvaluator.canEditScheduleSettings(schedule: overnightSchedule, now: at205Am))

        XCTAssertFalse(ScheduleEvaluator.isScheduleCurrentlyActive(schedule: overnightSchedule, now: at200Pm))
        XCTAssertTrue(ScheduleEvaluator.canEditScheduleSettings(schedule: overnightSchedule, now: at200Pm))
    }

    // MARK: - 10. Physical iPhone Bugfixes: Installed Replacement Apps Filter, Inactive Reward Window Suppression, & Schedule Isolation

    func testInstalledReplacementAppsFilterExcludesUninstalledApps() {
        let installedSet: Set<String> = ["mobilenotes://", "ibooks://", "youversion://"]
        let filtered = PresetCatalog.filterInstalledReplacementApps(
            candidates: PresetCatalog.allReplacementApps,
            currentlySelected: [],
            isSchemeInstalled: { installedSet.contains($0) }
        )
        let schemes = Set(filtered.map(\.scheme))
        XCTAssertEqual(schemes, installedSet)
        XCTAssertFalse(schemes.contains("kindle://"))
        XCTAssertFalse(schemes.contains("duolingo://"))

        // When editing an existing schedule that previously selected an app, preserve it while selected
        let legacySelected = [PresetCatalog.ReplacementAppOption(scheme: "kindle://", label: "Kindle")]
        let filteredWithSelected = PresetCatalog.filterInstalledReplacementApps(
            candidates: PresetCatalog.allReplacementApps,
            currentlySelected: legacySelected,
            isSchemeInstalled: { installedSet.contains($0) }
        )
        XCTAssertTrue(filteredWithSelected.contains(where: { $0.scheme == "kindle://" }))
    }

    func testRewardWindowNeverActivatesWhenOutsideScheduleActiveHours() {
        let suiteName = "com.makethemost.reward.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storage = AppGroupStorage(defaults: defaults)

        // Grant a 15-minute reward window in storage
        storage.grant15MinuteRewardWindow()
        XCTAssertTrue(storage.isRewardWindowActive())

        let cal = Calendar.current
        let today = Date()
        let morningSchedule = MakeTheMostSchedule(
            id: "morning-1",
            name: "Morning Focus",
            startTimeMinutes: 9 * 60,
            endTimeMinutes: 11 * 60
        )

        // Inside schedule (10:00 AM): inRewardWindow == true
        let at1000Am = cal.date(bySettingHour: 10, minute: 0, second: 0, of: today)!
        let activeDecision = ScheduleEvaluator.evaluateCurrentInterception(
            schedules: [morningSchedule],
            now: at1000Am,
            storage: storage
        )
        XCTAssertTrue(ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: [morningSchedule], now: at1000Am))
        XCTAssertTrue(activeDecision.inRewardWindow)
        XCTAssertFalse(activeDecision.shouldShield)

        // Outside schedule (11:30 AM — schedule already ended!): inRewardWindow MUST be false!
        let at1130Am = cal.date(bySettingHour: 11, minute: 30, second: 0, of: today)!
        let endedDecision = ScheduleEvaluator.evaluateCurrentInterception(
            schedules: [morningSchedule],
            now: at1130Am,
            storage: storage
        )
        XCTAssertFalse(ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: [morningSchedule], now: at1130Am))
        XCTAssertFalse(endedDecision.inRewardWindow)
        XCTAssertEqual(endedDecision.remainingRewardSeconds, 0)
        XCTAssertFalse(endedDecision.shouldShield)

        // Clearing bypasses wipes storage cleanly
        storage.clearActiveBypasses()
        XCTAssertFalse(storage.isRewardWindowActive())
    }

    // MARK: - 11. Productivity Hub Experiences, Legacy Schedule Migration, & Quick Notes Persistence

    func testProductivityHubLegacyScheduleMigrationAndCustomPrompts() throws {
        // Legacy Direct App Swap with Duolingo -> migrates to .languageSpark
        let legacyDuolingoJson = """
        {
            "id": "sched-duo",
            "name": "Morning Language",
            "defaultAction": "DIRECT_APP_SWAP",
            "defaultReplacementPackage": "duolingo://",
            "defaultReplacementLabel": "Duolingo",
            "defaultMotivationCards": ["Pray"],
            "startTimeMinutes": 540,
            "endTimeMinutes": 1020
        }
        """.data(using: .utf8)!
        let decodedDuo = try JSONDecoder().decode(MakeTheMostSchedule.self, from: legacyDuolingoJson)
        XCTAssertEqual(decodedDuo.hubExperiences, [.languageSpark])

        // Legacy Motivation Card with custom user text -> migrates to .customMotivationPrompt preserving custom text
        let legacyCustomCardJson = """
        {
            "id": "sched-custom",
            "name": "Evening Focus",
            "defaultAction": "MOTIVATION_CARD",
            "defaultMotivationCards": ["Practice guitar for 10 mins", "Call Mom"],
            "startTimeMinutes": 1140,
            "endTimeMinutes": 1320
        }
        """.data(using: .utf8)!
        let decodedCustom = try JSONDecoder().decode(MakeTheMostSchedule.self, from: legacyCustomCardJson)
        XCTAssertEqual(decodedCustom.hubExperiences, [.customMotivationPrompt])
        XCTAssertEqual(decodedCustom.defaultMotivationCards, ["Practice guitar for 10 mins", "Call Mom"])

        // New multi-experience Hub schedule round-trip encoding
        let hubSchedule = MakeTheMostSchedule(
            name: "Deep Work Hub",
            defaultAction: .productivityHub,
            defaultMotivationCards: ["My custom goal check-in"],
            hubExperiences: [.verseOfTheDay, .languageSpark, .customMotivationPrompt],
            languageSparkLanguage: .yoruba
        )
        let encoded = try JSONEncoder().encode(hubSchedule)
        let roundTripped = try JSONDecoder().decode(MakeTheMostSchedule.self, from: encoded)
        XCTAssertEqual(roundTripped.hubExperiences, [.verseOfTheDay, .languageSpark, .customMotivationPrompt])
        XCTAssertEqual(roundTripped.languageSparkLanguage, .yoruba)
        XCTAssertEqual(roundTripped.defaultMotivationCards, ["My custom goal check-in"])
    }

    func testProductivityHubLibrariesAndQuickNotesStorage() {
        // Verify full 310-item expanded offline pack counts & uniqueness:
        // - 100 Verse of the Day devotionals
        // - 150 Language Spark cards (30 per language x 5 languages)
        // - 60 1-Minute Book Insights
        XCTAssertEqual(ProductivityHubLibrary.versesOfTheDay.count, 100)
        XCTAssertEqual(Set(ProductivityHubLibrary.versesOfTheDay.map(\.reference)).count, 100)

        let v0 = ProductivityHubLibrary.verseForToday(offset: 0)
        let v1 = ProductivityHubLibrary.verseForToday(offset: 1)
        XCTAssertFalse(v0.verseText.isEmpty)
        XCTAssertFalse(v0.reflection.isEmpty)
        XCTAssertFalse(v0.prayerFocus.isEmpty)
        XCTAssertNotEqual(v0.reference, v1.reference)

        XCTAssertEqual(ProductivityHubLibrary.bookInsights.count, 60)
        XCTAssertEqual(Set(ProductivityHubLibrary.bookInsights.map(\.title)).count, 60)

        let b0 = ProductivityHubLibrary.bookInsightForToday(offset: 0)
        let b1 = ProductivityHubLibrary.bookInsightForToday(offset: 1)
        XCTAssertFalse(b0.insightBody.isEmpty)
        XCTAssertFalse(b0.oneMinuteAction.isEmpty)
        XCTAssertNotEqual(b0.title, b1.title)

        // Verify all 5 Language Spark languages have 30 unique cards each (150 total) with valid 3-choice quizzes
        var totalLanguageCards = 0
        for lang in LanguageSparkLanguage.allCases {
            let list = ProductivityHubLibrary.languageCards[lang] ?? []
            XCTAssertEqual(list.count, 30, "Expected 30 flashcards for \(lang.displayName)")
            XCTAssertEqual(Set(list.map(\.phrase)).count, 30)
            totalLanguageCards += list.count

            for card in list {
                XCTAssertFalse(card.phrase.isEmpty)
                XCTAssertEqual(card.quizOptions.count, 3)
                XCTAssertTrue(card.quizOptions.contains(card.englishMeaning), "Missing correct answer in quiz options for \(lang.displayName): \(card.phrase)")
            }
        }
        XCTAssertEqual(totalLanguageCards, 150)

        // Verify Quick Notes, Saved Verses, and Same-Day Hub Offset persistence
        let suiteName = "com.makethemost.hub.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storage = AppGroupStorage(defaults: defaults)

        let afterAdd = storage.saveQuickNote("Finish chapter 3 summary")
        XCTAssertEqual(afterAdd.count, 1)
        XCTAssertEqual(afterAdd.first?.text, "Finish chapter 3 summary")

        let afterDelete = storage.deleteQuickNote(id: afterAdd[0].id)
        XCTAssertTrue(afterDelete.isEmpty)

        XCTAssertTrue(storage.toggleSavedVerseReference(v0.reference))
        XCTAssertTrue(storage.savedVerseReferences.contains(v0.reference))
        XCTAssertFalse(storage.toggleSavedVerseReference(v0.reference))
        XCTAssertFalse(storage.savedVerseReferences.contains(v0.reference))

        // Daily exploration offset remembers within today and resets on a new calendar day
        XCTAssertEqual(storage.hubDailyOffset(for: "verse", todayIso: "2026-12-27"), 0)
        XCTAssertEqual(storage.advanceHubDailyOffset(for: "verse", todayIso: "2026-12-27"), 1)
        XCTAssertEqual(storage.advanceHubDailyOffset(for: "verse", todayIso: "2026-12-27"), 2)
        XCTAssertEqual(storage.hubDailyOffset(for: "verse", todayIso: "2026-12-27"), 2)
        XCTAssertEqual(storage.hubDailyOffset(for: "verse", todayIso: "2026-12-28"), 0)
    }

    func testShortcutsShieldMigrationAndPendingHubExperience() {
        let suiteName = "mtm_test_shortcuts_mig_\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storage = AppGroupStorage(defaults: defaults)

        // Simulate sticky legacy global flag + accidentally auto-enabled usesShortcutsAutoSwap on a saved schedule
        storage.isShortcutsAutoSwapEnabled = true
        let poisoned = MakeTheMostSchedule(
            name: "Daily Focus",
            hubExperiences: [.verseOfTheDay],
            usesShortcutsAutoSwap: true
        )
        storage.saveSchedules([poisoned], forEmail: "user@example.com")

        // Migration resets sticky global flag and restores Screen Time shielding on saved schedules
        storage.migrateShortcutsShieldOverrideIfNeeded(forEmail: "user@example.com")
        XCTAssertFalse(storage.isShortcutsAutoSwapEnabled)
        let migrated = storage.loadSchedules(forEmail: "user@example.com")
        XCTAssertEqual(migrated.count, 1)
        XCTAssertFalse(migrated[0].usesShortcutsAutoSwap)

        // Subsequent runs do not overwrite an explicit per-schedule opt-in
        var optedIn = migrated[0]
        optedIn.usesShortcutsAutoSwap = true
        storage.saveSchedules([optedIn], forEmail: "user@example.com")
        storage.migrateShortcutsShieldOverrideIfNeeded(forEmail: "user@example.com")
        XCTAssertTrue(storage.loadSchedules(forEmail: "user@example.com")[0].usesShortcutsAutoSwap)

        // Pending Hub experience & intercepted target name handoff from ShieldConfiguration/ShieldAction -> Focus Hub view
        XCTAssertNil(storage.pendingHubExperience)
        storage.pendingHubExperience = .languageSpark
        XCTAssertEqual(storage.pendingHubExperience, .languageSpark)
        XCTAssertEqual(storage.consumePendingHubExperience(), .languageSpark)
        XCTAssertNil(storage.pendingHubExperience)

        XCTAssertNil(storage.pendingInterceptedTargetName)
        storage.pendingInterceptedTargetName = "Instagram"
        storage.flushSynchronously()
        XCTAssertEqual(storage.pendingInterceptedTargetName, "Instagram")
        XCTAssertEqual(storage.consumePendingInterceptedTargetName(), "Instagram")
        XCTAssertNil(storage.pendingInterceptedTargetName)
    }

    // MARK: - 12. Android v1.0.9 (v25) Parity Suite — Upgrades 2 through 10

    func testUpgrade2And3CustomUrl120CharCapCompanionDomainsAnd60CharCardCap() {
        XCTAssertEqual(PresetCatalog.maxCustomUrlLength, 120)
        XCTAssertEqual(PresetCatalog.maxCustomCardLength, 60)

        // Valid URL normalization strips protocol, www, path, query, and hash
        let (okClean, domainClean) = PresetCatalog.validateAndNormalizeUrl("  HTTPS://www.Reddit.com/r/productivity?sort=top#1 ")
        XCTAssertTrue(okClean)
        XCTAssertEqual(domainClean, "reddit.com")

        // > 120-char URL rejected cleanly
        let over120Url = "https://sub." + String(repeating: "a", count: 112) + ".com"
        XCTAssertGreaterThan(over120Url.count, 120)
        let (okOver, errOver) = PresetCatalog.validateAndNormalizeUrl(over120Url)
        XCTAssertFalse(okOver)
        XCTAssertTrue(errOver.contains("120"))

        // Companion browser loophole suggestions + 2-domain preview cap
        let selectedApps = [
            InterceptionTargetConfig(identifier: "com.burbn.instagram", displayName: "Instagram (Social)", isUrl: false),
            InterceptionTargetConfig(identifier: "com.zhiliaoapp.musically", displayName: "TikTok (Social)", isUrl: false),
            InterceptionTargetConfig(identifier: "com.google.ios.youtube", displayName: "YouTube (Video)", isUrl: false),
            InterceptionTargetConfig(identifier: "com.reddit.Reddit", displayName: "Reddit (Social)", isUrl: false),
            InterceptionTargetConfig(identifier: "youtube.com", displayName: "youtube.com", isUrl: true) // already selected!
        ]
        let missingCompanions = PresetCatalog.findUnselectedCompanionWebsites(selectedTargets: selectedApps)
        XCTAssertEqual(missingCompanions.map(\.identifier), ["instagram.com", "tiktok.com", "reddit.com"])
        XCTAssertEqual(
            PresetCatalog.formatCompanionDomainsPreview(missingCompanions.map(\.identifier)),
            "instagram.com, tiktok.com +1 more"
        )
        XCTAssertEqual(
            PresetCatalog.formatCompanionDomainsPreview(["instagram.com", "tiktok.com"]),
            "instagram.com, tiktok.com"
        )
    }

    func testUpgrade4FocusPresetsUniqueNamingMondayFirstDaysAndDaytimeOverScheduling() {
        XCTAssertEqual(PresetCatalog.focusWindowPresets.count, 5)
        XCTAssertEqual(PresetCatalog.focusWindowPresets[0].title, "Deep Work Launch")
        XCTAssertEqual(PresetCatalog.focusWindowPresets[4].title, "Nightfall Sanctuary")

        // Auto-incrementing unique schedule names: "Deep Work Launch" -> "Deep Work Launch (2)" -> "Deep Work Launch (3)"
        let existing = [
            MakeTheMostSchedule(id: "s1", name: "Deep Work Launch"),
            MakeTheMostSchedule(id: "s2", name: "Deep Work Launch (2)")
        ]
        XCTAssertEqual(
            PresetCatalog.resolveUniqueScheduleName(proposedName: "Deep Work Launch", existingSchedules: existing),
            "Deep Work Launch (3)"
        )
        // Keeping own name while editing same schedule ID does not increment
        XCTAssertEqual(
            PresetCatalog.resolveUniqueScheduleName(proposedName: "Deep Work Launch", excludingId: "s1", existingSchedules: existing),
            "Deep Work Launch"
        )

        // Monday-first active days summary (Swift Calendar: 1 = Sun, 2 = Mon .. 7 = Sat)
        XCTAssertEqual(ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: [1, 2, 3, 4, 5, 6, 7]), "Every day")
        XCTAssertEqual(ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: [2, 3, 4, 5, 6]), "Weekdays")
        XCTAssertEqual(ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: [1, 7]), "Weekends")
        XCTAssertEqual(ScheduleEvaluator.formatActiveDaysSummary(activeDaysOfWeek: [1, 2, 4, 6]), "Mon, Wed, Fri, Sun")

        // Overnight sleep schedule (9:30 PM – 6:30 AM = 9h total, only 60m inside 6:00 AM–10:00 PM) MUST NOT warn!
        XCTAssertEqual(
            ScheduleEvaluator.calculateDaytimeScheduleMinutes(startTimeMinutes: 21 * 60 + 30, endTimeMinutes: 6 * 60 + 30),
            60
        )
        XCTAssertFalse(
            ScheduleEvaluator.isLongDaytimeSchedule(startTimeMinutes: 21 * 60 + 30, endTimeMinutes: 6 * 60 + 30)
        )
        XCTAssertFalse(
            ScheduleEvaluator.shouldWarnAboutOverScheduling(
                startTimeMinutes: 21 * 60 + 30,
                endTimeMinutes: 6 * 60 + 30,
                activeDaysCount: 7,
                selectedTargetsCount: 10
            )
        )

        // Long 11-hour daytime schedule (8:00 AM – 7:00 PM = 660m daytime) triggers gentle heads-up
        XCTAssertEqual(
            ScheduleEvaluator.calculateDaytimeScheduleMinutes(startTimeMinutes: 8 * 60, endTimeMinutes: 19 * 60),
            660
        )
        XCTAssertTrue(ScheduleEvaluator.isLongDaytimeSchedule(startTimeMinutes: 8 * 60, endTimeMinutes: 19 * 60))
        XCTAssertTrue(
            ScheduleEvaluator.shouldWarnAboutOverScheduling(
                startTimeMinutes: 8 * 60,
                endTimeMinutes: 19 * 60,
                activeDaysCount: 5,
                selectedTargetsCount: 2
            )
        )
    }

    func testUpgrade5SmartStrictnessWindowEndStagingAndPendingPromotion() {
        let ig = InterceptionTargetConfig(identifier: "instagram.com", displayName: "instagram.com", isUrl: true)
        let tt = InterceptionTargetConfig(identifier: "tiktok.com", displayName: "tiktok.com", isUrl: true)

        let activeOriginal = MakeTheMostSchedule(
            id: "sched-active",
            name: "Morning Sprint",
            targetConfigs: [ig],
            startTimeMinutes: 9 * 60,
            endTimeMinutes: 12 * 60,
            activeDaysOfWeek: [2, 3, 4, 5, 6],
            challengeCategory: .faithScripture,
            challengeDifficulty: .medium
        )

        // 1. Stricter edit (adds TikTok, extends end time to 1:00 PM, raises difficulty to .brutal) -> applies immediately!
        var stricter = activeOriginal
        stricter.targetConfigs = [ig, tt]
        stricter.endTimeMinutes = 13 * 60
        stricter.challengeDifficulty = .brutal
        XCTAssertTrue(ScheduleEvaluator.isScheduleEditStrictlyStricterOrEqual(activeOriginal: activeOriginal, candidate: stricter))

        // 2. Relaxing edits (shortening end time, removing target, dropping a day, or lowering difficulty) -> staged for window end!
        var shorterHours = activeOriginal
        shorterHours.endTimeMinutes = 11 * 60
        XCTAssertFalse(ScheduleEvaluator.isScheduleEditStrictlyStricterOrEqual(activeOriginal: activeOriginal, candidate: shorterHours))

        var removedTarget = activeOriginal
        removedTarget.targetConfigs = []
        XCTAssertFalse(ScheduleEvaluator.isScheduleEditStrictlyStricterOrEqual(activeOriginal: activeOriginal, candidate: removedTarget))

        var easierDifficulty = activeOriginal
        easierDifficulty.challengeDifficulty = .easy
        XCTAssertFalse(ScheduleEvaluator.isScheduleEditStrictlyStricterOrEqual(activeOriginal: activeOriginal, candidate: easierDifficulty))

        // 3. Window-end effective timestamp calculation (daytime 9 AM–12 PM edited at 10:30 AM -> 12:00 PM today)
        let cal = Calendar.current
        let baseToday = Date()
        let at1030Am = cal.date(bySettingHour: 10, minute: 30, second: 0, of: baseToday)!
        let expectedNoonToday = cal.date(bySettingHour: 12, minute: 0, second: 0, of: cal.startOfDay(for: at1030Am))!
        let effectiveMs = ScheduleEvaluator.calculateNextWindowEndEffectiveTimestampMs(
            schedule: activeOriginal,
            now: at1030Am,
            calendar: cal
        )
        XCTAssertEqual(effectiveMs, Int64(expectedNoonToday.timeIntervalSince1970 * 1000))

        // 4. Automatic promotion of staged update & staged deletion once window ends
        var stagedUpdate = activeOriginal
        stagedUpdate.pendingNextDaySchedule = shorterHours
        stagedUpdate.pendingChangeEffectiveAtMs = 2_000

        var stagedDelete = MakeTheMostSchedule(id: "sched-del", name: "Delete Me")
        stagedDelete.pendingDelete = true
        stagedDelete.pendingChangeEffectiveAtMs = 2_000

        let beforeEnd = ScheduleEvaluator.resolveDuePendingScheduleChanges(
            schedules: [stagedUpdate, stagedDelete],
            nowMs: 1_500
        )
        XCTAssertFalse(beforeEnd.didChange)
        XCTAssertEqual(beforeEnd.schedules.count, 2)

        let afterEnd = ScheduleEvaluator.resolveDuePendingScheduleChanges(
            schedules: [stagedUpdate, stagedDelete],
            nowMs: 2_000
        )
        XCTAssertTrue(afterEnd.didChange)
        XCTAssertEqual(afterEnd.schedules.count, 1)
        XCTAssertEqual(afterEnd.schedules[0].id, "sched-active")
        XCTAssertEqual(afterEnd.schedules[0].endTimeMinutes, 11 * 60)
        XCTAssertFalse(afterEnd.schedules[0].hasPendingChange)
    }

    func testUpgrade6HourlyQuickPauseCooldownResumeEarlyAndShieldSuspension() {
        let t0: Int64 = 1_000_000
        // Disallow non-3/5 minute durations
        XCTAssertNil(ScheduleEvaluator.createSchedulePauseState(existingState: nil, durationMinutes: 10, nowMs: t0))

        // Start 5-minute pause -> paused for 5m, 60m cooldown starts at t0
        guard let pause5 = ScheduleEvaluator.createSchedulePauseState(existingState: nil, durationMinutes: 5, nowMs: t0) else {
            return XCTFail("Expected valid 5-minute pause state")
        }
        XCTAssertTrue(pause5.isCurrentlyPaused(nowMs: t0 + 60_000))
        XCTAssertEqual(pause5.remainingPauseSeconds(nowMs: t0 + 60_000), 240)
        XCTAssertFalse(pause5.canPauseNow(nowMs: t0 + 60_000))

        // Cannot re-pause while on 60m cooldown after pause expires at +6m
        let at6Mins = t0 + 6 * 60_000
        XCTAssertFalse(pause5.isCurrentlyPaused(nowMs: at6Mins))
        XCTAssertTrue(pause5.isOnCooldown(nowMs: at6Mins))
        XCTAssertNil(ScheduleEvaluator.createSchedulePauseState(existingState: pause5, durationMinutes: 3, nowMs: at6Mins))

        // Resume early at +2m ends pause immediately while preserving the 60m cooldown
        let at2Mins = t0 + 2 * 60_000
        let resumed = ScheduleEvaluator.resumeSchedulePauseEarly(existingState: pause5, nowMs: at2Mins)
        XCTAssertNotNil(resumed)
        XCTAssertFalse(resumed!.isCurrentlyPaused(nowMs: at2Mins))
        XCTAssertTrue(resumed!.isOnCooldown(nowMs: at2Mins))

        // Cooldown clears at +60m
        let at60Mins = t0 + 60 * 60_000
        XCTAssertTrue(resumed!.canPauseNow(nowMs: at60Mins))
        XCTAssertNotNil(ScheduleEvaluator.createSchedulePauseState(existingState: resumed, durationMinutes: 3, nowMs: at60Mins))

        // Verify evaluateCurrentInterception suspends shielding during active pause
        let suiteName = "com.makethemost.pause.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let storage = AppGroupStorage(defaults: defaults)

        let cal = Calendar.current
        let now = cal.date(bySettingHour: 10, minute: 0, second: 0, of: Date())!
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)
        let sched = MakeTheMostSchedule(id: "p-sched", name: "Work", startTimeMinutes: 9 * 60, endTimeMinutes: 17 * 60)
        let livePause = ScheduleEvaluator.createSchedulePauseState(existingState: nil, durationMinutes: 3, nowMs: nowMs)!
        storage.saveSchedulePauseState(livePause, for: sched.id)

        let decision = ScheduleEvaluator.evaluateCurrentInterception(schedules: [sched], now: now, storage: storage)
        XCTAssertFalse(decision.shouldShield)
        XCTAssertTrue(decision.isSchedulePaused)
        XCTAssertEqual(decision.remainingPauseSeconds, 180)
    }

    func testUpgrade7FourTabNavigationOrder() {
        XCTAssertEqual(DashboardBottomTab.allCases, [.home, .growth, .rewards, .help])
        XCTAssertEqual(DashboardBottomTab.allCases.map(\.label), ["Home", "Growth", "Rewards", "Help"])
    }

    func testUpgrade8YouVersionMultiVerseSmartPasteQuoteStrippingAndMemoryValidation() throws {
        // 1. Single-verse YouVersion copy with curly wrapper quotes + share URL
        let singleYouVersion = """
        \u{201C}I beseech you therefore, brethren, by the mercies of God, that you present your bodies a living sacrifice, holy, acceptable to God, which is your reasonable service.\u{201D}
        Romans 12:1 NKJV
        https://bible.com/bible/114/rom.12.1.NKJV
        """
        let parsedSingle = ChallengeEngine.parseCopiedScripture(singleYouVersion)
        XCTAssertEqual(parsedSingle.extractedReference, "Romans 12:1 NKJV")
        XCTAssertEqual(
            parsedSingle.cleanedPassageText,
            "I beseech you therefore, brethren, by the mercies of God, that you present your bodies a living sacrifice, holy, acceptable to God, which is your reasonable service."
        )
        XCTAssertTrue(parsedSingle.didExtractMetadata)

        // 2. Multi-verse / multi-paragraph YouVersion continuation quotes + superscripts + non-contiguous reference
        let multiVerseYouVersion = """
        \u{201C}\u{201C}\u{00B9}There is therefore now no condemnation to those who are in Christ Jesus, who do not walk according to the flesh, but according to the Spirit.
        \u{201C}\u{00B2}\u{2078}And we know that all things work together for good to those who love God, to those who are the called according to His purpose.
        \u{201C}\u{00B3}\u{00B9}What then shall we say to these things? If God is for us, who can be against us?\u{201D}\u{201D}
        Romans 8:1, 28, 31 NKJV
        https://my.bible.com/bible/114/ROM.8.1,28,31
        """
        let parsedMulti = ChallengeEngine.parseCopiedScripture(multiVerseYouVersion)
        XCTAssertEqual(parsedMulti.extractedReference, "Romans 8:1, 28, 31 NKJV")
        XCTAssertFalse(parsedMulti.cleanedPassageText.contains("\u{201C}"))
        XCTAssertFalse(parsedMulti.cleanedPassageText.contains("\u{201D}"))
        XCTAssertFalse(parsedMulti.cleanedPassageText.contains("\""))
        XCTAssertFalse(parsedMulti.cleanedPassageText.contains("bible.com"))
        XCTAssertTrue(parsedMulti.cleanedPassageText.hasPrefix("There is therefore now no condemnation"))
        XCTAssertTrue(parsedMulti.cleanedPassageText.hasSuffix("If God is for us, who can be against us?"))

        // 3. Balanced mid-sentence dialogue quotes MUST be preserved when stripping outer wrapper quotes
        let dialogueCopy = """
        \u{201C}Jesus said to him, \u{201C}I am the way, the truth, and the life. No one comes to the Father except through Me.\u{201D}\u{201D}
        John 14:6 NKJV
        """
        let parsedDialogue = ChallengeEngine.parseCopiedScripture(dialogueCopy)
        XCTAssertEqual(parsedDialogue.extractedReference, "John 14:6 NKJV")
        XCTAssertEqual(
            parsedDialogue.cleanedPassageText,
            "Jesus said to him, \"I am the way, the truth, and the life. No one comes to the Father except through Me.\""
        )

        // 4. Plain sequential inline verse numbers ("28 ... 29 ...") & bracketed "[28]" stripped cleanly
        let sequentialPlain = """
        28 And we know that all things work together for good to those who love God. 29 For whom He foreknew, He also predestined to be conformed to the image of His Son.
        Romans 8:28-29 NKJV
        """
        let parsedSeq = ChallengeEngine.parseCopiedScripture(sequentialPlain)
        XCTAssertEqual(parsedSeq.extractedReference, "Romans 8:28-29 NKJV")
        XCTAssertEqual(
            parsedSeq.cleanedPassageText,
            "And we know that all things work together for good to those who love God. For whom He foreknew, He also predestined to be conformed to the image of His Son."
        )

        // 5. Validation enforces >= 8 words and 45...500 chars
        switch ChallengeEngine.validateAndCreateMemoryScripture(reference: "John 11:35", text: "Jesus wept.") {
        case .success:
            XCTFail("Expected short verse below 8 words / 45 chars to fail validation")
        case .failure(let err):
            XCTAssertTrue(err.message.contains("8 words"))
        }

        let validVerse = try ChallengeEngine.validateAndCreateMemoryScripture(
            reference: "",
            text: singleYouVersion
        ).get()
        XCTAssertEqual(validVerse.reference, "Romans 12:1 NKJV")

        // Verify strict typing validator completes cleanly on the parsed custom memory verse
        let prev = String(validVerse.text.dropLast())
        let typedEval = ChallengeEngine.validateTyping(
            targetText: validVerse.text,
            previousInput: prev,
            newInput: validVerse.text
        )
        XCTAssertTrue(typedEval.isComplete)
        XCTAssertEqual(typedEval.accuracyPercentage, 100)
    }

    func testUpgrade9DeterministicReferralCodeDeepLinkExtractionAndMilestoneMessages() {
        let code1 = ReferralHelper.generateLocalReferralCode(
            fullName: "David Folami",
            userId: "usr_1234abcd",
            email: "david@celebron.co"
        )
        let code2 = ReferralHelper.generateLocalReferralCode(
            fullName: "David Folami",
            userId: "usr_1234abcd",
            email: "DAVID@celebron.co "
        )
        XCTAssertEqual(code1, code2)
        XCTAssertTrue(code1.hasPrefix("DAVID-"))
        XCTAssertEqual(code1.count, 10)

        // Deep-link & web URL referral code extraction
        XCTAssertEqual(
            ReferralHelper.extractReferralCodeFromReferrerOrUri("makethemost://referral?code=david-7k9p"),
            "DAVID-7K9P"
        )
        XCTAssertEqual(
            ReferralHelper.extractReferralCodeFromReferrerOrUri("https://makethemost-backend.vercel.app/r/ERIN-4M2X"),
            "ERIN-4M2X"
        )

        // 5/5 validated automatically unlocks Founding Ambassador badge
        let unlocked = ReferralStatus(referralCode: code1, targetCount: 5, validatedCount: 5, pendingCount: 1)
        XCTAssertTrue(unlocked.hasAmbassadorBadge)
        XCTAssertEqual(unlocked.remainingForBadge, 0)

        let inviteMsg = ReferralHelper.buildShareInviteMessage(code1)
        let badgeMsg = ReferralHelper.buildShareBadgeAchievementMessage(referralCode: code1, validatedCount: 5)
        XCTAssertTrue(inviteMsg.contains("https://makethemost-backend.vercel.app/r/\(code1)"))
        XCTAssertTrue(badgeMsg.contains("Founding Ambassador Badge"))
        XCTAssertNotEqual(inviteMsg, badgeMsg)
    }

    func testUpgrade10ThreeGuardrailDrivingVoiceSafetyCheck() {
        // Guardrail 1: Eligible ONLY for messaging & email apps — NEVER websites, social feeds, video, or games
        XCTAssertTrue(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "net.whatsapp.WhatsApp", targetDisplayName: "WhatsApp", isUrl: false))
        XCTAssertTrue(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.google.Gmail", targetDisplayName: "Gmail", isUrl: false))
        XCTAssertTrue(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: nil, targetDisplayName: "Messages", isUrl: false))
        XCTAssertTrue(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "Telegram", targetDisplayName: "Telegram", isUrl: false))
        XCTAssertTrue(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "Slack", targetDisplayName: "Slack", isUrl: false))
        XCTAssertTrue(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "Microsoft Outlook", targetDisplayName: "Microsoft Outlook", isUrl: false))

        // Strictly ineligible targets
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "web.whatsapp.com", targetDisplayName: "web.whatsapp.com", isUrl: true))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "net.whatsapp.WhatsApp", targetDisplayName: "WhatsApp", isUrl: true))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.burbn.instagram", targetDisplayName: "Instagram", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.zhiliaoapp.musically", targetDisplayName: "TikTok", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.google.ios.youtube", targetDisplayName: "YouTube", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.reddit.Reddit", targetDisplayName: "Reddit", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.facebook.Facebook", targetDisplayName: "Facebook", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.atebits.Tweetie2", targetDisplayName: "X", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "Snapchat", targetDisplayName: "Snapchat", isUrl: false))
        XCTAssertFalse(ChallengeEngine.isDrivingVoiceEligibleTarget(targetIdentifier: "com.roblox.robloxmobile", targetDisplayName: "Roblox", isUrl: false))

        // Guardrail 2: Spoken purpose pledge + >= 85% monotonic LCS word match (with contractions & digit expansion)
        let pledge = ChallengeEngine.buildDrivingPurposePledge(rawTargetName: "WhatsApp (Social)")
        XCTAssertEqual(pledge, "I am opening WhatsApp for one specific task, and I will close it right after.")

        let naturalSpoken = ChallengeEngine.validateSpokenChallenge(
            targetText: pledge,
            spokenTranscript: "I'm opening WhatsApp for 1 specific task and I'll close it right after"
        )
        XCTAssertTrue(naturalSpoken.isComplete)
        XCTAssertEqual(naturalSpoken.accuracyPercentage, 100)

        // Incomplete partial speech (< 85%) & repeated single-word gaming MUST NOT pass
        let halfSpoken = ChallengeEngine.validateSpokenChallenge(
            targetText: pledge,
            spokenTranscript: "I am opening WhatsApp for one"
        )
        XCTAssertFalse(halfSpoken.isComplete)
        XCTAssertLessThan(halfSpoken.accuracyPercentage, 85)

        let repeatedWord = ChallengeEngine.validateSpokenChallenge(
            targetText: pledge,
            spokenTranscript: "WhatsApp WhatsApp WhatsApp WhatsApp WhatsApp WhatsApp WhatsApp"
        )
        XCTAssertFalse(repeatedWord.isComplete)

        // Single-app 2-minute unlock duration & expiry
        XCTAssertEqual(ChallengeEngine.drivingVoiceUnlockMinutes, 2)
        let unlock = AppGroupStorage.DrivingSingleAppUnlock(tokenData: nil, targetName: "WhatsApp", expiresAtMs: 500_000)
        XCTAssertTrue(unlock.isActive(nowMs: 499_999))
        XCTAssertFalse(unlock.isActive(nowMs: 500_000))

        // Guardrail 3: Max 2 uses per rolling 60 minutes
        let nowMs: Int64 = 10_000_000
        let twoHoursAgo = nowMs - 2 * 60 * 60 * 1000
        let twentyMinsAgo = nowMs - 20 * 60 * 1000
        let fiveMinsAgo = nowMs - 5 * 60 * 1000

        XCTAssertEqual(ChallengeEngine.remainingDrivingVoiceChecksThisHour([twoHoursAgo, twentyMinsAgo], nowMs: nowMs), 1)
        XCTAssertEqual(ChallengeEngine.minutesUntilNextDrivingVoiceCheck([twoHoursAgo, twentyMinsAgo], nowMs: nowMs), 0)

        XCTAssertEqual(ChallengeEngine.remainingDrivingVoiceChecksThisHour([twentyMinsAgo, fiveMinsAgo], nowMs: nowMs), 0)
        XCTAssertEqual(ChallengeEngine.minutesUntilNextDrivingVoiceCheck([twentyMinsAgo, fiveMinsAgo], nowMs: nowMs), 40)
    }
}
