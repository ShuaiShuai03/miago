import MiagoKit
import SwiftData
import SwiftUI

struct AddSnackSheet: View {
    let planItemID: UUID?

    var body: some View {
        Text(verbatim: "AddSnackSheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
