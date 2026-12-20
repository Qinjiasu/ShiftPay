import CoreGraphics
import CoreImage
import UIKit

/// 全 App 共用的绘图工具：高清离屏渲染、渐变与圆角路径、文字。
enum ImageUtil {
    /// Off-screen render at `scale` (1 = logical size, 2+ = HD export).
    /// Inside the closure everything is drawn in logical coordinates with a top-left origin.
    static func render(size: CGSize, scale: CGFloat = 1, opaque: Bool = true,
                       _ draw: (CGContext, CGSize) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = max(1, scale)
        format.opaque = opaque
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let ctx = context.cgContext
            draw(ctx, size)
        }
    }

    static func linearGradient(_ ctx: CGContext, rect: CGRect, colors: [UIColor], locations: [CGFloat]) {
        let cgColors = colors.map { $0.cgColor } as CFArray
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let gradient = CGGradient(colorsSpace: space, colors: cgColors, locations: locations) else { return }
        ctx.saveGState()
        ctx.clip(to: rect)
        ctx.drawLinearGradient(gradient,
                               start: CGPoint(x: rect.minX, y: rect.minY),
                               end: CGPoint(x: rect.maxX, y: rect.maxY),
                               options: [])
        ctx.restoreGState()
    }

    static func radialGlow(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: UIColor) {
        let cgColors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let gradient = CGGradient(colorsSpace: space, colors: cgColors, locations: [0, 1]) else { return }
        ctx.saveGState()
        ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                               endCenter: center, endRadius: radius, options: [])
        ctx.restoreGState()
    }

    static func roundedPath(_ rect: CGRect, radius: CGFloat) -> UIBezierPath {
        let r = max(0, min(radius, min(rect.width, rect.height) / 2))
        return UIBezierPath(roundedRect: rect, cornerRadius: r)
    }

    static func fillRounded(_ ctx: CGContext, _ rect: CGRect, radius: CGFloat, color: UIColor) {
        ctx.saveGState()
        ctx.setFillColor(color.cgColor)
        ctx.addPath(roundedPath(rect, radius: radius).cgPath)
        ctx.fillPath()
        ctx.restoreGState()
    }

    /// Draw one line of text centred on `y` (text baseline roughly middle) in the current context.
    static func drawText(_ text: String, in ctx: CGContext, x: CGFloat, y: CGFloat, font: UIFont,
                         color: UIColor, align: NSTextAlignment = .left) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let string = text as NSString
        let size = string.size(withAttributes: attrs)
        var drawX = x
        if align == .center { drawX = x - size.width / 2 }
        else if align == .right { drawX = x - size.width }
        string.draw(at: CGPoint(x: drawX, y: y - size.height / 2), withAttributes: attrs)
    }

    /// Shrink `size` until `text` fits `maxWidth` (never below 14 pt).
    static func fittedFont(_ text: String, maxWidth: CGFloat, size: CGFloat, weight: UIFont.Weight,
                           monospaced: Bool = false) -> UIFont {
        var current = size
        while current > 14 {
            let font = makeFont(size: current, weight: weight, monospaced: monospaced)
            let width = (text as NSString).size(withAttributes: [.font: font]).width
            if width <= maxWidth { return font }
            current -= 2
        }
        return makeFont(size: 14, weight: weight, monospaced: monospaced)
    }

    static func makeFont(size: CGFloat, weight: UIFont.Weight, monospaced: Bool = false) -> UIFont {
        if monospaced {
            return UIFont.monospacedSystemFont(ofSize: size, weight: weight)
        }
        return UIFont.systemFont(ofSize: size, weight: weight)
    }

    static func serifFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let descriptor = base.fontDescriptor.withDesign(.serif) {
            return UIFont(descriptor: descriptor, size: size)
        }
        return base
    }

    static func dashedLine(_ ctx: CGContext, from x1: CGFloat, to x2: CGFloat, y: CGFloat, color: UIColor) {
        ctx.saveGState()
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(3)
        ctx.setLineDash(phase: 0, lengths: [12, 10])
        ctx.move(to: CGPoint(x: x1, y: y))
        ctx.addLine(to: CGPoint(x: x2, y: y))
        ctx.strokePath()
        ctx.restoreGState()
    }
}
