import UIKit
import SwiftUI
import UniformTypeIdentifiers

private func localized(_ ru: String, _ en: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("ru") == true ? ru : en
}

// Zorro green, from the icon. Brighter in dark mode.
private let accent = Color(uiColor: UIColor { traits in
    traits.userInterfaceStyle == .dark
        ? UIColor(red: 0.447, green: 0.804, blue: 0.725, alpha: 1)
        : UIColor(red: 0.122, green: 0.435, blue: 0.380, alpha: 1)
})

@MainActor
final class ShareViewController: UIViewController {
    private var task: Task<Void, Never>?
    private let model = ShareModel()

    private func finish() {
        task?.cancel()
        model.cancel()
        extensionContext?.completeRequest(returningItems: nil)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareResultView(model: model, close: { [weak self] in
            self?.finish()
        }))
        view.backgroundColor = .systemBackground
        addChild(host)
        view.addSubview(host.view)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        host.didMove(toParent: self)
        preferredContentSize = CGSize(width: 420, height: 440)
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
                var ids = Set<String>()
                for provider in items.flatMap({ $0.attachments ?? [] }).prefix(8) {
                    let type = provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) ? UTType.url.identifier : UTType.plainText.identifier
                    guard provider.hasItemConformingToTypeIdentifier(type) else { continue }
                    let value = try await provider.loadItem(forTypeIdentifier: type)
                    try Task.checkCancellation()
                    let text = (value as? URL)?.absoluteString ?? (value as? String)
                    if let text, let id = SharedVideo.id(in: text) { ids.insert(id) }
                }
                guard ids.count == 1, let id = ids.first else {
                    model.error = localized("Эта ссылка не подходит. Поделитесь ссылкой на одно видео с поддерживаемого сайта.", "This link is not supported. Share a link to one video from a supported site.")
                    model.loading = false
                    return
                }
                model.videoID = id
                model.retry()
            } catch {
                guard !Task.isCancelled else { return }
                model.error = localized("Не удалось прочитать ссылку. Попробуйте поделиться ей ещё раз.", "Could not read the link. Try sharing it again.")
                model.loading = false
            }
        }
    }
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Configure the existing presentation only. Never present a second sheet
        // inside the remote Share Extension container.
        let compact = UISheetPresentationController.Detent.Identifier("statistics")
        let controller = navigationController ?? self
        controller.preferredContentSize = preferredContentSize
        if let sheet = controller.sheetPresentationController {
            sheet.detents = [
                .custom(identifier: compact) { context in min(440, context.maximumDetentValue) },
                .large()
            ]
            sheet.selectedDetentIdentifier = traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? .large : compact
            sheet.prefersGrabberVisible = true
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        task?.cancel()
        model.cancel()
    }

}

@MainActor
private final class ShareModel: ObservableObject {
    @Published var videoID: String?
    @Published var statistics: VideoStatistics?
    @Published var loading = true
    @Published var error: String?
    @Published var asking = false
    @Published var declined = false
    private var retryTask: Task<Void, Never>?
    func retry() { retryTask?.cancel(); retryTask = Task { await load() } }
    func cancel() { retryTask?.cancel() }
    /// The answer that could not be saved. "Try again" repeats it, never the lookup.
    private var unsaved: Bool?
    /// Set at once on refusal, so that nothing is sent even if the marker file could not be removed.
    private var withdrawn = false
    func tryAgain() { if let unsaved { answer(unsaved) } else { retry() } }
    func askPermission() { loading = false; error = nil; statistics = nil; asking = true }
    func answer(_ allowed: Bool) {
        cancel()
        withdrawn = !allowed
        do { try EstimatePermission.shared.set(allowed) } catch {
            unsaved = allowed
            self.error = localized("Не удалось сохранить выбор. Сейчас ничего не отправляется. Попробуйте ещё раз.", "Your choice could not be saved. Nothing is being sent now. Please try again.")
            asking = false; loading = false; statistics = nil
            return
        }
        unsaved = nil
        declined = !allowed
        if allowed { asking = false; retry() } else { askPermission() }
    }
    func load() async {
        guard let videoID else { return }
        guard !withdrawn, EstimatePermission.shared.isAllowed else { askPermission(); return }
        loading = true; error = nil
        do {
            let result = try await StatisticsClient.fetch(videoID: videoID)
            try Task.checkCancellation()
            statistics = result
        } catch {
            guard !Task.isCancelled else { return }
            self.error = localized("Статистика сейчас недоступна. Проверьте соединение и повторите.", "Statistics are unavailable. Check your connection and try again.")
        }
        loading = false
    }
}

