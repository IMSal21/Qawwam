import FalahCore
import SwiftUI

/// The profile screen from the mockup: level, streaks, next bonus, this week, badges, and the city setting.
struct ProfileView: View {
    let store: TodayStore
    @State private var pickingCity = false
    @State private var showingAccount = false
    @State private var showingFajrAlarm = false

    private static let gold = Color(hex: 0xF2C766)
    private static let paleOnDark = Color(hex: 0xCFDCD6)

    var body: some View {
        NavigationStack {
            content
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(isPresented: $showingAccount) { AccountView(store: store) }
                .navigationDestination(isPresented: $showingFajrAlarm) { FajrAlarmView(store: store) }
        }
    }

    private var content: some View {
        let state = store.profileState
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(state.title).font(Theme.heading(30)).accessibilityAddTraits(.isHeader)
                    .padding(.top, 8).padding(.horizontal, 4)
                if store.canSignIn { account(store.accountState) }
                levelCard(state.level)
                streaks(state)
                if let bonus = state.nextBonus {
                    HStack {
                        Text(bonus.text).font(Theme.text(14))
                        Spacer()
                        Text(bonus.points).font(Theme.text(14, .bold)).foregroundStyle(Theme.goldText)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.goldSoft, in: .rect(cornerRadius: 14))
                    .accessibilityElement(children: .combine)
                }
                week(state)
                badges(state)
                settings(state)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .sheet(isPresented: $pickingCity) {
            CitySheet(store: store)
        }
    }

    @ViewBuilder
    private func account(_ account: AccountState) -> some View {
        if let card = account.saveCard {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(card.title).font(Theme.text(17, .bold))
                    Text(card.body).font(Theme.text(14)).foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                SignInButtons(words: store.words) { method in
                    Task { await store.signInFromButton(with: method) }
                }
            }
            .padding(16)
            .background(Theme.goldSoft, in: .rect(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color(hex: 0xE8D3A6), lineWidth: 1))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("save-card")
        } else if let signedIn = account.signedIn {
            Button {
                showingAccount = true
            } label: {
                HStack(spacing: 12) {
                    AccountAvatar(initial: signedIn.initial)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(signedIn.name).font(Theme.text(16, .bold))
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.icloud").foregroundStyle(Theme.palm)
                            Text(signedIn.status)
                        }
                        .font(Theme.text(13))
                        .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
                .padding(12)
                .background(.white, in: .rect(cornerRadius: 16))
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("account-row")
        }
    }

