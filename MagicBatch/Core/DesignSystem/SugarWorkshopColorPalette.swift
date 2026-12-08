import SwiftUI

enum SugarWorkshopColorPalette {
    static let goldenCaramel = Color(red: 229.0 / 255.0, green: 180.0 / 255.0, blue: 94.0 / 255.0)
    static let vanilla = Color(red: 243.0 / 255.0, green: 207.0 / 255.0, blue: 145.0 / 255.0)
    static let peach = Color(red: 233.0 / 255.0, green: 155.0 / 255.0, blue: 121.0 / 255.0)
    static let berryPink = Color(red: 239.0 / 255.0, green: 174.0 / 255.0, blue: 175.0 / 255.0)
    static let blueberryBlue = Color(red: 83.0 / 255.0, green: 111.0 / 255.0, blue: 196.0 / 255.0)
    static let softBlue = Color(red: 130.0 / 255.0, green: 157.0 / 255.0, blue: 232.0 / 255.0)
    static let iceBlue = Color(red: 182.0 / 255.0, green: 205.0 / 255.0, blue: 249.0 / 255.0)
    static let cream = Color(red: 255.0 / 255.0, green: 244.0 / 255.0, blue: 220.0 / 255.0)
    static let cocoa = Color(red: 74.0 / 255.0, green: 36.0 / 255.0, blue: 28.0 / 255.0)
    static let frosting = Color(red: 255.0 / 255.0, green: 252.0 / 255.0, blue: 248.0 / 255.0)
    static let raspberry = Color(red: 184.0 / 255.0, green: 58.0 / 255.0, blue: 86.0 / 255.0)
}

enum SugarWorkshopSemanticColor {
    static let screenBackground = SugarWorkshopColorPalette.cocoa
    static let headerSurface = SugarWorkshopColorPalette.frosting
    static let cardSurface = SugarWorkshopColorPalette.frosting.opacity(0.94)
    static let raisedSurface = SugarWorkshopColorPalette.frosting
    static let primaryAction = SugarWorkshopColorPalette.raspberry
    static let secondaryAction = SugarWorkshopColorPalette.goldenCaramel
    static let accent = SugarWorkshopColorPalette.goldenCaramel
    static let buttonLabel = SugarWorkshopColorPalette.frosting
    static let primaryText = SugarWorkshopColorPalette.cocoa
    static let secondaryText = SugarWorkshopColorPalette.cocoa.opacity(0.72)
    static let quietText = SugarWorkshopColorPalette.cocoa.opacity(0.5)
    static let separator = SugarWorkshopColorPalette.cocoa.opacity(0.12)
    static let fieldWell = SugarWorkshopColorPalette.frosting
    static let tabBarSurface = SugarWorkshopColorPalette.cocoa
    static let selectedTab = SugarWorkshopColorPalette.goldenCaramel
    static let pressScrim = SugarWorkshopColorPalette.cocoa.opacity(0.16)
    static let elevationShadow = SugarWorkshopColorPalette.cocoa.opacity(0.22)
    static let warningSurface = SugarWorkshopColorPalette.berryPink
    static let successSurface = SugarWorkshopColorPalette.peach.opacity(0.55)
    static let lockedSurface = SugarWorkshopColorPalette.frosting.opacity(0.62)
    static let boardCell = SugarWorkshopColorPalette.frosting
    static let boardCellSelected = SugarWorkshopColorPalette.goldenCaramel
    static let obstacleSurface = SugarWorkshopColorPalette.peach.opacity(0.85)
    static let chartBar = SugarWorkshopColorPalette.raspberry
    static let chartSecondary = SugarWorkshopColorPalette.goldenCaramel
    static let destructive = SugarWorkshopColorPalette.raspberry
    static let chipRest = SugarWorkshopColorPalette.frosting
    static let chipSelected = SugarWorkshopColorPalette.goldenCaramel
}
