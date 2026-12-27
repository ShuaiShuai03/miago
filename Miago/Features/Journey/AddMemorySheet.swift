import MiagoKit
import SwiftData
import SwiftUI

struct AddMemorySheet: View {
    let isLetter: Bool

    var body: some View {
        Text(verbatim: "AddMemorySheet")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
