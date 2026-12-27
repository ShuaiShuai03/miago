import MiagoKit
import SwiftData
import SwiftUI

struct TreatmentDetailScreen: View {
    let treatmentID: UUID

    var body: some View {
        Text(verbatim: "TreatmentDetailScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
