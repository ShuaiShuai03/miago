import MiagoKit
import SwiftData
import SwiftUI

struct IdentifyBreedFlow: View {
    let petID: UUID

    var body: some View {
        Text(verbatim: "IdentifyBreedFlow")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
