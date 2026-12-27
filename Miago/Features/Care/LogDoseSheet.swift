import MiagoKit
import SwiftData
import SwiftUI

struct LogDoseSheet: View {
    let treatmentID: UUID
    let scheduled: Date

    var body: some View {
        Text(verbatim: "LogDoseSheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
