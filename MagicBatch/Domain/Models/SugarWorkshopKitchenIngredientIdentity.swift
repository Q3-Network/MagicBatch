import Foundation

enum SugarWorkshopIngredientCategory: String, Codable, CaseIterable {
    case fruit
    case sweet
    case pantryAddition

    var title: String {
        switch self {
        case .fruit: return "Fruit"
        case .sweet: return "Sweets"
        case .pantryAddition: return "Pantry"
        }
    }
}

enum SugarWorkshopKitchenIngredientIdentity: String, Codable, CaseIterable, Identifiable {
    case strawberry
    case cherry
    case blueberry
    case raspberry
    case grapes
    case lemon
    case orange
    case peach
    case pineapple
    case kiwi
    case candy
    case lollipop
    case chocolate
    case marshmallow
    case caramel
    case cookie
    case cream
    case honey
    case vanilla
    case mint
    case coconut
    case nuts

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .strawberry: return "Strawberry"
        case .cherry: return "Cherry"
        case .blueberry: return "Blueberry"
        case .raspberry: return "Raspberry"
        case .grapes: return "Grapes"
        case .lemon: return "Lemon"
        case .orange: return "Orange"
        case .peach: return "Peach"
        case .pineapple: return "Pineapple"
        case .kiwi: return "Kiwi"
        case .candy: return "Candy"
        case .lollipop: return "Lollipop"
        case .chocolate: return "Chocolate"
        case .marshmallow: return "Marshmallow"
        case .caramel: return "Caramel"
        case .cookie: return "Cookie"
        case .cream: return "Cream"
        case .honey: return "Honey"
        case .vanilla: return "Vanilla"
        case .mint: return "Mint"
        case .coconut: return "Coconut"
        case .nuts: return "Nuts"
        }
    }

    var emojiFallback: String {
        switch self {
        case .strawberry: return "🍓"
        case .cherry: return "🍒"
        case .blueberry: return "🫐"
        case .raspberry: return "🍓"
        case .grapes: return "🍇"
        case .lemon: return "🍋"
        case .orange: return "🍊"
        case .peach: return "🍑"
        case .pineapple: return "🍍"
        case .kiwi: return "🥝"
        case .candy: return "🍬"
        case .lollipop: return "🍭"
        case .chocolate: return "🍫"
        case .marshmallow: return "☁️"
        case .caramel: return "🍮"
        case .cookie: return "🍪"
        case .cream: return "🥛"
        case .honey: return "🍯"
        case .vanilla: return "🌼"
        case .mint: return "🍃"
        case .coconut: return "🥥"
        case .nuts: return "🥜"
        }
    }

    var shortCode: String {
        switch self {
        case .strawberry: return "ST"
        case .cherry: return "CH"
        case .blueberry: return "BL"
        case .raspberry: return "RA"
        case .grapes: return "GR"
        case .lemon: return "LE"
        case .orange: return "OR"
        case .peach: return "PE"
        case .pineapple: return "PI"
        case .kiwi: return "KI"
        case .candy: return "CA"
        case .lollipop: return "LO"
        case .chocolate: return "CO"
        case .marshmallow: return "MA"
        case .caramel: return "CR"
        case .cookie: return "CK"
        case .cream: return "CM"
        case .honey: return "HO"
        case .vanilla: return "VA"
        case .mint: return "MI"
        case .coconut: return "CC"
        case .nuts: return "NU"
        }
    }

    var assetCatalogName: String {
        switch self {
        case .strawberry: return "Strawberry"
        case .cherry: return "Cherry"
        case .blueberry: return "Blueberry"
        case .grapes: return "Grapes"
        case .lemon: return "Lemon"
        case .orange: return "Orange"
        case .candy: return "Candy"
        case .lollipop: return "Lollipop"
        case .chocolate: return "Chocolate"
        case .marshmallow: return "Marshmallow"
        case .raspberry, .peach, .pineapple, .kiwi, .caramel, .cookie, .cream, .honey, .vanilla, .mint, .coconut, .nuts:
            return "SugarWorkshopIngredient\(displayName)"
        }
    }

    var category: SugarWorkshopIngredientCategory {
        switch self {
        case .strawberry, .cherry, .blueberry, .raspberry, .grapes, .lemon, .orange, .peach, .pineapple, .kiwi:
            return .fruit
        case .candy, .lollipop, .chocolate, .marshmallow, .caramel, .cookie:
            return .sweet
        case .cream, .honey, .vanilla, .mint, .coconut, .nuts:
            return .pantryAddition
        }
    }

    var collectionPoints: Int {
        switch category {
        case .fruit: return 15
        case .sweet: return 20
        case .pantryAddition: return 25
        }
    }
}

enum SugarWorkshopFictionalDessertCategory: String, Codable, CaseIterable, Identifiable {
    case fruitDesserts
    case cakes
    case cupcakes
    case iceCream
    case chocolateDesserts
    case cookies
    case candy
    case berryDesserts

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fruitDesserts: return "Fruit Desserts"
        case .cakes: return "Cakes"
        case .cupcakes: return "Cupcakes"
        case .iceCream: return "Ice Cream"
        case .chocolateDesserts: return "Chocolate Desserts"
        case .cookies: return "Cookies"
        case .candy: return "Candy"
        case .berryDesserts: return "Berry Desserts"
        }
    }

    var emojiFallback: String {
        switch self {
        case .fruitDesserts: return "🍓"
        case .cakes: return "🍰"
        case .cupcakes: return "🧁"
        case .iceCream: return "🍦"
        case .chocolateDesserts: return "🍫"
        case .cookies: return "🍪"
        case .candy: return "🍬"
        case .berryDesserts: return "🫐"
        }
    }

    var assetCatalogName: String { "SugarWorkshopDessert\(rawValue.prefix(1).uppercased() + rawValue.dropFirst())" }

    var formName: String {
        switch self {
        case .fruitDesserts: return "Tart"
        case .cakes: return "Cake"
        case .cupcakes: return "Cupcake"
        case .iceCream: return "Scoop"
        case .chocolateDesserts: return "Truffle"
        case .cookies: return "Biscuit"
        case .candy: return "Sweet"
        case .berryDesserts: return "Crumble"
        }
    }
}
