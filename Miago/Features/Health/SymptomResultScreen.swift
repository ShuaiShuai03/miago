import MiagoKit
import SwiftData
import SwiftUI

struct SymptomResultScreen: View {
    let recordID: UUID

    var body: some View {
        Text(verbatim: "SymptomResultScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
