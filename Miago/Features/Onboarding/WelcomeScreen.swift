import MiagoKit
import SwiftData
import SwiftUI

struct WelcomeScreen: View {
    var body: some View {
        Text(verbatim: "WelcomeScreen")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .miagoScreenBackground()
    }
}
