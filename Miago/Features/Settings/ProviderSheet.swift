import MiagoKit
import SwiftUI

struct ProviderSheet: View {
    let providerID: UUID?
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var id = UUID()
    @State private var name = ""
    @State private var address = ""
    @State private var modelName = ""
    @State private var key = ""
    @State private var readsPhotos = false
    @State private var loaded = false
    @State private var showsIssues = false
    @State private var isTesting = false
    @State private var testResult: TestResult?
    @State private var confirmsRemoval = false

    private enum TestResult: Equatable {
        case passed
        case failed(ModelFailure)
    }

    private var existing: ModelProvider? {
        providerID.flatMap { model.settings.provider($0) }
    }

    private var draft: ModelProvider {
        ModelProvider(id: id, name: name, address: address, model: modelName, readsPhotos: readsPhotos)
    }

    private var hasStoredKey: Bool {
        existing.map { model.settings.hasKey($0) } ?? false
    }

    var body: some View {
        SheetScaffold(title: existing == nil ? "Add a provider" : "Edit provider", confirmTitle: "Save", onConfirm: save) {
            MiagoField(label: "Name", error: showsIssues && draft.issues.contains(.missingName) ? "Give this provider a name" : nil) {
                TextField("My provider", text: $name)
                    .accessibilityIdentifier("provider.name")
            }
            VStack(alignment: .leading, spacing: Space.s4) {
                MiagoField(label: "API address", error: addressError) {
                    TextField(text: $address, prompt: Text(verbatim: "https://api.example.com/v1")) { Text("API address") }
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("provider.address")
                }
                if addressError == nil {
                    helper("The base address of an OpenAI-compatible API. It must start with https://.")
                }
            }
            MiagoField(label: "Model", error: showsIssues && draft.issues.contains(.missingModel) ? "Enter the model’s name" : nil) {
                TextField(text: $modelName, prompt: Text(verbatim: "example-model")) { Text("Model") }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("provider.model")
            }
            VStack(alignment: .leading, spacing: Space.s4) {
                MiagoField(label: "API key", error: keyRejected ? "The provider didn’t accept this key." : nil) {
                    SecureField(hasStoredKey ? "Saved. Type to replace it" : "Paste your key", text: $key)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("provider.key")
                }
                if !keyRejected {
                    helper("Kept in this iPhone’s Keychain. Not synced or exported.")
                }
            }
            RowGroup {
                ToggleRow(icon: "photo", title: Text("This model can read photos"), subtitle: Text("Needed for a breed second opinion"), isOn: $readsPhotos)
                    .accessibilityIdentifier("provider.photos")
            }
            LoadingButton(title: "Test connection", kind: .secondary, isLoading: isTesting, action: test)
                .accessibilityIdentifier("provider.test")
            if let testResult {
                switch testResult {
                case .passed:
                    BannerView("Connected", message: "\(draft.trimmedModel) answered. You can save this provider.", tone: .ok, icon: "checkmark.circle.fill")
                        .accessibilityIdentifier("provider.test.passed")
                case .failed(let failure):
                    Banner.View(tone: .caution, icon: "exclamationmark.triangle.fill", title: "Couldn’t connect", message: nil) {
                        Text(verbatim: ModelFailureText.connection(failure))
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    .accessibilityIdentifier("provider.test.failed")
                }
            }
            if existing != nil {
                Button("Remove this provider", role: .destructive) {
                    confirmsRemoval = true
                }
                .buttonStyle(.miago(.destructive))
                .accessibilityIdentifier("provider.remove")
            }
        }
        .onAppear(perform: load)
        .onChange(of: [name, address, modelName, key]) { _, _ in testResult = nil }
        .confirmationDialog("Remove this provider?", isPresented: $confirmsRemoval, titleVisibility: .visible) {
            Button("Remove", role: .destructive, action: remove)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its key is deleted from this iPhone. Miago goes back to Siri AI.")
        }
    }

    private var keyRejected: Bool {
        testResult == .failed(.notAuthorised)
    }

    private var addressError: LocalizedStringKey? {
        guard showsIssues else { return nil }
        let issues = draft.issues
        if issues.contains(.missingAddress) { return "Enter the provider’s address" }
        if issues.contains(.insecureAddress) { return "The address must start with https://" }
        if issues.contains(.addressHoldsCredentials) { return "Leave user names and passwords out of the address" }
        if issues.contains(.invalidAddress) { return "This doesn’t look like a web address" }
        return nil
    }

    private func helper(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.mCaption)
            .foregroundStyle(.mTextSecondary)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let existing else { return }
        id = existing.id
        name = existing.name
        address = existing.address
        modelName = existing.model
        readsPhotos = existing.readsPhotos
    }

    private var typedKey: String? {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func test() {
        showsIssues = true
        guard draft.isComplete else { return }
        let provider = draft
        let usedKey = typedKey ?? model.settings.keys.key(for: provider.id)
        isTesting = true
        testResult = nil
        Task {
            let failure = await model.check(provider, key: usedKey)
            isTesting = false
            testResult = failure.map(TestResult.failed) ?? .passed
        }
    }

    private func save() {
        showsIssues = true
        let provider = draft
        guard provider.isComplete, model.settings.save(provider, key: typedKey) else { return }
        key = ""
        if model.settings.hasConsent(provider) {
            dismiss()
        } else {
            router.replaceSheet(with: .providerConsent(provider.id))
        }
    }

    private func remove() {
        if let existing { model.settings.remove(existing) }
        dismiss()
    }
}

struct ProviderConsentSheet: View {
    let providerID: UUID
    @Environment(ModelService.self) private var model
    @Environment(\.dismiss) private var dismiss

    private var provider: ModelProvider? {
        model.settings.provider(providerID)
    }

    var body: some View {
        if let provider {
            let host = (try? provider.endpoint().host) ?? provider.address
            SheetScaffold(title: "Sharing with \(provider.trimmedName)") {
                Text("Miago will send this to \(host)")
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                RowGroup {
                    DetailRow(icon: "doc.text.fill", title: Text("What you type and your pets’ records"), subtitle: Text("Your messages, and the profiles, logs, medicines and doses, reminders, notes and settings a request needs"), showsChevron: false)
                    DetailRow(icon: "photo", title: Text("Your pet’s photo"), subtitle: Text(provider.readsPhotos ? "Only when you ask for a breed second opinion" : "Never: this model is set to text only"), showsChevron: false)
                }
                BannerView(
                    "The provider handles this under its own terms",
                    message: "Miago can’t see or control what the provider keeps. Your provider may charge you for use.",
                    tone: .neutral,
                    icon: "info.circle.fill"
                )
                Button {
                    model.settings.grantConsent(provider)
                    model.settings.select(.provider(provider.id))
                    dismiss()
                } label: {
                    Text("Agree and use \(provider.trimmedName)")
                }
                .buttonStyle(.miago(.primary))
                .accessibilityIdentifier("consent.agree")
                Button("Not now") {
                    dismiss()
                }
                .buttonStyle(.miago(.plain))
                .accessibilityIdentifier("consent.notNow")
                Text("You can switch back to Siri AI at any time in Settings.")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
        } else {
            SheetScaffold(title: "AI model") {
                EmptyStateView(icon: "globe", title: "This provider was removed", message: "Add it again in Settings.")
            }
        }
    }
}
