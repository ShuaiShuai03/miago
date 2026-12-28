import MiagoKit
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

nonisolated struct BackupFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = contents
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private enum DataNotice: Equatable {
    case exported(String)
    case exportFailed
    case imported(ImportSummary)
    case importFailed(String)
    case deleteFailed
}

private struct PendingImport: Identifiable {
    let id = UUID()
    let data: Data
    let summary: ImportSummary
}

struct SettingsDataScreen: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model
    @Environment(\.modelContext) private var context
    @Environment(\.syncState) private var launchSyncState
    @Environment(\.openURL) private var openURL
    @State private var notice: DataNotice?
    @State private var exportFile: BackupFile?
    @State private var exportName = ""
    @State private var showsExporter = false
    @State private var showsImporter = false
    @State private var pendingImport: PendingImport?
    @State private var showsDeleteWarning = false
    @State private var showsDeleteFinal = false

    private var isPaused: Bool {
        if case .paused = SettingsDebugOverride.syncState(launchSyncState) { return true }
        return false
    }

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            if let notice {
                noticeBanner(notice)
            }
            if isPaused {
                BannerView(
                    "iCloud sync is paused",
                    message: "Miago couldn't reach your iCloud when it opened. Everything is still safe on this iPhone, and sync is tried again the next time Miago opens.",
                    tone: .caution,
                    icon: "exclamationmark.triangle.fill"
                )
                .accessibilityIdentifier("settings.data.syncPaused")
            }

            VStack(alignment: .leading, spacing: Space.s12) {
                RowGroup {
                    ICloudSyncRow(showsStatus: true)
                }
                SyncRestartNote()
                if isPaused {
                    Button("Open Settings") {
                        if let url = SystemSettingsLink.app { openURL(url) }
                    }
                    .buttonStyle(.miagoSecondary)
                    .accessibilityIdentifier("settings.data.openSettings")
                }
                Text("Your records are stored on this iPhone. With iCloud sync on, they are also kept in your private iCloud and on your other devices.")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
            }

            ScreenSection("Take your data with you") {
                RowGroup {
                    Button(action: startExport) {
                        DetailRow(icon: "square.and.arrow.up.fill", title: Text("Export everything"), subtitle: Text("Records as JSON, photos included"))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.data.export")

                    Button {
                        router.open(.vetSummary(reason: ""), in: .health)
                    } label: {
                        DetailRow(icon: "doc.text.fill", title: Text("Export a vet summary"), subtitle: Text("One-page PDF per pet"))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.data.vetSummary")

                    Button {
                        showsImporter = true
                    } label: {
                        DetailRow(icon: "arrow.clockwise", title: Text("Import from a backup"))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.data.import")
                }
            }

            BannerView("No lock-in", message: "Export is free and always available.", tone: .ok, icon: "checkmark.seal.fill")

            Button("Delete all data") {
                showsDeleteWarning = true
            }
            .buttonStyle(.miagoDestructive)
            .accessibilityIdentifier("settings.data.deleteAll")
        }
        .navigationTitle("Data and export")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .fileExporter(isPresented: $showsExporter, document: exportFile, contentType: .json, defaultFilename: exportName) { result in
            exportFile = nil
            switch result {
            case .success(let url): notice = .exported(url.lastPathComponent)
            case .failure: notice = .exportFailed
            }
        }
        .fileImporter(isPresented: $showsImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url): readBackup(at: url)
            case .failure(let error): notice = .importFailed(error.localizedDescription)
            }
        }
        .alert(
            pendingImport?.summary.isEmpty == true ? Text("Nothing new to import") : Text("Import this backup?"),
            isPresented: Binding(get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }),
            presenting: pendingImport
        ) { pending in
            if pending.summary.isEmpty {
                Button("OK", role: .cancel) {}
            } else {
                Button("Import") { runImport(pending) }
                Button("Cancel", role: .cancel) {}
            }
        } message: { pending in
            Text(verbatim: importDetail(pending.summary, done: false))
        }
        .alert("Delete all data?", isPresented: $showsDeleteWarning) {
            Button("Continue", role: .destructive) { showsDeleteFinal = true }
            Button("Export first") { startExport() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every pet, record and photo will be deleted from Miago on this iPhone, and from your iCloud if sync is on. This can't be undone. Export a backup first if you might want anything back.")
        }
        .alert("Delete everything now?", isPresented: $showsDeleteFinal) {
            Button("Delete everything", role: .destructive) { deleteEverything() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This is the last step. Your pets and all their records and photos will be gone for good.")
        }
    }

    @ViewBuilder private func noticeBanner(_ notice: DataNotice) -> some View {
        switch notice {
        case .exported(let name):
            BannerView("Backup saved", message: "\(name) is in the place you chose.", tone: .ok, icon: "checkmark.circle.fill")
                .accessibilityIdentifier("settings.data.notice")
        case .exportFailed:
            Banner.View(
                tone: .urgent,
                icon: "exclamationmark.circle.fill",
                title: "Couldn't export",
                message: "Your data is still here. Check storage space and try again."
            ) {
                Button("Try again", systemImage: "arrow.clockwise", action: startExport)
                    .buttonStyle(BannerActionButtonStyle())
            }
            .accessibilityIdentifier("settings.data.notice")
        case .imported(let summary):
            BannerView("Backup imported", message: "\(importDetail(summary, done: true))", tone: .ok, icon: "checkmark.circle.fill")
                .accessibilityIdentifier("settings.data.notice")
        case .importFailed(let reason):
            Banner.View(
                tone: .urgent,
                icon: "exclamationmark.circle.fill",
                title: "Couldn't import",
                message: "\(reason) Nothing in Miago was changed."
            ) {
                Button("Try again", systemImage: "arrow.clockwise") { showsImporter = true }
                    .buttonStyle(BannerActionButtonStyle())
            }
            .accessibilityIdentifier("settings.data.notice")
        case .deleteFailed:
            Banner.View(
                tone: .urgent,
                icon: "exclamationmark.circle.fill",
                title: "Couldn't delete",
                message: "Nothing was deleted. Check storage space and try again."
            ) {
                Button("Try again", systemImage: "arrow.clockwise") { showsDeleteWarning = true }
                    .buttonStyle(BannerActionButtonStyle())
            }
            .accessibilityIdentifier("settings.data.notice")
        }
    }

    private func importDetail(_ summary: ImportSummary, done: Bool) -> String {
        if summary.isEmpty {
            return String(localized: "Everything in this backup is already in Miago.")
        }
        var lines: [String] = []
        if !done {
            lines.append(String(localized: "Backup from \(Fmt.fullDay(summary.exportedAt))."))
        }
        let names = summary.addedPetNames.filter { !$0.isEmpty }
        if !names.isEmpty {
            lines.append(done
                ? String(localized: "Pets added: \(Fmt.list(names)).")
                : String(localized: "Pets to add: \(Fmt.list(names))."))
        }
        lines.append(done
            ? String(localized: "Records added: \(summary.recordsAdded).")
            : String(localized: "Records to add: \(summary.recordsAdded)."))
        if summary.totalAlreadyPresent > 0 {
            lines.append(String(localized: "Already in Miago and left unchanged: \(summary.totalAlreadyPresent)."))
        }
        return done ? Fmt.sentences(lines) : lines.joined(separator: "\n")
    }

    private func startExport() {
        do {
            exportFile = BackupFile(data: try DataExport.makeBackup(context: context))
            exportName = DataExport.backupFilename()
            notice = nil
            showsExporter = true
        } catch {
            notice = .exportFailed
        }
    }

    private func readBackup(at url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        do {
            let data = try Data(contentsOf: url)
            let summary = try DataExport.preview(of: data, in: context, mode: .merge)
            notice = nil
            pendingImport = PendingImport(data: data, summary: summary)
        } catch {
            notice = .importFailed(failureReason(error))
        }
    }

    private func runImport(_ pending: PendingImport) {
        do {
            let summary = try DataExport.restore(from: pending.data, into: context, mode: .merge)
            notice = .imported(summary)
            SettingsSignal.postNotificationSettingsChanged()
        } catch {
            notice = .importFailed(failureReason(error))
        }
    }

    private func failureReason(_ error: Error) -> String {
        if let known = error as? DataExportError, let text = known.errorDescription {
            return text
        }
        return String(localized: "Miago couldn't read that file.")
    }

    private func deleteEverything() {
        do {
            try DataExport.eraseAll(in: context)
            model.settings.removeAll()
            settings.selectedPetID = nil
            settings.hasOnboarded = false
            SettingsSignal.postNotificationSettingsChanged()
        } catch {
            notice = .deleteFailed
        }
    }
}
