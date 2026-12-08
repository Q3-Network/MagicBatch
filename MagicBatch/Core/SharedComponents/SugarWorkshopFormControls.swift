import SwiftUI

struct SugarWorkshopTextWell: View {
    let title: String
    @Binding var text: String
    var axis: Axis = .horizontal

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
            Text(title)
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            Group {
                if axis == .vertical {
                    TextEditor(text: $text)
                        .frame(minHeight: 96)
                        .scrollContentBackground(.hidden)
                } else {
                    TextField("", text: $text)
                        .textFieldStyle(.plain)
                }
            }
            .font(SugarWorkshopTypography.bodyReading())
            .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            .padding(SugarWorkshopSpacing.regular)
            .frame(minHeight: 48)
            .sugarWorkshopRestAffordance(fill: SugarWorkshopSemanticColor.fieldWell, radius: SugarWorkshopCornerRadius.imageWell)
            .accessibilityLabel(title)
        }
    }
}

struct SugarWorkshopQuantityStepper: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int>

    var body: some View {
        HStack {
            Text(title)
                .font(SugarWorkshopTypography.bodyReading())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Spacer()
            Button("Less") { value = max(range.lowerBound, value - 1) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            Text("\(value)")
                .font(SugarWorkshopTypography.titleCard())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .frame(minWidth: 36)
            Button("More") { value = min(range.upperBound, value + 1) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
        .padding(SugarWorkshopSpacing.regular)
        .sugarWorkshopRestAffordance(fill: SugarWorkshopSemanticColor.fieldWell, radius: SugarWorkshopCornerRadius.imageWell)
    }
}

enum SugarWorkshopCandyChipDensity {
    case regular
    case compact
}

enum SugarWorkshopCandyChipInk {
    static func wash(at index: Int) -> Color {
        let colors = [
            SugarWorkshopColorPalette.goldenCaramel,
            SugarWorkshopColorPalette.peach,
            SugarWorkshopColorPalette.berryPink,
            SugarWorkshopColorPalette.iceBlue,
            SugarWorkshopColorPalette.vanilla,
            SugarWorkshopColorPalette.softBlue
        ]
        return colors[abs(index) % colors.count]
    }

    static func pearl(at index: Int) -> Color {
        let colors = [
            SugarWorkshopColorPalette.raspberry,
            SugarWorkshopColorPalette.cocoa,
            SugarWorkshopColorPalette.blueberryBlue,
            SugarWorkshopColorPalette.raspberry,
            SugarWorkshopColorPalette.blueberryBlue,
            SugarWorkshopColorPalette.cocoa
        ]
        return colors[abs(index) % colors.count]
    }
}

struct SugarWorkshopCandyChip: View {
    let title: String
    var isSelected: Bool = false
    var wash: Color = SugarWorkshopColorPalette.goldenCaramel
    var pearl: Color = SugarWorkshopColorPalette.raspberry
    var density: SugarWorkshopCandyChipDensity = .regular
    var fillsWidth: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.sugarWorkshopCalmAnimation) private var calmAnimation

    var body: some View {
        HStack(spacing: density == .regular ? 6 : 4) {
            Circle()
                .fill(pearl)
                .frame(width: pearlSide, height: pearlSide)
                .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: isSelected ? 2 : 1))
                .overlay {
                    if isSelected {
                        Circle()
                            .fill(SugarWorkshopColorPalette.frosting)
                            .frame(width: pearlSide * 0.36, height: pearlSide * 0.36)
                    }
                }
            Text(title)
                .font(density == .regular ? SugarWorkshopTypography.labelCompact() : SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopColorPalette.cocoa)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .frame(maxWidth: fillsWidth ? .infinity : nil)
        }
        .padding(.leading, density == .regular ? 8 : 6)
        .padding(.trailing, density == .regular ? 12 : 8)
        .frame(height: density == .regular ? 40 : 26)
        .frame(maxWidth: fillsWidth ? .infinity : nil)
        .background {
            SugarWorkshopPanelShape(radius: density == .regular ? 16 : 12)
                .fill(
                    LinearGradient(
                        colors: isSelected
                            ? [wash, wash.opacity(0.72)]
                            : [SugarWorkshopColorPalette.frosting.opacity(0.94), wash.opacity(0.62)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    SugarWorkshopPanelShape(radius: density == .regular ? 16 : 12)
                        .stroke(Color.white.opacity(isSelected ? 0.9 : 0.55), lineWidth: isSelected ? 1.5 : 1)
                }
        }
        .shadow(color: SugarWorkshopColorPalette.cocoa.opacity(isSelected ? 0.2 : 0.1), radius: isSelected ? 8 : 4, y: isSelected ? 4 : 2)
        .animation(
            SugarWorkshopInterfaceMotionScale.resolved(SugarWorkshopInterfaceMotionScale.tabSelection, reduceMotion: reduceMotion, calm: calmAnimation),
            value: isSelected
        )
    }

    private var pearlSide: CGFloat {
        density == .regular ? 10 : 7
    }
}

struct SugarWorkshopChoiceChips<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    let isSelected: (Option) -> Bool
    let onSelect: (Option) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SugarWorkshopSpacing.compact) {
                Color.clear.frame(width: SugarWorkshopSpacing.comfortable)
                ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                    Button(action: { onSelect(option) }) {
                        SugarWorkshopCandyChip(
                            title: title(option),
                            isSelected: isSelected(option),
                            wash: SugarWorkshopCandyChipInk.wash(at: index),
                            pearl: SugarWorkshopCandyChipInk.pearl(at: index)
                        )
                    }
                    .buttonStyle(SugarWorkshopPrimarySectionTabPressStyle())
                    .accessibilityAddTraits(isSelected(option) ? .isSelected : [])
                }
                Color.clear.frame(width: SugarWorkshopSpacing.comfortable)
            }
            .padding(.vertical, SugarWorkshopSpacing.regular)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct SugarWorkshopSwitchControl: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        Button(action: { isOn.toggle() }) {
            HStack(alignment: .center, spacing: SugarWorkshopSpacing.regular) {
                VStack(alignment: .leading, spacing: SugarWorkshopSpacing.tiny) {
                    Text(title)
                        .font(SugarWorkshopTypography.titleCard())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    Text(detail)
                        .font(SugarWorkshopTypography.captionQuiet())
                        .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Text(isOn ? "On" : "Off")
                    .font(SugarWorkshopTypography.labelCompact())
                    .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                    .frame(width: 52, height: 32)
                    .background(
                        Capsule().fill(isOn ? SugarWorkshopSemanticColor.accent : SugarWorkshopSemanticColor.raisedSurface)
                    )
            }
            .padding(SugarWorkshopSpacing.comfortable)
            .sugarWorkshopRestAffordance()
        }
        .buttonStyle(SugarWorkshopCardPressButtonStyle())
    }
}

