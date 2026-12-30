import MiagoKit
import PetStudio
import SwiftData
import SwiftUI

struct PetFigureScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                FigureRoom(pet: pet)
                    .id(pet.id)
            } else {
                ScreenScroll {
                    EmptyStateView(title: "No pet yet", message: "Add a pet first, then bring them to life here.")
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct FigureRoom: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = DayPhase.current()
    @State private var confirmsRemoval = false
    @State private var isScanning = false

    private var tone: Tone { pet.status == .remembered || pet.status == .comfortCare ? .memorial : .accent }

    var body: some View {
        if pet.isDeleted || pet.modelContext == nil {
            Color.clear.miagoScreenBackground()
        } else if let look = StageLook(pet.figure) {
            room(look)
        } else {
            invitation
        }
    }

    private func stage(_ look: StageLook) -> some View {
        PetFigureView(pet: pet, look: look, phase: phase, framing: .room)
    }

    private func room(_ look: StageLook) -> some View {
        FoldReader { size, fold in
            if size.width > size.height {
                let columns = PageLayout.columns(width: size.width, margin: LayoutMetrics.screenPadding, fold: fold)
                HStack(spacing: columns.gutter) {
                    stage(look).frame(width: columns.leading)
                    panel.frame(width: columns.trailing)
                }
                .padding(.horizontal, LayoutMetrics.screenPadding)
                .frame(maxHeight: .infinity)
            } else {
                stage(look)
                    .safeAreaBar(edge: .bottom, spacing: 0) { panel }
            }
        }
        .background {
            StageBackdrop(phase: phase)
                .ignoresSafeArea()
        }
        .navigationTitle(Text(verbatim: pet.displayName.sentenceCased))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        router.present(.makeFigure)
                    } label: {
                        Label("Make again from a photo", systemImage: "camera.fill")
                    }
                    .accessibilityIdentifier("figure.remake")
                    if BodyScanController.isSupported {
                        Button {
                            isScanning = true
                        } label: {
                            Label(hasScan ? "Scan the body again" : "Scan the body", systemImage: "viewfinder")
                        }
                        .accessibilityIdentifier("figure.scan")
                    }
                    if hasScan {
                        Button {
                            FigureStore.setScan(nil, for: pet, in: context)
                        } label: {
                            Label("Use the photo only", systemImage: "photo")
                        }
                        .accessibilityIdentifier("figure.removeScan")
                    }
                    Button(role: .destructive) {
                        confirmsRemoval = true
                    } label: {
                        Label("Remove the 3D pet", systemImage: "trash")
                    }
                    .accessibilityIdentifier("figure.remove")
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel(Text("3D pet options"))
                .accessibilityIdentifier("figure.menu")
            }
        }
        .fullScreenCover(isPresented: $isScanning) {
            BodyScanView(pet: pet) { FigureStore.setScan($0, for: pet, in: context) }
        }
        .confirmationDialog("Remove the 3D pet?", isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                FigureStore.remove(from: pet, in: context)
            }
            Button("Keep it", role: .cancel) {}
        } message: {
            Text("The photo is shown again. You can make a new 3D pet at any time.")
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                let next = DayPhase.current()
                if next != phase { phase = next }
            }
        }
    }

    private var hasScan: Bool {
        pet.figure.flatMap(FigureStore.recipe)?.scan != nil
    }

    private var panel: some View {
        VStack(spacing: Space.s4) {
            Text(verbatim: line)
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
                .multilineTextAlignment(.center)
                .accessibilityIdentifier("figure.line")
            Text(reduceMotion ? "Tap to stroke. Reduce Motion is on, so your pet keeps still." : "Tap or stroke your pet. Drag beside them to look around.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .multilineTextAlignment(.center)
            if pet.status != .preparing {
                Button {
                    router.present(.addMemory(isLetter: false))
                } label: {
                    Label("Write in the diary", systemImage: "square.and.pencil")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .buttonStyle(.miago(.primary, fullWidth: false))
                .padding(.top, Space.s8)
                .accessibilityIdentifier("figure.write")
            }
        }
        .padding(.horizontal, LayoutMetrics.screenPadding)
        .padding(.vertical, Space.s12)
        .frame(maxWidth: .infinity)
    }

    private var line: String {
        let name = pet.displayName.sentenceCased
        return switch phase {
        case .morning: String(localized: "\(name) is up and ready for the day")
        case .day: String(localized: "\(name) is keeping you company")
        case .evening: String(localized: "\(name) is winding down")
        case .night: String(localized: "\(name) is asleep")
        }
    }

    private var invitation: some View {
        ScreenScroll {
            FigureInvitation(pet: pet) {
                router.present(.makeFigure)
            }
        }
        .navigationTitle("3D pet")
    }
}

struct FigureInvitation: View {
    let pet: Pet
    let action: () -> Void

    private var tone: Tone { pet.status == .remembered || pet.status == .comfortCare ? .memorial : .accent }

    var body: some View {
        VStack(spacing: Space.s16) {
            PetAvatar(pet: pet, size: 132, ring: true)
                .miagoCardShadow()
            Text("Bring \(pet.displayName) to life")
                .font(.mTitle2)
                .foregroundStyle(.mTextPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("Miago makes a 3D pet from one photo, with the same coat, markings and eyes. It is made on this iPhone and the photo is not uploaded.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .multilineTextAlignment(.center)
            Button(action: action) {
                Label("Make a 3D pet", systemImage: "wand.and.stars")
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("figure.make")
        }
        .frame(maxWidth: .infinity)
        .miagoCard(padding: Space.s24)
    }
}
