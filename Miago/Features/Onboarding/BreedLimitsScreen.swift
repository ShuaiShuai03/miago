import SwiftUI

struct BreedLimitsScreen: View {
    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            StepHeader(
                title: Text("A suggestion, not an answer"),
                message: Text("Miago looks at your photo and tells you which breeds it most resembles. It can’t tell you what your pet is.")
            )
            GuidanceCard {
                GuidanceRow(
                    icon: "iphone",
                    title: Text("It runs on this iPhone"),
                    detail: Text("The model is part of the app. Your photo is not uploaded or shared.")
                )
                GuidanceRow(
                    icon: "eye.fill",
                    title: Text("It compares appearance"),
                    detail: Text("Coat, ears, face and build are matched against the breeds it knows. It can’t see ancestry, and it only knows a limited list of breeds.")
                )
                GuidanceRow(
                    icon: "shuffle",
                    title: Text("It’s often wrong for mixed breeds"),
                    detail: Text("In studies of shelter dogs, breed labels based on looks often disagreed with DNA results, even when experienced staff made the call.")
                )
                GuidanceRow(
                    icon: "checkmark.seal.fill",
                    tone: .ok,
                    title: Text("A DNA test is the reliable way"),
                    detail: Text("If the breed matters for a health decision, ask your vet about a DNA test.")
                )
                GuidanceRow(
                    icon: "hand.tap.fill",
                    title: Text("You decide"),
                    detail: Text("Nothing is saved as the breed until you choose it, and you can change it at any time.")
                )
            }
            GroupLabel("Sources")
            GuidanceCard {
                GuidanceRow(
                    icon: "book.closed.fill",
                    tone: .neutral,
                    title: Text("Voith et al., 2013"),
                    detail: Text("Compared visual breed identification of dogs with DNA results.")
                )
                GuidanceRow(
                    icon: "book.closed.fill",
                    tone: .neutral,
                    title: Text("Gunter et al., 2018"),
                    detail: Text("Compared shelter staff breed labels with genetic testing.")
                )
            }
        }
        .sheetGeometryProbe()
        .navigationTitle("How suggestions work")
        .navigationBarTitleDisplayMode(.inline)
    }
}
