import UIKit

struct WatermarkInfo {
    let projectName: String
    let address: String
    let date: Date
}

enum WatermarkRenderer {

    static func renderedImage(from image: UIImage, info: WatermarkInfo) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = false

        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { ctx in
            image.draw(in: CGRect(origin: .zero, size: image.size))

            let w = image.size.width
            let h = image.size.height
            let pad: CGFloat = 16
            let fontSize: CGFloat = max(15, w / 28)
            let lineHeight = fontSize * 1.45
            let lines = [
                "工程：\(info.projectName.isEmpty ? "未命名" : info.projectName)",
                info.address,
                formattedDate(info.date)
            ]
            let boxHeight = lineHeight * CGFloat(lines.count) + pad * 2
            let boxY = h - boxHeight - pad

            UIColor.black.withAlphaComponent(0.55).setFill()
            ctx.cgContext.fill(CGRect(x: pad, y: boxY, width: w - pad * 2, height: boxHeight))

            var y = boxY + pad
            for (index, line) in lines.enumerated() {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: fontSize,
                                             weight: index == 0 ? .bold : .regular),
                    .foregroundColor: UIColor.white
                ]
                line.draw(at: CGPoint(x: pad * 2, y: y), withAttributes: attrs)
                y += lineHeight
            }
        }
    }

    private static func formattedDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: date)
    }
}
