import UIKit

enum Theme {

    static var background: UIColor {
        if #available(iOS 13.0, *) {
            return .systemBackground
        }
        return .white
    }

    static var barBackground: UIColor {
        if #available(iOS 13.0, *) {
            return .secondarySystemBackground
        }
        return UIColor(white: 0.96, alpha: 1.0)
    }

    static var inputBackground: UIColor {
        if #available(iOS 13.0, *) {
            return .tertiarySystemBackground
        }
        return UIColor(white: 0.91, alpha: 1.0)
    }

    static var separator: UIColor {
        if #available(iOS 13.0, *) {
            return .separator
        }
        return UIColor(white: 0.82, alpha: 1.0)
    }

    static var label: UIColor {
        if #available(iOS 13.0, *) {
            return .label
        }
        return UIColor(white: 0.1, alpha: 1.0)
    }

    static var secondaryLabel: UIColor {
        if #available(iOS 13.0, *) {
            return .secondaryLabel
        }
        return UIColor(white: 0.45, alpha: 1.0)
    }

    static var accent: UIColor {
        return UIColor(red: 0.0, green: 0.478, blue: 1.0, alpha: 1.0)
    }

    static var secureTint: UIColor {
        return UIColor(red: 0.15, green: 0.65, blue: 0.30, alpha: 1.0)
    }

    enum IconKind {
        case back
        case forward
        case reload
        case stop
        case tabs
        case menu
        case lock
        case globe
        case close
    }

    static func icon(_ kind: IconKind, size: CGFloat = 20) -> UIImage {
        let bounds = CGRect(x: 0, y: 0, width: size, height: size)
        let renderer = UIGraphicsImageRenderer(size: bounds.size)
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor.black.cgColor)
            cg.setFillColor(UIColor.black.cgColor)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            cg.setLineWidth(1.8)

            switch kind {
            case .back:
                cg.move(to: CGPoint(x: size * 0.65, y: size * 0.2))
                cg.addLine(to: CGPoint(x: size * 0.3, y: size * 0.5))
                cg.addLine(to: CGPoint(x: size * 0.65, y: size * 0.8))
                cg.strokePath()

            case .forward:
                cg.move(to: CGPoint(x: size * 0.35, y: size * 0.2))
                cg.addLine(to: CGPoint(x: size * 0.7, y: size * 0.5))
                cg.addLine(to: CGPoint(x: size * 0.35, y: size * 0.8))
                cg.strokePath()

            case .reload:
                let center = CGPoint(x: size * 0.5, y: size * 0.52)
                let radius = size * 0.32
                cg.addArc(
                    center: center,
                    radius: radius,
                    startAngle: -CGFloat.pi * 0.25,
                    endAngle: CGFloat.pi * 1.45,
                    clockwise: false
                )
                cg.strokePath()
                let tip = CGPoint(x: center.x + radius * 0.72, y: center.y - radius * 0.72)
                cg.move(to: CGPoint(x: tip.x - size * 0.18, y: tip.y))
                cg.addLine(to: tip)
                cg.addLine(to: CGPoint(x: tip.x, y: tip.y - size * 0.18))
                cg.strokePath()

            case .stop:
                cg.move(to: CGPoint(x: size * 0.25, y: size * 0.25))
                cg.addLine(to: CGPoint(x: size * 0.75, y: size * 0.75))
                cg.move(to: CGPoint(x: size * 0.75, y: size * 0.25))
                cg.addLine(to: CGPoint(x: size * 0.25, y: size * 0.75))
                cg.strokePath()

            case .tabs:
                let rect = CGRect(x: size * 0.16, y: size * 0.22, width: size * 0.68, height: size * 0.62)
                let path = UIBezierPath(roundedRect: rect, cornerRadius: 3.0)
                path.lineWidth = 1.8
                path.stroke()

            case .menu:
                let r: CGFloat = 1.7
                let ys: [CGFloat] = [size * 0.5]
                let xs: [CGFloat] = [size * 0.22, size * 0.5, size * 0.78]
                for y in ys {
                    for x in xs {
                        cg.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                    }
                }

            case .lock:
                let body = CGRect(x: size * 0.24, y: size * 0.45, width: size * 0.52, height: size * 0.4)
                let bodyPath = UIBezierPath(roundedRect: body, cornerRadius: 2.0)
                bodyPath.lineWidth = 1.6
                bodyPath.stroke()
                cg.addArc(
                    center: CGPoint(x: size * 0.5, y: size * 0.45),
                    radius: size * 0.16,
                    startAngle: CGFloat.pi,
                    endAngle: 0,
                    clockwise: false
                )
                cg.strokePath()

            case .globe:
                let rect = CGRect(x: size * 0.18, y: size * 0.18, width: size * 0.64, height: size * 0.64)
                cg.strokeEllipse(in: rect)
                cg.move(to: CGPoint(x: size * 0.18, y: size * 0.5))
                cg.addLine(to: CGPoint(x: size * 0.82, y: size * 0.5))
                cg.move(to: CGPoint(x: size * 0.5, y: size * 0.18))
                cg.addLine(to: CGPoint(x: size * 0.5, y: size * 0.82))
                cg.strokePath()

            case .close:
                cg.move(to: CGPoint(x: size * 0.28, y: size * 0.28))
                cg.addLine(to: CGPoint(x: size * 0.72, y: size * 0.72))
                cg.move(to: CGPoint(x: size * 0.72, y: size * 0.28))
                cg.addLine(to: CGPoint(x: size * 0.28, y: size * 0.72))
                cg.strokePath()
            }
        }
        return image.withRenderingMode(.alwaysTemplate)
    }
}
