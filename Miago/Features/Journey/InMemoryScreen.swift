import MiagoKit
import SwiftData
import SwiftUI

struct InMemoryScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router

    private var remembered: [Pet] {
        pets.filter { $0.status == .remembered }
            .sorted { ($0.passedDate ?? .distantPast) > ($1.passedDate ?? .distantPast) }
    }

    var body: some View {
        ScreenScroll {
            if remembered.isEmpty {
                EmptyStateView(
                    icon: "heart.fill",
                    tone: .memorial,
                    title: "No one here yet",
                    message: "Pets who have passed away are remembered here, with their story, photos and records."
                )
                .padding(.top, Space.s40)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("inMemory.empty")
            } else {
                Text("Their stories, photos and records are kept for as long as you want them.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
                RowGroup {
                    ForEach(remembered) { pet in
                        Button {
                            settings.selectedPetID = pet.id
                            router.push(.remembrance)
                        } label: {
                            HStack(spacing: Space.s12) {
                                PetAvatar(pet: pet, size: 56)
                                VStack(alignment: .leading, spacing: Space.s2) {
                                    Text(verbatim: pet.displayName.sentenceCased)
                                        .font(.mBodyEmphasized)
                                        .foregroundStyle(.mTextPrimary)
                                    Text(JourneyText.remembranceLine(birthDate: pet.birthDate, homeDate: pet.homeDate, passedDate: pet.passedDate ?? .now))
                                        .font(.mFootnote)
                                        .foregroundStyle(.mTextSecondary)
                                }
                                .multilineTextAlignment(.leading)
                                Spacer(minLength: Space.s8)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.mTextTertiary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, Space.s12)
                            .padding(.horizontal, Space.s16)
                            .frame(minHeight: 72)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("inMemory.pet")
                    }
                }
            }
        }
        .navigationTitle("In memory")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}
