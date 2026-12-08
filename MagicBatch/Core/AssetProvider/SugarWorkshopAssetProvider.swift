import SwiftUI
import UIKit

enum SugarWorkshopAssetProvider {
    static func bundledImage(named assetCatalogName: String) -> UIImage? {
        guard assetCatalogName.isEmpty == false else { return nil }
        guard let image = UIImage(named: assetCatalogName), image.size.width > 0, image.size.height > 0 else {
            return nil
        }
        return image
    }

    static func ingredientSlot(
        _ kind: SugarWorkshopIngredientKind,
        width: CGFloat,
        height: CGFloat,
        isSelected: Bool = false,
        isEnabled: Bool = true
    ) -> SugarWorkshopAssetSlot {
        SugarWorkshopAssetSlot(
            assetCatalogName: kind.assetCatalogName,
            emojiFallback: kind.emojiFallback,
            width: width,
            height: height,
            isSelected: isSelected,
            isEnabled: isEnabled
        )
    }
}

struct SugarWorkshopAssetSlot: View {
    let assetCatalogName: String
    let emojiFallback: String
    let width: CGFloat
    let height: CGFloat
    var contentMode: ContentMode = .fit
    var isSelected: Bool = false
    var isEnabled: Bool = true

    var body: some View {
        slotContent
            .frame(width: width, height: height)
            .scaleEffect(isSelected ? 1.08 : 1)
            .opacity(isEnabled ? 1 : 0.38)
            .accessibilityHidden(emojiFallback.isEmpty)
    }

    @ViewBuilder
    private var slotContent: some View {
        if let image = SugarWorkshopAssetProvider.bundledImage(named: assetCatalogName) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else if emojiFallback.isEmpty {
            Color.clear
        } else {
            Text(emojiFallback)
                .font(.system(size: min(width, height) * 0.68))
                .minimumScaleFactor(0.4)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
