import MiagoKit
import SwiftData
import SwiftUI

struct AssessmentResultScreen: View {
    let recordID: UUID

    var body: some View {
        Text(verbatim: "AssessmentResultScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
