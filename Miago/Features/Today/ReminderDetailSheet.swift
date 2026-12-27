import MiagoKit
import SwiftData
import SwiftUI

struct ReminderDetailSheet: View {
    let routineID: UUID

    var body: some View {
        Text(verbatim: "ReminderDetailSheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
