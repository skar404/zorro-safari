import SwiftUI

@main
struct ZorroApp: App {
    var body: some Scene { WindowGroup { SetupView() } }
}

private struct SetupView: View {
    private var ru: Bool { Locale.preferredLanguages.first?.hasPrefix("ru") == true }
    private func text(_ russian: String, _ english: String) -> String { ru ? russian : english }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 12) {
                    Image("Fox").resizable().frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .accessibilityHidden(true)
                    Text("Zorro").font(.title2.bold())
                }
                Text(text("Дизлайки снова видны", "See dislikes again"))
                    .font(.largeTitle.bold())
                VStack(alignment: .leading, spacing: 22) {
                    feature("square.and.arrow.up", text("Поделиться видео", "Share a video"),
                            text("В Safari или приложении с видео: Поделиться → Ещё → Zorro.", "In Safari or a video app: Share → More → Zorro."))
                    Divider()
                    feature("safari", text("Прямо в Safari", "Right in Safari"),
                            text("Включите расширение — оценка появится в кнопке дизлайка.", "Enable the extension to see the estimate in the dislike button."))
                    DisclosureGroup(text("Как включить", "Set up Safari")) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(text("1. Настройки → Приложения → Safari → Расширения. На iOS 16–17: Настройки → Safari.", "1. Settings → Apps → Safari → Extensions. On iOS 16–17: Settings → Safari."))
                            Text(text("2. Включите Zorro и разрешите доступ к сайтам, которые покажет Safari.", "2. Enable Zorro and allow access to the websites Safari lists."))
                            Text(text("3. Откройте видео в Safari, нажмите «Включить оценки» под кнопками и разрешите показ.", "3. Open a video in Safari, tap “Turn on estimates” below the buttons, then Allow."))
                        }.font(.subheadline).foregroundStyle(.secondary).padding(.top, 12)
                    }
                }.padding(22).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
                Text(text("≈ — оценка независимого открытого сервиса, не официальные данные. Чтобы её получить, Zorro отправляет этому сервису ID видео, сервис видит ваш IP-адрес. Сначала Zorro спросит разрешение.", "≈ is an estimate from an independent open service, not an official count. To get it, Zorro sends the video ID to that service, which also sees your IP address. Zorro asks for your permission first."))
                    .font(.footnote).foregroundStyle(.secondary)
                DisclosureGroup(text("Голоса и приватность", "Votes & privacy")) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(text("Ваши голоса не отправляются, пока вы сами не включите это в настройках расширения Safari. Через «Поделиться» голоса не отправляются никогда.", "Your votes are not sent unless you turn this on in the Safari extension settings. Sharing a link never submits a vote."))
                        Text(text("После вашего разрешения для статистики отправляется ID видео. Если включить отправку голосов — также голос, случайный ID установки и данные проверки. Без cookies и referrer. Сервис видит IP-адрес. Отозвать разрешение можно в настройках расширения Safari и в окне Zorro в меню «Поделиться».", "With your permission, statistics share the video ID. If you turn on vote submission, your vote, a random installation ID and challenge data are shared too. No cookies or referrer. The service sees your IP address. You can withdraw permission in the Safari extension settings and in the Zorro share sheet."))
                        Link(text("Источник данных ↗", "Data source ↗"), destination: URL(string: "https://returnyoutubedislike.com/")!)
                        Link(text("Политика приватности ↗", "Privacy policy ↗"), destination: BuildIdentity.privacyPolicy)
                    }.font(.footnote).foregroundStyle(.secondary).padding(.top, 12)
                }.font(.subheadline)
                VStack(alignment: .leading, spacing: 14) {
                    if let url = feedbackURL {
                        Link(destination: url) {
                            HStack {
                                Text(text("Отправить отзыв", "Send feedback"))
                                Spacer()
                                Image(systemName: "envelope")
                            }.padding(20)
                        }
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                    }
                    HStack {
                        Text(appVersion)
                        if let identity = BuildIdentity(info: Bundle.main.infoDictionary ?? [:]) {
                            Text(identity.label)
                        }
                        Spacer()
                        Link("malina.page/zorro ↗", destination: BuildIdentity.website)
                    }.font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4)
                }
            }.padding(24).frame(maxWidth: 580).frame(maxWidth: .infinity)
        }.background(Color(uiColor: .systemGroupedBackground)).tint(.accentColor)
    }
    private var appVersion: String {
        let info = Bundle.main.infoDictionary ?? [:]
        return "v\(info["CFBundleShortVersionString"] as? String ?? "—") (\(info["CFBundleVersion"] as? String ?? "—"))"
    }
    private var feedbackURL: URL? {
        var url = URLComponents()
        url.scheme = "mailto"
        url.path = "denis@malina.page"
        url.queryItems = [
            URLQueryItem(name: "subject", value: "Zorro — " + text("Отзыв", "Feedback")),
            URLQueryItem(name: "body", value: "\n\nZorro \(appVersion) · iOS/iPadOS")
        ]
        return url.url
    }
    private func feature(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundStyle(Color.accentColor).frame(width: 28)
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
