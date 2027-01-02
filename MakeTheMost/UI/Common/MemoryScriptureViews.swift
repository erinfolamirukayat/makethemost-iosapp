import SwiftUI
import UIKit

/// Global Custom Memory Scripture Card for the `Growth` Tab (Upgrade 8):
/// - Mode pills: `"In-App NKJV Library"` | `"Enter Memory Verse"` / `"My Memory Verse"`
/// - Keeps ONLY `"Edit Verse"` once saved (no `"Memorized ✓ & Set Next"` archive button in V1).
public struct MemoryScriptureCard: View {
    @Environment(\.mtmPalette) private var palette
    public let settings: MemoryScriptureSettings
    public let onSelectSource: (ScriptureChallengeSource) -> Void
    public let onSaveActiveVerse: (String, String) -> Result<CustomMemoryScripture, AuthValidationError>
    
    @State private var showEditorSheet: Bool = false
    
    public init(
        settings: MemoryScriptureSettings,
        onSelectSource: @escaping (ScriptureChallengeSource) -> Void,
        onSaveActiveVerse: @escaping (String, String) -> Result<CustomMemoryScripture, AuthValidationError>
    ) {
        self.settings = settings
        self.onSelectSource = onSelectSource
        self.onSaveActiveVerse = onSaveActiveVerse
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("📖 Memorize Scripture With Your Challenge")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Pick random verses from the In-App NKJV Library, or enter a specific Bible verse you want to type to bypass — repeating it helps you memorize Scripture effortlessly (editable anytime).")
                    .font(.system(size: 12.5))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
            }
            
            HStack(spacing: 8) {
                MemoryModeChoicePill(
                    label: "In-App NKJV Library",
                    selected: settings.source == .builtInLibrary,
                    onClick: { onSelectSource(.builtInLibrary) }
                )
                
                MemoryModeChoicePill(
                    label: settings.activeVerse == nil ? "Enter Memory Verse" : "My Memory Verse",
                    selected: settings.source == .myMemoryScripture,
                    onClick: {
                        if settings.activeVerse == nil {
                            showEditorSheet = true
                        } else {
                            onSelectSource(.myMemoryScripture)
                        }
                    }
                )
            }
            
