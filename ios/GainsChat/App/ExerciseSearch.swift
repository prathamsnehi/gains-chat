import SwiftUI

struct ExerciseSearch: ViewModifier {
    @Binding var query: String

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .scrollDismissesKeyboard(.interactively)
                .searchable(text: $query, prompt: "Search exercises")
                .toolbar {
                    DefaultToolbarItem(kind: .search, placement: .bottomBar)
                }
        } else {
            content.safeAreaInset(edge: .bottom) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search exercises", text: $query)
                        .submitLabel(.search)
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Label("Clear search", systemImage: "xmark.circle.fill")
                                .labelStyle(.iconOnly)
                                .frame(minWidth: AppMetrics.minimumTap, minHeight: AppMetrics.minimumTap)
                                .contentShape(Rectangle())
                        }
                    }
                }
                .padding(.horizontal, AppMetrics.inset)
                .frame(minHeight: AppMetrics.minimumTap)
                .background(.regularMaterial, in: Capsule())
                .padding(.horizontal, AppMetrics.inset)
                .padding(.bottom, AppMetrics.tight)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
}
