import MiagoKit
import SwiftData
import SwiftUI

struct LicencesScreen: View {
    @State private var showsModelLicence = false

    private static let modelLicenceText: String? = {
        guard let url = Bundle.main.url(forResource: "BreedClassifier-LICENSE", withExtension: "md"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }()

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("Built on open work")
                    .font(.mTitle1)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Miago is built with Apple's frameworks only. The model, names and photos below come from open sources, with thanks to the people who made them.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }

            InfoCard(
                icon: "camera.viewfinder",
                title: Text("Breed model"),
                message: Text("The on-device breed model is licensed under CC BY-SA 4.0. It was trained on the Oxford-IIIT Pet Dataset by Omkar M. Parkhi, Andrea Vedaldi, Andrew Zisserman and C. V. Jawahar, and on images from Wikimedia Commons."),
                chip: Chip("CC BY-SA 4.0")
            )

            if let licence = Self.modelLicenceText {
                VStack(alignment: .leading, spacing: Space.s12) {
                    Button {
                        showsModelLicence.toggle()
                    } label: {
                        HStack(spacing: Space.s8) {
                            Text("Breed model licence text")
                                .font(.mSubheadlineEmphasized)
                                .foregroundStyle(.mTextPrimary)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: Space.s8)
                            Image(systemName: showsModelLicence ? "chevron.up" : "chevron.down")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.mTextTertiary)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(showsModelLicence ? Text("Expanded") : Text("Collapsed"))
                    .accessibilityIdentifier("licences.model.toggle")
                    if showsModelLicence {
                        Text(verbatim: licence)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                            .textSelection(.enabled)
                            .accessibilityIdentifier("licences.model.text")
                    }
                }
                .miagoCard(padding: Space.s16)
            }

            InfoCard(
                icon: "character.book.closed.fill",
                title: Text("Breed names"),
                message: Text("Breed names in English and Chinese come from Wikidata, which is released under CC0 1.0."),
                chip: Chip("CC0 1.0")
            )
            InfoCard(
                icon: "photo.fill",
                title: Text("Sample photos"),
                message: Text("The photos of the sample pets come from Wikimedia Commons and are CC0 or in the public domain."),
                chip: Chip("CC0 or public domain")
            )
            InfoCard(
                icon: "pawprint.fill",
                title: Text("3D pet"),
                message: Text("The 3D shapes, fur, light and movement are Miago’s own work. Apple’s Vision, ARKit and Metal frameworks analyse the photo, measure the body and draw the pet. No third-party 3D model or AI model is used.")
            )
            InfoCard(
                icon: "square.grid.2x2.fill",
                title: Text("Symbols"),
                message: Text("Icons are SF Symbols, provided by Apple and used under the licence agreement for Xcode and the Apple SDKs.")
            )
            InfoCard(
                icon: "chevron.left.forwardslash.chevron.right",
                title: Text("Code"),
                message: Text("No third-party code libraries are used.")
            )
        }
        .navigationTitle("Open-source licences")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}
