import MiagoKit
import SwiftUI

struct SettingsReferencesScreen: View {
    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            Text("Every health result links to its source. Miago restates published guidance in its own words and is not endorsed by these organisations.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(ReferenceLibrary.grouped) { group in
                if !group.references.isEmpty {
                    VStack(alignment: .leading, spacing: Space.s8) {
                        GroupLabel(LocalizedStringKey(group.topic.label))
                        RowGroup {
                            ForEach(group.references) { reference in
                                CitationRow(title: reference.title, detail: reference.detail, url: reference.url)
                                    .padding(.horizontal, Space.s16)
                                    .padding(.vertical, Space.s4)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("References")
        .navigationBarTitleDisplayMode(.inline)
    }
}