struct SugarWorkshopCalendarDaySelector: View {
    let title: String
    @Binding var date: Date?
    @State private var visibleMonth: Date = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: SugarWorkshopSpacing.compact) {
            Text(title)
                .font(SugarWorkshopTypography.captionQuiet())
                .foregroundStyle(SugarWorkshopSemanticColor.secondaryText)
            SugarWorkshopCalendarMonthBar(visibleMonth: $visibleMonth)
            SugarWorkshopCalendarDayGrid(visibleMonth: visibleMonth, selection: $date)
            Button("Clear date") { date = nil }
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
        .onAppear {
            if let date { visibleMonth = date }
        }
    }
}

struct SugarWorkshopCalendarMonthBar: View {
    @Binding var visibleMonth: Date

    var body: some View {
        HStack {
            Button("Earlier") { shift(-1) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
            Spacer()
            Text(SugarWorkshopCalendarMath.title(for: visibleMonth))
                .font(SugarWorkshopTypography.labelCompact())
                .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
            Spacer()
            Button("Later") { shift(1) }
                .buttonStyle(SugarWorkshopSurfacePressButtonStyle())
        }
    }

    private func shift(_ delta: Int) {
        if let next = Calendar.current.date(byAdding: .month, value: delta, to: visibleMonth) {
            visibleMonth = next
        }
    }
}

struct SugarWorkshopCalendarDayGrid: View {
    let visibleMonth: Date
    @Binding var selection: Date?

    var body: some View {
        let days = SugarWorkshopCalendarMath.days(in: visibleMonth)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
            ForEach(SugarWorkshopCalendarMath.weekdaySymbols, id: \.self) { symbol in
                Text(symbol)
                    .font(SugarWorkshopTypography.captionQuiet())
                    .foregroundStyle(SugarWorkshopSemanticColor.quietText)
                    .frame(maxWidth: .infinity)
            }
            ForEach(days) { day in
                SugarWorkshopCalendarDayCell(day: day, selection: $selection)
            }
        }
    }
}

struct SugarWorkshopCalendarDayCell: View {
    let day: SugarWorkshopCalendarDay
    @Binding var selection: Date?

    var body: some View {
        Group {
            if let date = day.date {
                Button(action: { selection = date }) {
                    Text("\(day.number)")
                        .font(SugarWorkshopTypography.labelCompact())
                        .foregroundStyle(SugarWorkshopSemanticColor.primaryText)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(
                            RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.iconContainer, style: .continuous)
                                .fill(isSelected ? SugarWorkshopSemanticColor.accent : SugarWorkshopSemanticColor.fieldWell)
                        )
                }
                .buttonStyle(SugarWorkshopPrimarySectionTabPressStyle())
            } else {
                Color.clear.frame(height: 32)
            }
        }
    }

    private var isSelected: Bool {
        guard let selection, let date = day.date else { return false }
        return Calendar.current.isDate(selection, inSameDayAs: date)
    }
}

struct SugarWorkshopCalendarDay: Identifiable {
    let id: String
    let number: Int
    let date: Date?
}

enum SugarWorkshopCalendarMath {
    static let weekdaySymbols = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

    static func title(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: date)
    }

    static func days(in month: Date) -> [SugarWorkshopCalendarDay] {
        let calendar = Calendar.current
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let dayCount = calendar.range(of: .day, in: .month, for: month)?.count else {
            return []
        }
        let weekday = calendar.component(.weekday, from: interval.start)
        var cells: [SugarWorkshopCalendarDay] = []
        for index in 0..<(weekday - 1) {
            cells.append(SugarWorkshopCalendarDay(id: "pad\(index)", number: 0, date: nil))
        }
        for day in 1...dayCount {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: interval.start) {
                cells.append(SugarWorkshopCalendarDay(id: "day\(day)", number: day, date: date))
            }
        }
        return cells
    }
}

enum SugarWorkshopDateReading {
    static func short(_ date: Date?) -> String {
        guard let date else { return "No date" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
