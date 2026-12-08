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

    static func scaledPlate(named assetCatalogName: String, maxPointWidth: CGFloat) -> UIImage? {
        guard let image = bundledImage(named: assetCatalogName) else { return nil }
        let sourceWidth = image.size.width
        guard sourceWidth > maxPointWidth else { return image }
        let targetHeight = maxPointWidth * (image.size.height / sourceWidth)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: maxPointWidth, height: targetHeight), format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: maxPointWidth, height: targetHeight))
        }
    }

    static func ingredientSlot(
        _ kind: SugarWorkshopKitchenIngredientIdentity,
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

struct SugarWorkshopCatalogPlate: View {
    let assetCatalogName: String
    var fallback: Color
    var topFraction: CGFloat = 0.32
    var bottomFraction: CGFloat = 0.28
    var sideFraction: CGFloat = 0.18

    var body: some View {
        if let image = SugarWorkshopAssetProvider.scaledPlate(named: assetCatalogName, maxPointWidth: 340) {
            Image(uiImage: image)
                .resizable(
                    capInsets: EdgeInsets(
                        top: image.size.height * topFraction,
                        leading: image.size.width * sideFraction,
                        bottom: image.size.height * bottomFraction,
                        trailing: image.size.width * sideFraction
                    ),
                    resizingMode: .stretch
                )
        } else {
            RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.button, style: .continuous)
                .fill(fallback)
        }
    }
}

struct SugarWorkshopFittedCatalogImage: View {
    let assetCatalogName: String
    var height: CGFloat
    var contentMode: ContentMode = .fit
    var emojiFallback: String = ""

    var body: some View {
        if let image = SugarWorkshopAssetProvider.bundledImage(named: assetCatalogName) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .clipped()
        } else if emojiFallback.isEmpty == false {
            Text(emojiFallback)
                .font(.system(size: min(height * 0.62, 64)))
                .frame(maxWidth: .infinity)
                .frame(height: height)
        }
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
