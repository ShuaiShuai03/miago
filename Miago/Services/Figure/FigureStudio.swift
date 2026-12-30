import CryptoKit
import Foundation
import MiagoKit
import Observation
import PetStudio
import SwiftData
import UIKit

struct FigureDraft: Equatable {
    let id = UUID()
    let look: PetLook
    let photoMark: String
    var furLength: Float
    var scan: BodyScan?

    init(look: PetLook, photoMark: String, scan: BodyScan? = nil) {
        self.look = look
        self.photoMark = photoMark
        self.scan = scan
        furLength = look.shape.furLength
    }

    var shape: PetShape {
        var shape = look.shape
        shape.furLength = furLength
        return shape
    }

    static func == (first: FigureDraft, second: FigureDraft) -> Bool {
        first.id == second.id && first.furLength == second.furLength && first.scan == second.scan
    }
}

@Observable
final class FigureStudio {
    enum State: Equatable {
        case idle
        case working(PetFitStep, Double)
        case failed(FigureProblem)
        case ready(FigureDraft)
    }

    private(set) var state: State = .idle
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let reader: any PetPhotoReader
    @ObservationIgnored private let pace: Duration

    init(reader: (any PetPhotoReader)? = nil, pace: Duration = .milliseconds(420)) {
        self.reader = reader ?? Self.defaultReader
        self.pace = pace
    }

    nonisolated deinit {}

    private static var defaultReader: any PetPhotoReader {
        #if DEBUG && targetEnvironment(simulator)
        if let folder = ProcessInfo.processInfo.environment["MIAGO_PET_ANALYSIS"] {
            return RecordedPhotoReader(directory: URL(fileURLWithPath: folder))
        }
        #endif
        return VisionPhotoReader()
    }

    var isWorking: Bool {
        if case .working = state { return true }
        return false
    }

    func make(from image: UIImage, for pet: Pet) {
        let kind: PetKind = pet.species == .cat ? .cat : .dog
        let names = pet.isMixedBreed ? [] : pet.breedIDs.compactMap { BreedCatalog.shared.breed($0)?.nameEn }
        make(from: image, kind: kind, hints: FigureHints.make(species: pet.species, breedNames: names), scan: pet.figure.flatMap(FigureStore.recipe)?.scan)
    }

    func make(from image: UIImage, kind: PetKind, hints: PetHints, scan: BodyScan? = nil) {
        cancel()
        state = .working(.face, 0.02)
        let reader = reader
        let pace = pace
        task = Task {
            guard let upright = await PhotoLoading.normalised(image), let source = upright.cgImage else {
                state = .failed(.failed)
                return
            }
            let mark = Self.mark(of: source)
            let (steps, feed) = AsyncStream.makeStream(of: (PetFitStep, Double).self)
            let work = Task.detached(priority: .userInitiated) { () -> Result<PetLook, FigureProblem> in
                defer { feed.finish() }
                do throws(FigureProblem) {
                    return .success(try await FigureMaker.make(from: source, kind: kind, hints: hints, reader: reader) { feed.yield(($0, $1)) })
                } catch {
                    return .failure(error)
                }
            }
            await withTaskCancellationHandler {
                var shown: PetFitStep?
                for await (step, value) in steps {
                    if Task.isCancelled { return }
                    if let shown, shown != step { try? await Task.sleep(for: pace) }
                    if Task.isCancelled { return }
                    shown = step
                    state = .working(step, value)
                }
                let result = await work.value
                if Task.isCancelled { return }
                switch result {
                case .success(let look):
                    try? await Task.sleep(for: pace)
                    if Task.isCancelled { return }
                    state = .ready(FigureDraft(look: look, photoMark: mark, scan: scan))
                case .failure(let problem):
                    state = .failed(problem)
                }
            } onCancel: {
                work.cancel()
                feed.finish()
            }
        }
    }

    func setFurLength(_ value: Float) {
        guard case .ready(var draft) = state else { return }
        draft.furLength = value
        state = .ready(draft)
    }

    func setScan(_ scan: BodyScan?) {
        guard case .ready(var draft) = state else { return }
        draft.scan = scan
        state = .ready(draft)
    }

    func cancel() {
        task?.cancel()
        task = nil
        state = .idle
    }

    func waitUntilFinished() async {
        await task?.value
    }

    static func mark(of image: CGImage) -> String {
        guard let values = PhotoFingerprint.make(image) else { return "" }
        return SHA256.hash(data: Data(values)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}

enum FigureStore {
    @discardableResult
    static func save(_ draft: FigureDraft, for pet: Pet, in context: ModelContext, now: Date = .now) async -> PetFigure? {
        let coat = draft.look.coat
        let recipe = FigureRecipe(shape: draft.shape, palette: draft.look.palette, scan: draft.scan)
        guard let recipeData = try? JSONEncoder().encode(recipe),
              let coatData = await Task.detached(priority: .userInitiated, operation: { coat.encoded() }).value,
              !pet.isDeleted, pet.modelContext != nil else { return nil }
        let older = pet.figures ?? []
        let figure = PetFigure(createdAt: now, recipe: recipeData, coat: coatData, photoMark: draft.photoMark)
        context.insert(figure)
        figure.pet = pet
        for item in older { context.delete(item) }
        do {
            try context.save()
            return figure
        } catch {
            context.rollback()
            return nil
        }
    }

    @discardableResult
    static func setScan(_ scan: BodyScan?, for pet: Pet, in context: ModelContext) -> Bool {
        guard !pet.isGone, let figure = pet.figure, var recipe = recipe(of: figure) else { return false }
        recipe.scan = scan
        guard let data = try? JSONEncoder().encode(recipe) else { return false }
        figure.recipe = data
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            return false
        }
    }

    static func remove(from pet: Pet, in context: ModelContext) {
        for figure in pet.figures ?? [] { context.delete(figure) }
        try? context.save()
    }

    static func recipe(of figure: PetFigure) -> FigureRecipe? {
        try? JSONDecoder().decode(FigureRecipe.self, from: figure.recipe)
    }
}
