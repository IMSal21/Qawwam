import QawwamCore
import SwiftUI

/// "Use my location", the search field, the cities under their regions, and today's times for the chosen
/// city. Shared by onboarding's second step and the profile's city setting.
struct CityPickerView: View {
    let store: TodayStore
    @Binding var city: City?
    @State private var query = ""
    @State private var locating = false
    @State private var locationFailed = false
    @State private var locator = CityLocator()
    @FocusState private var searching: Bool

    private var words: Words { store.words }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                useMyLocation()
            } label: {
                HStack(spacing: 8) {
                    if locating { ProgressView() } else { Image(systemName: "location") }
                    Text(words.useMyLocation).font(Theme.text(15, .bold))
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(Theme.palm)
                .background(.white, in: .rect(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.palm, lineWidth: 1.5))
            }
            .disabled(locating)
            if locationFailed {
                Text(words.locationFailed).font(Theme.text(13)).foregroundStyle(Theme.missed)
            }
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted).accessibilityHidden(true)
                TextField(words.searchCity, text: $query)
                    .font(Theme.text(15))
                    .focused($searching)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .accessibilityIdentifier("city-search")
            }
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(.white, in: .rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color(hex: 0xD6D2C7)))
            cityList
            if let city, let day = store.previewDay(in: city) {
                timesCard(city, day)
            }
        }
    }

    private var cityList: some View {
        let groups = SaudiCities.grouped(SaudiCities.search(query))
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(groups, id: \.region) { group in
                    Text(words.region(group.region))
                        .font(Theme.text(12, .semibold))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 14)
                        .padding(.top, 8)
                        .padding(.bottom, 2)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(group.cities) { item in
                        cityRow(item)
                    }
                }
                if groups.isEmpty {
                    Text(words.noCityFound).font(Theme.text(14)).foregroundStyle(Theme.muted).padding(14)
                }
            }
            .padding(.vertical, 4)
        }
        .frame(maxHeight: .infinity)
        .background(.white, in: .rect(cornerRadius: 16))
    }

    private func cityRow(_ item: City) -> some View {
        let on = item == city
        return Button {
            city = item
            searching = false
        } label: {
            HStack {
                Text(words.cityName(item)).font(Theme.text(16, on ? .bold : .medium))
                Spacer()
                if on {
                    Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.palm)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(on ? Theme.onTimeSoft : .white)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func timesCard(_ city: City, _ day: PrayerDay) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(words.todaysTimes(in: city)).font(Theme.text(13)).foregroundStyle(Color(hex: 0xCFDCD6))
            HStack(spacing: 4) {
                ForEach(Prayer.allCases, id: \.self) { prayer in
                    VStack(spacing: 0) {
                        Text(words.name(of: prayer, on: DayKey(day))).font(Theme.text(12))
                            .foregroundStyle(Color(hex: 0xCFDCD6))
                        Text(words.shortTime(day.time(of: prayer))).font(Theme.text(15, .bold)).monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(.white)
        .background(Theme.ink, in: .rect(cornerRadius: 16))
    }

    private func useMyLocation() {
        locating = true
        locationFailed = false
        Task {
            let point = await locator.locate()
            locating = false
            if let point {
                city = SaudiCities.nearest(to: point)
                query = ""
            } else {
                locationFailed = true
            }
        }
    }
}
