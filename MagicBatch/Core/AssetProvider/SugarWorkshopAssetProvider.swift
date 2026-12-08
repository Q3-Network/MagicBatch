import SwiftUI
import UIKit

enum SugarWorkshopAssetProvider {
    private static let plateCache = NSCache<NSString, UIImage>()

    static func bundledImage(named assetCatalogName: String) -> UIImage? {
        guard assetCatalogName.isEmpty == false else { return nil }
        guard let image = UIImage(named: assetCatalogName), image.size.width > 0, image.size.height > 0 else {
            return nil
        }
        return image
    }

    static func scaledPlate(named assetCatalogName: String, maxPointWidth: CGFloat) -> UIImage? {
        let cacheKey = "\(assetCatalogName):\(maxPointWidth)" as NSString
        if let cached = plateCache.object(forKey: cacheKey) { return cached }
        guard let image = bundledImage(named: assetCatalogName) else { return nil }
        let sourceWidth = image.size.width
        guard sourceWidth > maxPointWidth else { return image }
        let targetHeight = maxPointWidth * (image.size.height / sourceWidth)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: maxPointWidth, height: targetHeight), format: format)
        let scaled = renderer.image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: maxPointWidth, height: targetHeight))
        }
        plateCache.setObject(scaled, forKey: cacheKey)
        return scaled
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

struct SugarWorkshopButtonArtwork: View {
    let assetCatalogName: String
    var fallback: Color

    var body: some View {
        if let image = SugarWorkshopAssetProvider.bundledImage(named: assetCatalogName) {
            fittedCapsule(image)
        } else {
            RoundedRectangle(cornerRadius: SugarWorkshopCornerRadius.button, style: .continuous)
                .fill(fallback)
                .frame(maxWidth: .infinity)
                .frame(height: SugarWorkshopSpacing.buttonHeight)
        }
    }

    private func fittedCapsule(_ image: UIImage) -> some View {
        let width = SugarWorkshopSpacing.capsuleButtonHeight * image.size.width / max(image.size.height, 1)
        return Image(uiImage: image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: width, height: SugarWorkshopSpacing.capsuleButtonHeight)
            .frame(maxWidth: .infinity)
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

struct SugarWorkshopSceneBackground: View {
    let assetCatalogName: String
    var softensDetail = true

    var body: some View {
        GeometryReader { proxy in
            if let image = SugarWorkshopAssetProvider.bundledImage(named: assetCatalogName), assetCatalogName.isEmpty == false {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .scaleEffect(softensDetail ? 1.06 : 1)
                    .blur(radius: softensDetail ? 8 : 0)
                    .clipped()
            } else {
                SugarWorkshopSemanticColor.screenBackground
            }
        }
        .ignoresSafeArea()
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
