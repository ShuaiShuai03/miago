import MiagoKit
import SwiftData
import SwiftUI

struct LogActivitySheet: View {
    let kind: RoutineKind?

    var body: some View {
        Text(verbatim: "LogActivitySheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
