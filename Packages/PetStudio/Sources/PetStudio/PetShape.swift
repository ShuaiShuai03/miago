import Foundation

public enum PetKind: String, Codable, Sendable, CaseIterable {
    case cat
    case dog
}

public enum EarStyle: String, Codable, Sendable, CaseIterable {
    case erect
    case folded
    case dropped
}

public struct PetShape: Codable, Sendable, Equatable {
    public var kind: PetKind
    public var headScale: Float
    public var skullWidth: Float
    public var cheekFullness: Float
    public var muzzleLength: Float
    public var muzzleWidth: Float
    public var eyeSpacing: Float
    public var eyeSize: Float
    public var eyeHeight: Float
    public var noseSize: Float
    public var noseDrop: Float
    public var earStyle: EarStyle
    public var earLength: Float
    public var earWidth: Float
    public var earSpread: Float
    public var earTilt: Float
    public var bodyLength: Float
    public var girth: Float
    public var legLength: Float
    public var legThickness: Float
    public var tailLength: Float
    public var tailThickness: Float
    public var tailCurl: Float
    public var furLength: Float

    public static func base(_ kind: PetKind) -> PetShape {
        switch kind {
        case .cat:
            PetShape(
                kind: .cat, headScale: 1, skullWidth: 1, cheekFullness: 1, muzzleLength: 1, muzzleWidth: 1,
                eyeSpacing: 1, eyeSize: 1, eyeHeight: 0, noseSize: 1, noseDrop: 1, earStyle: .erect, earLength: 1,
                earWidth: 1, earSpread: 18, earTilt: 0, bodyLength: 1, girth: 1, legLength: 1, legThickness: 1,
                tailLength: 1, tailThickness: 1, tailCurl: 0.3, furLength: 0.35
            )
        case .dog:
            PetShape(
                kind: .dog, headScale: 1, skullWidth: 1, cheekFullness: 1, muzzleLength: 1, muzzleWidth: 1,
                eyeSpacing: 1, eyeSize: 1, eyeHeight: 0, noseSize: 1, noseDrop: 1, earStyle: .dropped, earLength: 1,
                earWidth: 1, earSpread: 25, earTilt: 0, bodyLength: 1, girth: 1, legLength: 1, legThickness: 1,
                tailLength: 1, tailThickness: 1, tailCurl: 0.35, furLength: 0.4
            )
        }
    }
}

public enum PetPose: String, Codable, Sendable, CaseIterable {
    case stand
    case sit
    case lie
    case sleep
}
