import MiagoKit
import PetStudio
import SwiftUI

struct PetFigureView: View {
    let pet: Pet
    let look: StageLook
    var phase: DayPhase
    var framing: StageFraming = .hero
    var cue: StageCue?
    var isActive = true
    @State private var model = StageModel()
    @State private var isVisible = true

    var body: some View {
        PetStage(look: look, phase: phase, framing: framing, cue: cue, isActive: isActive && isVisible, model: model)
            .overlay {
                if !model.isReady {
                    PetAvatar(pet: pet, size: 132, ring: true)
                }
            }
            .onScrollVisibilityChange(threshold: 0.05) { isVisible = $0 }
            .onAppear { isVisible = true }
            .onDisappear { isVisible = false }
            .onChange(of: model.touchCount) {
                guard let spot = model.lastTouch else { return }
                AccessibilityNotification.Announcement(FigureText.touch(spot, pet: pet, asleep: phase.pose == .sleep)).post()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: FigureText.description(pet: pet, phase: phase)))
            .accessibilityValue(model.isReady ? Text("Ready") : Text("Loading"))
            .accessibilityAddTraits(.isImage)
            .accessibilityAction(named: Text("Stroke the head")) { model.touch(.head) }
            .accessibilityAction(named: Text("Scratch an ear")) { model.touch(.ear) }
            .accessibilityAction(named: Text("Stroke the back")) { model.touch(.back) }
            .accessibilityAction(named: Text("Touch the tail")) { model.touch(.tail) }
            .accessibilityIdentifier("figure.stage")
    }
}

extension DayPhase {
    static func current(_ date: Date = .now, calendar: Calendar = .current) -> DayPhase {
        #if DEBUG
        if let forced = DebugLaunch.value("-MiagoDayPhase").flatMap(DayPhase.init(rawValue:)) { return forced }
        #endif
        return DayPhase(hour: calendar.component(.hour, from: date))
    }
}
