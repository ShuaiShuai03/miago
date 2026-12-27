import MiagoKit
import SwiftData
import SwiftUI

struct StageGuideScreen: View {
    let step: JourneyStepKind

    var body: some View {
        Text(verbatim: "StageGuideScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
