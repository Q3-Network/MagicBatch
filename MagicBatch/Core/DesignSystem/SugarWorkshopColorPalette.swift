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
}

enum SugarWorkshopSemanticColor {
    static let screenBackground = SugarWorkshopColorPalette.cream
    static let headerSurface = SugarWorkshopColorPalette.cream
    static let cardSurface = SugarWorkshopColorPalette.vanilla
    static let raisedSurface = SugarWorkshopColorPalette.iceBlue
    static let primaryAction = SugarWorkshopColorPalette.blueberryBlue
    static let secondaryAction = SugarWorkshopColorPalette.peach
    static let accent = SugarWorkshopColorPalette.goldenCaramel
    static let buttonLabel = SugarWorkshopColorPalette.cream
    static let primaryText = SugarWorkshopColorPalette.blueberryBlue
    static let secondaryText = SugarWorkshopColorPalette.blueberryBlue.opacity(0.72)
    static let quietText = SugarWorkshopColorPalette.blueberryBlue.opacity(0.55)
    static let separator = SugarWorkshopColorPalette.softBlue.opacity(0.45)
    static let fieldWell = SugarWorkshopColorPalette.iceBlue
    static let tabBarSurface = SugarWorkshopColorPalette.vanilla
    static let selectedTab = SugarWorkshopColorPalette.goldenCaramel
    static let pressScrim = SugarWorkshopColorPalette.blueberryBlue.opacity(0.22)
    static let elevationShadow = SugarWorkshopColorPalette.blueberryBlue.opacity(0.18)
    static let warningSurface = SugarWorkshopColorPalette.berryPink.opacity(0.55)
    static let successSurface = SugarWorkshopColorPalette.softBlue.opacity(0.35)
    static let lockedSurface = SugarWorkshopColorPalette.iceBlue.opacity(0.55)
    static let boardCell = SugarWorkshopColorPalette.cream
    static let boardCellSelected = SugarWorkshopColorPalette.goldenCaramel
    static let obstacleSurface = SugarWorkshopColorPalette.peach.opacity(0.85)
    static let chartBar = SugarWorkshopColorPalette.blueberryBlue
    static let chartSecondary = SugarWorkshopColorPalette.peach
    static let destructive = SugarWorkshopColorPalette.berryPink
    static let chipRest = SugarWorkshopColorPalette.iceBlue
    static let chipSelected = SugarWorkshopColorPalette.goldenCaramel
}
