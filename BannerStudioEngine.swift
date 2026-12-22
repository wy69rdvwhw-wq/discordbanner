import UIKit
import CoreGraphics
import PhotosUI

@objc public class BannerStudioEngine: NSObject {

    @objc public static var pendingAutoInjectBanner: UIImage? = nil

    @objc public static func sampleRenderedProfileColors(from window: UIWindow, bannerBottomY: CGFloat) -> [UIColor] {
        let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
        let snapshot = renderer.image { ctx in
            window.layer.render(in: ctx.cgContext)
        }

        let sampleX = window.bounds.width * 0.78
        let topSeamColor = pixelColor(in: snapshot, at: CGPoint(x: sampleX, y: bannerBottomY + 4))
        let lowerBodyColor = pixelColor(in: snapshot, at: CGPoint(x: sampleX, y: bannerBottomY + 36))

        return [topSeamColor, lowerBodyColor]
    }

    private static func pixelColor(in image: UIImage, at point: CGPoint) -> UIColor {
        guard let cgImage = image.cgImage else {
            return UIColor(red: 0.08, green: 0.08, blue: 0.14, alpha: 1.0)
        }
        let scale = image.scale
        let x = min(max(Int(point.x * scale), 0), cgImage.width - 1)
        let y = min(max(Int(point.y * scale), 0), cgImage.height - 1)

        var pixel: [UInt8] = [0, 0, 0, 0]
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let context = CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return .black }

