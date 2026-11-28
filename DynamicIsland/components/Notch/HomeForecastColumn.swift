/*
 * Atoll (DynamicIsland)
 * Copyright (C) 2024-2026 Atoll Contributors
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

import SwiftUI

/// Home's third column: the next hours and the sun.
///
/// Both come with the first column's weather (``LockScreenWeatherManager``'s
/// `homeForecast`), which that column fetches. The slots and the daylight bar
/// follow the clock from what is cached, a minute at a time.
struct HomeForecastColumn: View {
    @ObservedObject private var weatherManager = LockScreenWeatherManager.shared

    /// "Now" and the four slots after it.
    private let slotCount = 5
    private let hoursHeight: CGFloat = 62

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            content(at: timeline.date)
        }
    }

    private func content(at now: Date) -> some View {
        let forecast = weatherManager.homeForecast
        let hours = forecast?.upcomingHours(from: now, count: slotCount) ?? []
        let daylight = forecast?.daylight(at: now)

        return VStack(alignment: .leading, spacing: 0) {
            Text("Next hours")
                .textCase(.uppercase)
                .font(.system(size: 9.5, weight: .bold))
                .tracking(0.4)
                .foregroundStyle(HomePalette.secondary)
                .lineLimit(1)
                .padding(.bottom, 6)

            Group {
                if hours.isEmpty {
                    // No location, no network, or a provider with no hourly
                    // forecast: a quiet line in the same room.
                    Text("No forecast")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(HomePalette.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    hoursRow(hours)
                }
            }
            .frame(height: hoursHeight)

            Spacer(minLength: 4)

            if let daylight {
                sun(daylight, at: now)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: - Next hours

    private func hoursRow(_ hours: [HomeForecastHour]) -> some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(0..<slotCount, id: \.self) { index in
                Group {
                    if index < hours.count {
                        slot(hours[index], isNow: index == 0)
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func slot(_ hour: HomeForecastHour, isNow: Bool) -> some View {
        // "Now" is the weather the first column shows, so the two agree; the
        // rain chance is the current slot's.
        let current = isNow ? weatherManager.homeWeather : nil
        let symbolName = current?.symbolName ?? hour.symbolName
        let temperature = current?.temperature ?? hour.temperatureText

        return VStack(spacing: 3) {
            Group {
                if isNow {
                    Text("Now")
                } else {
                    Text(hour.start, format: .dateTime.hour())
                }
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(HomePalette.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)

            Image(systemName: symbolName)
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 15))
                .frame(height: 18)

            Text(verbatim: temperature)
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)

            Group {
                if let chance = hour.precipitationChance, chance > HomeForecast.precipitationChanceThreshold {
                    Text(verbatim: "\(chance)%")
                } else {
                    Text(verbatim: " ")
                }
            }
            .font(.system(size: 9.5, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(HomePalette.eventDot)
            .lineLimit(1)
        }
    }

    // MARK: - Sun

    private func sun(_ daylight: HomeDaylight, at now: Date) -> some View {
        let isDay = daylight.phase == .day
        let remaining = HomeDaylight.durationText(daylight.remaining(at: now))

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                sunTime("sunrise.fill", daylight.sunrise)
                Spacer(minLength: 6)
                sunTime("sunset.fill", daylight.sunset)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(HomePalette.track)
                    Capsule().fill(isDay ? HomePalette.daylight : HomePalette.night)
                        .frame(width: geometry.size.width * daylight.fraction(at: now))
                }
            }
            .frame(height: 4)
            .padding(.top, 6)

            HStack(spacing: 0) {
                Text(isDay ? "Daylight" : "Night")
                Spacer(minLength: 6)
                if isDay {
                    Text("\(remaining) remaining")
                } else {
                    Text("Sunrise in \(remaining)")
                }
            }
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(HomePalette.secondary)
            .monospacedDigit()
            .lineLimit(1)
            .padding(.top, 3)
        }
    }

    /// "☀︎↑ 05:12" in the locale's time format, "--:--" when the sun does not
    /// set that day.
    private func sunTime(_ symbol: String, _ date: Date?) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 10))
            Group {
                if let date {
                    Text(date, format: .dateTime.hour().minute())
                } else {
                    Text(verbatim: "--:--")
                }
            }
            .font(.system(size: 10.5, weight: .semibold))
            .monospacedDigit()
            .foregroundStyle(.white)
        }
        .lineLimit(1)
    }
}

extension HomePalette {
    /// The daylight bar: the system orange on dark.
    static let daylight = Color(red: 1, green: 159 / 255, blue: 10 / 255)
    /// The night bar: the system indigo on dark.
    static let night = Color(red: 94 / 255, green: 92 / 255, blue: 230 / 255)
}
