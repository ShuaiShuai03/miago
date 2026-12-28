import Foundation

extension ModelSettings {
    func skipAI() {
        setupPromptShown = true
        isAIEnabled = false
    }

    func turnOnAI() {
        setupPromptShown = true
        isAIEnabled = true
    }
}
