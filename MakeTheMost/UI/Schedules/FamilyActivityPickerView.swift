import SwiftUI
import FamilyControls

public struct FamilyActivityPickerSheet: View {
    @Binding public var selection: FamilyActivitySelection
    @Environment(\.dismiss) private var dismiss
    
    public init(selection: Binding<FamilyActivitySelection>) {
        self._selection = selection
    }
    
    public var body: some View {
        NavigationView {
            FamilyActivityPicker(
                headerText: "Tip: Use the Search bar below for a flat app list, or expand a category to pick individual apps.",
                selection: $selection
            )
            .navigationTitle("Select Distracting Apps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(Theme.electricEmerald)
                }
            }
        }
    }
}