    private func levelCard(_ level: ProfileState.LevelCard) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(level.levelText).font(Theme.heading(28))
                Spacer()
                Text(level.pointsText).font(Theme.text(15, .semibold)).foregroundStyle(Self.gold).monospacedDigit()
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.18))
                    Capsule().fill(Self.gold).frame(width: proxy.size.width * level.progress)
                }
            }
            .frame(height: 10)
            .accessibilityElement()
            .accessibilityLabel(level.progressLabel)
            .accessibilityValue("\(Int((level.progress * 100).rounded()))%")
            Text(level.toNextText).font(Theme.text(13)).foregroundStyle(Self.paleOnDark)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .foregroundStyle(.white)
        .background(Theme.ink, in: .rect(cornerRadius: 20))
    }

    private func streaks(_ state: ProfileState) -> some View {
        HStack(spacing: 8) {
            streakCard(
                icon: "flame", tint: Theme.gold, title: state.streakTitle, value: state.streakText,
                best: state.bestStreakText)
            // The Fajr streak opens the Fajr alarm; the alarm icon shows it does.
            Button {
                showingFajrAlarm = true
            } label: {
                streakCard(
                    icon: "sunrise", tint: Theme.palm, title: state.fajrStreakTitle, value: state.fajrStreakText,
                    best: state.bestFajrStreakText
                )
                .overlay(alignment: .topTrailing) {
                    Image(systemName: store.fajrAlarm.settings.isOn ? "alarm.fill" : "alarm")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.palm)
                        .padding(12)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(store.words.fajrAlarmTitle)
            .accessibilityIdentifier("fajr-streak-card")
        }
    }

    private func streakCard(icon: String, tint: Color, title: String, value: String, best: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(tint).font(.system(size: 14, weight: .semibold))
                Text(title).lineLimit(1).minimumScaleFactor(0.8)
            }
            .font(Theme.text(13))
            .foregroundStyle(Theme.muted)
            Text(value).font(Theme.heading(26))
            Text(best).font(Theme.text(12)).foregroundStyle(Theme.muted)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private func week(_ state: ProfileState) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(state.weekTitle).font(Theme.text(16, .bold)).accessibilityAddTraits(.isHeader)
                Spacer()
                Text(state.weekRange).font(Theme.text(12)).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 4) {
                ForEach(state.week) { day in
                    VStack(spacing: 4) {
                        VStack(spacing: 3) {
                            ForEach(Array(day.bars.enumerated()), id: \.offset) { _, bar in
                                RoundedRectangle(cornerRadius: 4).fill(Self.color(bar)).frame(width: 18, height: 7)
                            }
                        }
                        Text(day.name)
                            .font(Theme.text(12, day.isToday ? .bold : .regular))
                            .foregroundStyle(day.isToday ? Theme.ink : Theme.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(day.spokenText)
                }
            }
            HStack(spacing: 12) {
                ForEach(state.legend, id: \.text) { item in
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3).fill(Self.color(item.segment)).frame(width: 10, height: 6)
                        Text(item.text)
                    }
                }
            }
            .font(Theme.text(11))
            .foregroundStyle(Theme.muted)
            .accessibilityHidden(true)
        }
        .padding(14)
        .background(.white, in: .rect(cornerRadius: 16))
    }

    private func badges(_ state: ProfileState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(state.badgesTitle).font(Theme.text(16, .bold)).padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            HStack(alignment: .top, spacing: 6) {
                ForEach(state.badges) { badge in
                    VStack(spacing: 4) {
                        Text(badge.daysText)
                            .font(Theme.heading(20))
                            .foregroundStyle(badge.isEarned ? Theme.goldText : Theme.muted)
                            .frame(width: 56, height: 56)
                            .background(badge.isEarned ? Theme.goldSoft : Theme.upcomingSoft, in: .circle)
                            .overlay(
                                Circle().strokeBorder(
                                    badge.isEarned ? Color(hex: 0xB8832A) : Color(hex: 0xD6D2C7), lineWidth: 2))
                        Text(badge.buildingName)
                            .font(Theme.text(11))
                            .foregroundStyle(badge.isEarned ? Theme.ink : Theme.muted)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(badge.spokenText)
                }
            }
        }
    }

    private func settings(_ state: ProfileState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(state.settingsTitle).font(Theme.text(16, .bold)).padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            fajrAlarmRow
            Button {
                pickingCity = true
            } label: {
                HStack {
                    Text(state.cityTitle).font(Theme.text(15, .semibold))
                    Spacer()
                    Text(state.cityText).font(Theme.text(15)).foregroundStyle(Theme.muted)
                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(.white, in: .rect(cornerRadius: 14))
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("city-row")
            languageRow
            linkRow(store.words.privacyPolicy, to: AppLinks.privacy, id: "privacy-row")
            linkRow(store.words.support, to: AppLinks.support, id: "support-row")
        }
        .padding(.top, 4)
    }

    /// المنبّه والأذان, first in the settings, with the Fajr alarm's time or "مطفأ" beside it.
    private var fajrAlarmRow: some View {
        let settings = store.fajrAlarm.settings
        return Button {
            showingFajrAlarm = true
        } label: {
            HStack {
                Image(systemName: "alarm").foregroundStyle(Theme.palm).font(.system(size: 15, weight: .semibold))
                Text(store.words.alarmAndAdhanTitle).font(Theme.text(15, .semibold))
                Spacer()
                Text(settings.isOn ? store.words.fajrAlarmChoice(settings.minutesBefore) : store.words.fajrAlarmOff)
                    .font(Theme.text(15)).foregroundStyle(Theme.muted)
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(.white, in: .rect(cornerRadius: 14))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("fajr-alarm-row")
    }

    /// اللغة, with العربية and English side by side. Tapping one switches the whole app at once.
    private var languageRow: some View {
        HStack(spacing: 12) {
            Text(store.words.languageRow).font(Theme.text(15, .semibold))
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                ForEach(AppLanguage.allCases, id: \.self) { language in
                    let on = store.words.language == language
                    Button {
                        store.setLanguage(language)
                    } label: {
                        Text(language.nativeName)
                            .font(Theme.text(14, on ? .bold : .medium))
                            .foregroundStyle(on ? .white : Theme.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 34)
                            .background(on ? Theme.palm : .clear, in: .rect(cornerRadius: 10))
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(store.words.languageRow): \(language.nativeName)")
                    .accessibilityIdentifier("language-\(language.rawValue)")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(3)
            .background(Theme.ground, in: .rect(cornerRadius: 12))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 48)
        .background(.white, in: .rect(cornerRadius: 14))
    }

    /// A settings row that opens a web page in Safari.
    private func linkRow(_ title: String, to url: URL, id: String) -> some View {
        Link(destination: url) {
            HStack {
                Text(title).font(Theme.text(15, .semibold))
                Spacer()
                Image(systemName: "arrow.up.forward").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(.white, in: .rect(cornerRadius: 14))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    static func color(_ segment: RingSegment) -> Color {
        switch segment {
        case .onTime: Theme.palm
        case .late: Theme.lateRing
        case .missed: Theme.missed
        case .due: Theme.dueRing
        case .upcoming: Theme.line
        }
    }
}

/// The city list from onboarding, in a sheet. Picking a city saves it and closes the sheet.
private struct CitySheet: View {
    let store: TodayStore
    @State private var city: City?
    @Environment(\.dismiss) private var dismiss

    init(store: TodayStore) {
        self.store = store
        _city = State(initialValue: store.city)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.words.cityTitle).font(Theme.heading(28)).accessibilityAddTraits(.isHeader)
                Text(store.words.citySubtitle).font(Theme.text(15)).foregroundStyle(Theme.muted)
            }
            CityPickerView(store: store, city: $city)
        }
        .padding(20)
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .onChange(of: city) { _, picked in
            guard let picked, picked != store.city else { return }
            store.changeCity(picked)
            dismiss()
        }
    }
}
