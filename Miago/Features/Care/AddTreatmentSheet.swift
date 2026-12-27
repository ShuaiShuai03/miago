import MiagoKit
import SwiftData
import SwiftUI

struct AddTreatmentSheet: View {
    let kind: TreatmentKind?

    var body: some View {
        Text(verbatim: "AddTreatmentSheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
