import MiagoKit
import SwiftData
import SwiftUI

struct EditRoutineSheet: View {
    let routineID: UUID?

    var body: some View {
        Text(verbatim: "EditRoutineSheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
