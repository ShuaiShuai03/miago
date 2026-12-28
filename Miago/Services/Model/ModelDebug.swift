#if DEBUG
import Foundation
import MiagoKit

struct StubModelClient: LanguageModelClient {
    var mode: String

    func reply(to prompt: ModelPrompt, onPartial: (String) -> Void) async -> Result<String, ModelFailure> {
        if mode == "slow" { try? await Task.sleep(for: .seconds(4)) }
        if mode == "fail" { return .failure(.offline) }
        if mode == "dose" { return .success("Brush her about once a week. You could give 5 mg of ibuprofen for the pain.\nUSED:\nSOURCES:") }
        let chinese = prompt.system.contains("简体中文")
        let system = prompt.system
        if system.contains("single word OK") { return .success("OK") }
        if system.contains("Rewrite the health check findings") {
            return .success(chinese ? "最近两个月体重略有上升，零食也多次超过每日建议量。疫苗和驱虫都在按计划进行。" : "Weight has crept up a little over the last two months, and treats went over the daily allowance on most days. Vaccines and parasite care are up to date.")
        }
        if system.contains("Answer the owner's question") {
            return .success((chinese ? "很多成年猫在白天变短、家里变凉时会多睡一些，单凭这一点通常不用担心。记录里食欲正常、体重稳定，也符合这种情况。" : "Many adult cats sleep a little more when days are short and the home is cooler, so on its own this is usually nothing to worry about. The record shows a normal appetite and a steady weight, which fits that.") + "\nUSED: R1, R2\nSOURCES: S1")
        }
        if system.contains("Look at the photo") {
            return .success(chinese ? "看法一致：体型、耳朵和脸部特征都与最接近的品种相符。只凭照片无法排除混血的可能。" : "It agrees. The build, ears and face fit the closest match. From a photo alone it can't rule out a mix.")
        }
        if system.contains("Draft one warm caption") {
            return .success(chinese ? "在新窗台上的第一个下午，她看了整整一小时的鸟。" : "First afternoon in the new window seat. She watched the birds for an hour.")
        }
        if system.contains("Draft a factual note") {
            return .success(chinese ? "今天早上开始在猫砂盆里用力排尿，不吃东西并且躲起来。12月26日呕吐过一次。体重稳定。" : "Straining in the litter box since this morning, not eating and hiding. Vomited once on 26 Dec. Weight is steady.")
        }
        return .success("OK")
    }
}

enum ModelDebug {
    static let sampleProviderID = UUID(uuidString: "0A0A0A0A-0000-4000-8000-00000000A1A1") ?? UUID()

    static func configure(_ service: ModelService, inMemory: Bool) {
        let mode = DebugLaunch.value("-MiagoModel") ?? (inMemory ? "stub" : "real")
        switch mode {
        case "real":
            break
        case "off":
            service.siriStatusOverride = .deviceNotEligible
        default:
            service.siriStatusOverride = .available
            service.stubClient = StubModelClient(mode: mode)
        }
        guard let providerMode = DebugLaunch.value("-MiagoModelProvider") else { return }
        let provider = ModelProvider(id: sampleProviderID, name: "My provider", address: "https://api.example.com/v1", model: "example-model", readsPhotos: true)
        service.settings.save(provider, key: "debug-placeholder")
        if providerMode != "unconsented" { service.settings.grantConsent(provider) }
        if providerMode != "listed" { service.settings.select(.provider(provider.id)) }
    }
}
#endif
