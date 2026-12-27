import MiagoKit
import SwiftData
import SwiftUI

struct FindingDetailScreen: View {
    let recordID: UUID
    let findingID: String

    var body: some View {
        Text(verbatim: "FindingDetailScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