private struct ShareResultView: View {
    @ObservedObject var model: ShareModel
    let close: () -> Void
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if model.asking {
                        permission
                    } else if model.loading {
                        ProgressView(localized("Получаем статистику…", "Loading statistics…"))
                            .frame(maxWidth: .infinity, minHeight: 170)
                    } else if let error = model.error {
                        Image(systemName: "wifi.exclamationmark").font(.largeTitle).foregroundStyle(.secondary)
                        Text(error).font(.title3)
                        if model.videoID != nil {
                            Button(localized("Повторить", "Try again")) { model.tryAgain() }.buttonStyle(.borderedProminent)
                        }
                    } else if let stats = model.statistics {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 12) {
                                metric(title: localized("Лайки", "Likes"), value: stats.likes.formatted(), icon: "hand.thumbsup.fill", color: .primary)
                                metric(title: localized("Дизлайки", "Dislikes"), value: "≈ " + stats.dislikes.formatted(), icon: "hand.thumbsdown.fill", color: accent)
                            }
                            VStack(spacing: 12) {
                                metric(title: localized("Лайки", "Likes"), value: stats.likes.formatted(), icon: "hand.thumbsup.fill", color: .primary)
                                metric(title: localized("Дизлайки", "Dislikes"), value: "≈ " + stats.dislikes.formatted(), icon: "hand.thumbsdown.fill", color: accent)
                            }
                        }
                        Text(localized("≈ — оценка независимого открытого сервиса.", "≈ is an estimate from an independent open service."))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if !model.asking { DisclosureGroup(localized("Источник и данные", "Source & privacy")) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(localized("Передаётся ID видео. Сервис видит IP-адрес. Голоса не отправляются.", "The video ID is shared. The service sees your IP address. No votes are submitted."))
                            Link(localized("Источник данных ↗", "Data source ↗"), destination: URL(string: "https://returnyoutubedislike.com/")!)
                            Link(localized("Политика приватности ↗", "Privacy policy ↗"), destination: URL(string: "https://malina.page/zorro/privacy.html")!)
                            // Also while loading, after an error and for an unsupported link.
                            if EstimatePermission.shared.isAllowed {
                                Button(localized("Отозвать разрешение", "Withdraw permission")) { model.answer(false) }
                            }
                        }.font(.footnote).foregroundStyle(.secondary).padding(.top, 8)
                    }.font(.footnote) }

                }.padding(24).frame(maxWidth: 560, alignment: .leading).frame(maxWidth: .infinity)
            }
            .navigationTitle("Zorro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: close) {
                        Image(systemName: "xmark")
                    }
                    .tint(.primary)
                    .accessibilityLabel(localized("Закрыть", "Close"))
                }
            }
        }.tint(accent)
    }
    @ViewBuilder private var permission: some View {
        Text(localized("Показать оценку дизлайков?", "Show the dislike estimate?")).font(.title3.bold())
        Text(localized("Чтобы показать числа, Zorro отправляет ID каждого видео, которым вы с ним делитесь, независимому сервису оценок. Это не наш сервис. Он также видит ваш IP-адрес.",
                       "To show the numbers, Zorro sends the ID of each video you share with it to an independent estimate service. It is not our service. It also sees your IP address."))
            .fixedSize(horizontal: false, vertical: true)
        Text(model.declined
             ? localized("Оценка выключена, отсюда ничего не отправляется. Разрешить можно в любой момент.", "Estimates are off and nothing is sent from here. You can allow this at any time.")
             : localized("Пока вы не разрешите, ничего не отправляется. Разрешение действует и для следующих видео; отозвать его можно здесь же, в разделе «Источник и данные».", "Nothing is sent until you allow it. Your permission also covers videos you share later. You can withdraw it here, under “Source & privacy”."))
            .font(.footnote).foregroundStyle(.secondary)
        HStack(spacing: 20) {
            Link(localized("Источник данных ↗", "Data source ↗"), destination: URL(string: "https://returnyoutubedislike.com/")!)
            Link(localized("Политика приватности ↗", "Privacy policy ↗"), destination: URL(string: "https://malina.page/zorro/privacy.html")!)
        }.font(.footnote)
        // Two equal answers: same style, same size.
        HStack(spacing: 12) {
            answer(localized("Не разрешать", "Don’t allow"), false)
            answer(localized("Разрешить", "Allow"), true)
        }
    }
    private func answer(_ title: String, _ allowed: Bool) -> some View {
        Button { model.answer(allowed) } label: { Text(title).frame(maxWidth: .infinity, minHeight: 32) }.buttonStyle(.bordered)
    }
    private func metric(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.subheadline.weight(.semibold)).foregroundStyle(color)
            Text(value).font(.system(.title, design: .rounded, weight: .bold))
                .monospacedDigit().fixedSize(horizontal: true, vertical: false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

}
