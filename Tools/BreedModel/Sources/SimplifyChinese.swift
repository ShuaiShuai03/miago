import Foundation

@main
struct SimplifyChinese {
    static func main() {
        let transform = StringTransform("Hant-Hans")
        while let line = readLine(strippingNewline: true) {
            print(line.applyingTransform(transform, reverse: false) ?? line)
        }
    }
}
