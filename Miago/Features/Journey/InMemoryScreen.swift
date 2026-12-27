import MiagoKit
import SwiftData
import SwiftUI

struct InMemoryScreen: View {
    var body: some View {
        Text(verbatim: "InMemoryScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