        context.draw(cgImage, in: CGRect(x: -x, y: -y, width: cgImage.width, height: cgImage.height))
        return UIColor(
            red: CGFloat(pixel[0]) / 255.0,
            green: CGFloat(pixel[1]) / 255.0,
            blue: CGFloat(pixel[2]) / 255.0,
            alpha: 1.0
        )
    }

    @objc public static func renderSeamlessBanner(
        baseImage: UIImage,
        seamColor: UIColor,
        fadeStartRatio: CGFloat,
        shadowDepth: CGFloat,
        maskStyle: Int
    ) -> UIImage {
        let targetSize = CGSize(width: 960, height: 384)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.preferredRange = .standard

        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        return renderer.image { ctx in
            let cg = ctx.cgContext

            let aspect = max(targetSize.width / baseImage.size.width, targetSize.height / baseImage.size.height)
            let drawW = baseImage.size.width * aspect
            let drawH = baseImage.size.height * aspect
            let drawRect = CGRect(
                x: (targetSize.width - drawW) / 2.0,
                y: (targetSize.height - drawH) / 2.0,
                width: drawW,
                height: drawH
            )
            baseImage.draw(in: drawRect)

            let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            seamColor.getRed(&r, green: &g, blue: &b, alpha: &a)

            let startY = targetSize.height * min(max(fadeStartRatio, 0.05), 0.88)
            let solidLockY = targetSize.height * 0.92

            if shadowDepth > 0.01 {
                cg.saveGState()
                cg.setBlendMode(.multiply)
                let shadowColors = [
                    UIColor.white.cgColor,
                    UIColor(
                        red: 1 - (1 - r) * shadowDepth * 0.85,
                        green: 1 - (1 - g) * shadowDepth * 0.85,
                        blue: 1 - (1 - b) * shadowDepth * 0.85,
                        alpha: 1.0
                    ).cgColor
                ] as CFArray
                if let shadowGrad = CGGradient(colorsSpace: srgb, colors: shadowColors, locations: [0.0, 1.0]) {
                    cg.drawLinearGradient(
                        shadowGrad,
                        start: CGPoint(x: 0, y: max(0, startY - 45)),
                        end: CGPoint(x: 0, y: solidLockY),
                        options: [.drawsAfterEndLocation]
                    )
                }
                cg.restoreGState()
            }

            var colors: [CGColor] = []
            var locations: [CGFloat] = []
            let steps = 16
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let easedAlpha = t * t * (3.0 - 2.0 * t)
                colors.append(UIColor(red: r, green: g, blue: b, alpha: easedAlpha).cgColor)
                locations.append(t)
            }

            if let fadeGrad = CGGradient(colorsSpace: srgb, colors: colors as CFArray, locations: locations) {
                cg.drawLinearGradient(
                    fadeGrad,
                    start: CGPoint(x: 0, y: startY),
                    end: CGPoint(x: 0, y: solidLockY),
                    options: [.drawsAfterEndLocation]
                )
            }

            switch maskStyle {
            case 1:
                drawPFPArcOverlay(cg: cg, size: targetSize, seamColor: seamColor)
            case 2:
                drawHalftoneOverlay(cg: cg, size: targetSize, seamColor: seamColor, startY: startY)
            case 3:
                drawSoftCloudsOverlay(cg: cg, size: targetSize, seamColor: seamColor, startY: startY)
            default:
                break
            }
        }
    }

    private static func drawPFPArcOverlay(cg: CGContext, size: CGSize, seamColor: UIColor) {
        cg.saveGState()
        let pfpCenter = CGPoint(x: 136, y: size.height)
        let outerRadius: CGFloat = 132

        let glowPath = UIBezierPath(arcCenter: pfpCenter, radius: outerRadius + 16, startAngle: .pi, endAngle: 0, clockwise: true)
        glowPath.addLine(to: CGPoint(x: size.width, y: size.height))
        glowPath.addLine(to: CGPoint(x: 0, y: size.height))
        glowPath.close()
        seamColor.withAlphaComponent(0.35).setFill()
        glowPath.fill()

        let arcPath = UIBezierPath(arcCenter: pfpCenter, radius: outerRadius, startAngle: .pi, endAngle: 0, clockwise: true)
        arcPath.addLine(to: CGPoint(x: size.width, y: size.height - 14))
        arcPath.addLine(to: CGPoint(x: size.width, y: size.height))
        arcPath.addLine(to: CGPoint(x: 0, y: size.height))
        arcPath.close()
        seamColor.setFill()
        arcPath.fill()
        cg.restoreGState()
    }

    private static func drawHalftoneOverlay(cg: CGContext, size: CGSize, seamColor: UIColor, startY: CGFloat) {
        cg.saveGState()
        seamColor.setFill()
        let spacing: CGFloat = 14.0
        let bandTop = max(startY - 20, size.height * 0.25)
        let bandHeight = size.height - bandTop

        var row = 0
        var y = bandTop
        while y < size.height {
            let progress = min(max((y - bandTop) / bandHeight, 0), 1)
            let maxRadius = spacing * 0.68 * pow(progress, 1.35)
            let xOffset: CGFloat = (row % 2 == 0) ? 0 : spacing / 2.0

            var x = xOffset
            while x < size.width {
                let dotRect = CGRect(x: x - maxRadius, y: y - maxRadius, width: maxRadius * 2, height: maxRadius * 2)
                cg.fillEllipse(in: dotRect)
                x += spacing
            }
            y += spacing * 0.86
            row += 1
        }
        cg.restoreGState()
    }

    private static func drawSoftCloudsOverlay(cg: CGContext, size: CGSize, seamColor: UIColor, startY: CGFloat) {
        cg.saveGState()
        let baseLine = max(startY + 45, size.height * 0.65)
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [
            (40, baseLine + 35, 85), (150, baseLine + 20, 105), (290, baseLine + 32, 95),
            (440, baseLine + 18, 115), (600, baseLine + 28, 100), (750, baseLine + 15, 110),
            (900, baseLine + 30, 95)
        ]

        let backCloud = UIBezierPath()
        backCloud.move(to: CGPoint(x: 0, y: size.height))
        for (cx, cy, rad) in puffs {
            backCloud.addArc(withCenter: CGPoint(x: cx, y: cy - 18), radius: rad * 1.05, startAngle: .pi, endAngle: 0, clockwise: true)
        }
        backCloud.addLine(to: CGPoint(x: size.width, y: size.height))
        backCloud.close()
        seamColor.withAlphaComponent(0.45).setFill()
        backCloud.fill()

        let frontCloud = UIBezierPath()
        frontCloud.move(to: CGPoint(x: 0, y: size.height))
        for (cx, cy, rad) in puffs {
            frontCloud.addArc(withCenter: CGPoint(x: cx + 25, y: cy + 8), radius: rad, startAngle: .pi, endAngle: 0, clockwise: true)
        }
        frontCloud.addLine(to: CGPoint(x: size.width, y: size.height))
        frontCloud.close()
        seamColor.setFill()
        frontCloud.fill()
        cg.restoreGState()
    }
}