            if settings.source == .myMemoryScripture || settings.activeVerse != nil {
                if let activeVerse = settings.activeVerse {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(activeVerse.reference)
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundColor(palette.primary)
                            
                            Spacer()
                            
                            if settings.source != .myMemoryScripture {
                                Text("Paused (Using Library)")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                            }
                        }
                        
                        Text("“\(activeVerse.text)”")
                            .font(.system(size: 13).italic())
                            .foregroundColor(palette.textPrimary)
                            .lineSpacing(3)
                            .lineLimit(4)
                        
                        HStack {
                            Button(action: { showEditorSheet = true }) {
                                HStack(spacing: 6) {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 12, weight: .bold))
                                    Text("Edit Verse")
                                        .font(.system(size: 12.5, weight: .bold))
                                }
                                .foregroundColor(palette.textPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(palette.card)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(palette.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                            
                            Spacer()
                        }
                    }
                    .padding(14)
                    .background(palette.surface)
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(
                                settings.source == .myMemoryScripture ? palette.primary.opacity(0.55) : palette.border,
                                lineWidth: 1
                            )
                    )
                } else {
                    Button(action: { showEditorSheet = true }) {
                        Text("+ Enter a Memory Verse to Practice")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundColor(palette.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(palette.primary.opacity(0.12))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(palette.primary.opacity(0.5), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .frostedCardStyle()
        .sheet(isPresented: $showEditorSheet) {
            EditMemoryScriptureSheet(
                initialReference: settings.activeVerse?.reference ?? "",
                initialText: settings.activeVerse?.text ?? "",
                onSave: { ref, txt in
                    let result = onSaveActiveVerse(ref, txt)
                    if case .success = result {
                        showEditorSheet = false
                    }
                    return result
                },
                onDismiss: { showEditorSheet = false }
            )
        }
    }
}

/// Ultra-lightweight inline prompt tag for Step 3 (Bypass Challenge) of schedule creation & editing.
public struct Step3MemoryVersePromptTag: View {
    @Environment(\.mtmPalette) private var palette
    public let settings: MemoryScriptureSettings
    public let onSelectSource: (ScriptureChallengeSource) -> Void
    public let onSaveActiveVerse: (String, String) -> Result<CustomMemoryScripture, AuthValidationError>
    
    @State private var showEditorSheet: Bool = false
    
    public init(
        settings: MemoryScriptureSettings,
        onSelectSource: @escaping (ScriptureChallengeSource) -> Void,
        onSaveActiveVerse: @escaping (String, String) -> Result<CustomMemoryScripture, AuthValidationError>
    ) {
        self.settings = settings
        self.onSelectSource = onSelectSource
        self.onSaveActiveVerse = onSaveActiveVerse
    }
    
    public var body: some View {
        Group {
            if settings.isUsingActiveCustomVerse, let activeVerse = settings.activeVerse {
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("📖 Memory Verse: \(activeVerse.reference)")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundColor(palette.primary)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            Button(action: { showEditorSheet = true }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "pencil")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("Edit")
                                        .font(.system(size: 11.5, weight: .bold))
                                }
                                .foregroundColor(palette.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(palette.surface)
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(palette.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                        
                        Text("“\(activeVerse.text)”")
                            .font(.system(size: 12).italic())
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(palette.card)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(palette.primary.opacity(0.55), lineWidth: 1)
                    )
                    
                    Button(action: { onSelectSource(.builtInLibrary) }) {
                        Text("↩ Use In-App NKJV Library instead")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(palette.surface)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(palette.border, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            } else {
                let promptLabel = settings.activeVerse != nil
                    ? "📖 Use my saved verse (\(settings.activeVerse!.reference)) instead →"
                    : "📖 Prefer to memorize a verse? Type your own instead →"
                
                Button(action: {
                    if settings.activeVerse != nil {
                        onSelectSource(.myMemoryScripture)
                    } else {
                        showEditorSheet = true
                    }
                }) {
                    HStack {
                        Text(promptLabel)
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(palette.primary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(palette.primary.opacity(0.10))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(palette.primary.opacity(0.45), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .sheet(isPresented: $showEditorSheet) {
            EditMemoryScriptureSheet(
                initialReference: settings.activeVerse?.reference ?? "",
                initialText: settings.activeVerse?.text ?? "",
                onSave: { ref, txt in
                    let result = onSaveActiveVerse(ref, txt)
                    if case .success = result {
                        showEditorSheet = false
                    }
                    return result
                },
                onDismiss: { showEditorSheet = false }
            )
        }
    }
}

private struct MemoryModeChoicePill: View {
    @Environment(\.mtmPalette) private var palette
    let label: String
    let selected: Bool
    let onClick: () -> Void
    
    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 6) {
                ZStack {
                    Circle()
                        .stroke(selected ? palette.primary : palette.textSecondary.opacity(0.6), lineWidth: 1.5)
                        .frame(width: 14, height: 14)
                    if selected {
                        Circle()
                            .fill(palette.primary)
                            .frame(width: 7, height: 7)
                    }
                }
                Text(label)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(selected ? palette.primary : palette.textPrimary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
            .background(selected ? palette.primary.opacity(0.14) : palette.surface)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(selected ? palette.primary : palette.border, lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

public struct EditMemoryScriptureSheet: View {
    @Environment(\.mtmPalette) private var palette
    public let initialReference: String
    public let initialText: String
    public let onSave: (String, String) -> Result<CustomMemoryScripture, AuthValidationError>
    public let onDismiss: () -> Void
    
    @State private var reference: String
    @State private var prevReference: String
    @State private var passageText: String
    @State private var prevPassageText: String
    @State private var errorMessage: String? = nil
    @State private var smartExtractNotice: String? = nil
    
    private let editorCharCap = ChallengeEngine.maxMemoryScriptureChars + 40 // 540-char editor cap
    
    public init(
        initialReference: String,
        initialText: String,
        onSave: @escaping (String, String) -> Result<CustomMemoryScripture, AuthValidationError>,
        onDismiss: @escaping () -> Void
    ) {
        self.initialReference = initialReference
        self.initialText = initialText
        self.onSave = onSave
        self.onDismiss = onDismiss
        _reference = State(initialValue: initialReference)
        _prevReference = State(initialValue: initialReference)
        _passageText = State(initialValue: initialText)
        _prevPassageText = State(initialValue: initialText)
    }
    
    private var sanitizedPassage: String {
        ChallengeEngine.sanitizeMemoryScriptureField(passageText)
    }
    
    private var wordCount: Int {
        ChallengeEngine.countWords(sanitizedPassage)
    }
    
    private var charCount: Int {
        sanitizedPassage.count
    }
    
    @discardableResult
    private func applySmartPaste(_ rawClip: String) -> Bool {
        let parsed = ChallengeEngine.parseCopiedScripture(rawClip)
        guard !parsed.cleanedPassageText.isEmpty else { return false }
        let clipped = String(parsed.cleanedPassageText.prefix(editorCharCap))
        passageText = clipped
        prevPassageText = clipped
        if let extractedRef = parsed.extractedReference, !extractedRef.isEmpty {
            reference = extractedRef
            prevReference = extractedRef
            smartExtractNotice = "✨ Extracted \(extractedRef) & cleaned verse text"
        } else if parsed.didExtractMetadata {
            smartExtractNotice = "✨ Cleaned quotes & link from pasted verse"
        } else {
            smartExtractNotice = nil
        }
        errorMessage = nil
        return true
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Copy a verse from YouVersion or any Bible app and paste it below — we'll automatically extract the reference, remove quotes & links, and keep just the verse.")
                        .font(.system(size: 12.5))
                        .foregroundColor(palette.textSecondary)
                        .lineSpacing(2)
                    
                    Button(action: {
                        let clip = UIPasteboard.general.string ?? ""
                        if clip.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !applySmartPaste(clip) {
                            errorMessage = "Clipboard is empty — copy a verse from YouVersion or type below."
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "doc.on.clipboard.fill")
                                .font(.system(size: 13))
                            Text("Paste from YouVersion / Clipboard")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(palette.primary.opacity(0.12))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(palette.primary.opacity(0.45), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    
                    if let notice = smartExtractNotice {
                        Text(notice)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(palette.primary)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Reference (e.g., Romans 12:1-2)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        
                        TextField("Romans 12:1-2 NKJV", text: $reference)
                            .mtmOutlinedField()
                            .onChange(of: reference) { incoming in
                                let isBulkPaste = (incoming.count - prevReference.count) > 10
                                if isBulkPaste {
                                    let parsed = ChallengeEngine.parseCopiedScripture(incoming)
                                    if let extRef = parsed.extractedReference, !parsed.cleanedPassageText.isEmpty {
                                        reference = extRef
                                        prevReference = extRef
                                        let clipped = String(parsed.cleanedPassageText.prefix(editorCharCap))
                                        passageText = clipped
                                        prevPassageText = clipped
                                        smartExtractNotice = "✨ Extracted \(extRef) & cleaned verse text"
                                        errorMessage = nil
                                        return
                                    }
                                }
                                if incoming.count > ChallengeEngine.maxMemoryScriptureReferenceLength {
                                    let capped = String(incoming.prefix(ChallengeEngine.maxMemoryScriptureReferenceLength))
                                    reference = capped
                                    prevReference = capped
                                } else {
                                    prevReference = incoming
                                }
                                errorMessage = nil
                            }
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Scripture Passage")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                            Spacer()
                            let meetsFloor = wordCount >= ChallengeEngine.minMemoryScriptureWords &&
                                charCount >= ChallengeEngine.minMemoryScriptureChars &&
                                charCount <= ChallengeEngine.maxMemoryScriptureChars
                            Text("\(wordCount) words • \(charCount)/\(ChallengeEngine.maxMemoryScriptureChars)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(meetsFloor ? palette.primary : palette.textMuted)
                        }
                        
                        ZStack(alignment: .topLeading) {
                            if passageText.isEmpty {
                                Text("Paste from YouVersion or type your memory verse (at least 8 words and 45 characters)...")
                                    .font(.system(size: 14))
                                    .foregroundColor(palette.textMuted)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 14)
                            }
                            
                            TextEditor(text: $passageText)
                                .frame(minHeight: 135)
                                .padding(8)
                                .scrollContentBackground(.hidden)
                                .background(Color.clear)
                                .foregroundColor(palette.textPrimary)
                                .onChange(of: passageText) { incoming in
                                    let isBulkPaste = (incoming.count - prevPassageText.count) > 12
                                    if isBulkPaste {
                                        let parsed = ChallengeEngine.parseCopiedScripture(incoming)
                                        if parsed.didExtractMetadata && !parsed.cleanedPassageText.isEmpty {
                                            let clipped = String(parsed.cleanedPassageText.prefix(editorCharCap))
                                            passageText = clipped
                                            prevPassageText = clipped
                                            if let extRef = parsed.extractedReference, !extRef.isEmpty {
                                                reference = extRef
                                                prevReference = extRef
                                                smartExtractNotice = "✨ Extracted \(extRef) & cleaned verse text"
                                            } else {
                                                smartExtractNotice = "✨ Cleaned quotes & link from pasted verse"
                                            }
                                            errorMessage = nil
                                            return
                                        }
                                    }
                                    if incoming.count > editorCharCap {
                                        let capped = String(incoming.prefix(editorCharCap))
                                        passageText = capped
                                        prevPassageText = capped
                                    } else {
                                        prevPassageText = incoming
                                    }
                                    errorMessage = nil
                                }
                        }
                        .background(palette.card)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(palette.border, lineWidth: 1.5)
                        )
                    }
                    
                    if let err = errorMessage {
                        Text(err)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.error)
                    }
                    
                    Button(action: {
                        let res = onSave(reference, passageText)
                        if case .failure(let err) = res {
                            errorMessage = err.message
                        }
                    }) {
                        Text("Save Memory Verse")
                            .primaryButtonStyle()
                    }
                    .padding(.top, 4)
                }
                .padding(22)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle(initialText.isEmpty ? "Enter a Memory Verse" : "Edit Memory Verse")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onDismiss)
                        .foregroundColor(palette.textSecondary)
                }
            }
        }
    }
}
