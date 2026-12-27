import MiagoKit
import SwiftData
import SwiftUI

struct VetSummaryScreen: View {
    let reason: String

    var body: some View {
        Text(verbatim: "VetSummaryScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
