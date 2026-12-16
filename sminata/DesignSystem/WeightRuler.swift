//

import SwiftUI

/// 위아래에 kg과 lb 눈금을 맞대어 같은 무게를 보여 주는 자. 좌우로 밀어 값을 바꾼다.
struct WeightRuler: View {
    static let maximumKilograms = 1000.0
    static let pointsPerKilogram = 12.0

    @Binding var weight: Weight

    /// 미는 동안 바늘이 가리키는 위치. 값은 눈금에 맞추지만 자는 손가락을 그대로 따라간다.
    @GestureState private var drag: Drag?
    @ScaledMetric(relativeTo: .caption) private var height = 128.0

    private struct Drag: Equatable {
        let start: Double
        var kilograms: Double
        /// 위쪽 눈금에서 밀기 시작하면 kg, 아래쪽이면 lb 눈금에 맞춘다.
        let unit: Weight.Unit
    }

    var body: some View {
        let kilograms = weight.converted(to: .kg).value
        WeightRulerMarks(kilograms: drag?.kilograms ?? kilograms)
            .frame(height: height)
            .animation(.snappy, value: drag == nil ? kilograms : nil)
            .contentShape(.rect)
            .gesture(gesture)
            .onChange(of: drag) { _, drag in
                if let drag { weight = Self.snapped(drag.kilograms, to: drag.unit) }
            }
            .sensoryFeedback(.selection, trigger: drag == nil ? nil : weight)
            .accessibilityElement()
            .accessibilityLabel("무게 눈금")
            .accessibilityValue("\(weight.converted(to: .kg).text), \(weight.converted(to: .lb).text)")
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: weight = Self.snapped(kilograms + 1, to: .kg)
                case .decrement: weight = Self.snapped(kilograms - 1, to: .kg)
                @unknown default: break
                }
            }
    }

    private var gesture: some Gesture {
        DragGesture()
            .updating($drag) { value, drag, _ in
                let start = drag?.start ?? weight.converted(to: .kg).value
                drag = Drag(
                    start: start,
                    kilograms: Self.clamped(start - value.translation.width / Self.pointsPerKilogram),
                    unit: value.startLocation.y < height / 2 ? .kg : .lb
                )
            }
            .onEnded { value in
                // 튕기듯 밀면 조금 더 나아간 뒤 멈춘다.
                let rest = value.predictedEndTranslation.width - value.translation.width
                let kilograms = weight.converted(to: .kg).value - rest / Self.pointsPerKilogram
                weight = Self.snapped(kilograms, to: value.startLocation.y < height / 2 ? .kg : .lb)
            }
    }

    private static func clamped(_ kilograms: Double) -> Double {
        min(max(kilograms, 0), maximumKilograms)
    }

    /// kg은 0.5 단위, lb는 1 단위로 맞춘다.
    static func snapped(_ kilograms: Double, to unit: Weight.Unit) -> Weight {
        let step = unit == .kg ? 0.5 : 1
        let value = Weight(value: clamped(kilograms), unit: .kg).converted(to: unit).value
        return Weight(value: (value / step).rounded() * step, unit: unit)
    }
}

private struct WeightRulerMarks: View, Animatable {
    var kilograms: Double

    var animatableData: Double {
        get { kilograms }
        set { kilograms = newValue }
    }

    var body: some View {
        Canvas { context, size in
            draw(.kg, minor: 1, medium: 5, major: 10, in: &context, size: size)
            draw(.lb, minor: 2, medium: 10, major: 20, in: &context, size: size)
            context.fill(Path(CGRect(x: 0, y: size.height / 2 - 0.5, width: size.width, height: 1)), with: .style(.secondary))
        }
        .mask {
            LinearGradient(
                stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.15),
                        .init(color: .black, location: 0.85), .init(color: .clear, location: 1)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .overlay {
            // 가운데에 온 숫자를 가리지 않도록 눈금 높이까지만 그린다.
            GeometryReader { proxy in
                Capsule()
                    .fill(.tint)
                    .frame(width: 3, height: proxy.size.height * 0.5)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
        }
    }

    /// kg은 가운데 선의 위쪽에, lb는 아래쪽에 그린다.
    private func draw(_ unit: Weight.Unit, minor: Int, medium: Int, major: Int, in context: inout GraphicsContext, size: CGSize) {
        let center = Weight(value: kilograms, unit: .kg).converted(to: unit).value
        let points = WeightRuler.pointsPerKilogram * (unit == .kg ? 1 : Weight.kilogramsPerPound)
        let direction: CGFloat = unit == .kg ? -1 : 1
        let middle = size.height / 2
        let reach = size.width / 2 / points + Double(major)
        let first = max(0, Int((center - reach) / Double(minor)) * minor)
        for value in stride(from: first, through: max(first, Int(center + reach)), by: minor) {
            let x = size.width / 2 + (Double(value) - center) * points
            let isMajor = value.isMultiple(of: major)
            let length = middle * (isMajor ? 0.45 : value.isMultiple(of: medium) ? 0.32 : 0.2)
            var tick = Path()
            tick.move(to: CGPoint(x: x, y: middle))
            tick.addLine(to: CGPoint(x: x, y: middle + direction * length))
            context.stroke(tick, with: .style(isMajor ? .primary : .secondary), lineWidth: isMajor ? 2 : 1)
            if isMajor {
                let label = Text(verbatim: "\(value)").font(.caption).monospacedDigit()
                context.draw(label, at: CGPoint(x: x, y: middle + direction * middle * 0.72))
            }
        }
    }
}
