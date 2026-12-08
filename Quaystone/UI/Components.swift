import SwiftUI

func formatMoney(_ cents: Int64, _ currency: String) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.locale = Locale(identifier: "en_US")
    if Locale.commonISOCurrencyCodes.contains(currency) {
        formatter.currencyCode = currency
    }
    return formatter.string(from: NSNumber(value: Double(cents) / 100)) ?? "\(cents)"
}

func formatDate(_ iso: String) -> String {
    let parser = DateFormatter()
    parser.locale = Locale(identifier: "en_US_POSIX")
    parser.timeZone = TimeZone(identifier: "UTC")
    parser.dateFormat = "yyyy-MM-dd"
    guard let date = parser.date(from: String(iso.prefix(10))) else {
        return iso
    }
    let display = DateFormatter()
    display.timeZone = TimeZone(identifier: "UTC")
    display.dateStyle = .medium
    return display.string(from: date)
}

struct StatusChip: View {
    let status: String

    var body: some View {
        let (background, foreground) = colors
        Text(status.prefix(1).uppercased() + status.dropFirst())
            .font(.system(size: 12))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(background, in: Capsule())
    }

    private var colors: (Color, Color) {
        switch status.lowercased() {
        case "paid": return (Color(hex: 0xCDF1F4), Color(hex: 0x05575F))
        case "sent": return (Color(hex: 0xD6E4F5), Color(hex: 0x0B2545))
        case "overdue": return (Color(hex: 0xFADBD8), Color(hex: 0x8C1D18))
        case "void": return (Color(hex: 0xE2E5EA), Color(hex: 0x5A6575))
        default: return (Color(hex: 0xEEF1F5), Color(hex: 0x475A73))
        }
    }
}

struct CenterMessage<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 12) {
            content()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

struct LoadingView: View {
    var body: some View {
        CenterMessage {
            ProgressView().tint(Palette.secondary).accessibilityIdentifier("loading")
        }
    }
}

struct ErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        CenterMessage {
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.onSurfaceVariant)
            Button("Try again", action: onRetry)
                .buttonStyle(FilledButtonStyle(fillsWidth: false))
        }
    }
}

struct EmptyState: View {
    let message: String

    var body: some View {
        CenterMessage {
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.onSurfaceVariant)
        }
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.medium))
            .foregroundStyle(Palette.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
    }
}

struct DetailRow: View {
    let label: String
    let value: String?

    var body: some View {
        if let value, !value.trimmingCharacters(in: .whitespaces).isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption.weight(.medium)).foregroundStyle(Palette.onSurfaceVariant)
                Text(value).font(.body).foregroundStyle(Palette.onSurface)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }
}

struct AmountRow: View {
    let label: String
    let amount: String
    var emphasized = false

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(amount)
        }
        .font(emphasized ? .headline : .subheadline)
        .foregroundStyle(Palette.onSurface)
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
    }
}

struct ListDivider: View {
    var body: some View {
        Rectangle()
            .fill(Palette.outlineVariant)
            .frame(height: 1)
            .padding(.horizontal, 16)
    }
}

struct FilledButtonStyle: ButtonStyle {
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Palette.onPrimary)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 40)
            .padding(.horizontal, 24)
            .background(Palette.primary, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct OutlinedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Palette.primary)
            .frame(maxWidth: .infinity, minHeight: 40)
            .overlay(Capsule().stroke(Palette.outline, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Loads one value when the view appears and shows loading, error and content states.
struct AsyncContent<Value, Content: View>: View {
    let load: () async throws -> Value
    @ViewBuilder let content: (Value) -> Content

    @State private var state: Load<Value> = .loading
    @State private var attempt = 0

    var body: some View {
        Group {
            switch state {
            case .loading:
                LoadingView()
            case .failed(let message):
                ErrorView(message: message) { attempt += 1 }
            case .ready(let value):
                content(value)
            }
        }
        .task(id: attempt) {
            state = .loading
            do {
                let value = try await load()
                if !Task.isCancelled {
                    state = .ready(value)
                }
            } catch let error as QuaystoneError {
                if !Task.isCancelled {
                    state = .failed(error.message)
                }
            } catch {
            }
        }
    }
}

struct QuaystoneMark: View {
    var body: some View {
        Canvas { context, size in
            let scale = size.width / 108
            let place = CGAffineTransform(scaleX: scale, y: scale)

            var ring = Path()
            ring.addEllipse(in: CGRect(x: 54 - 17, y: 52 - 17, width: 34, height: 34))
            context.stroke(ring.applying(place), with: .color(Brand.teal), lineWidth: 7 * scale)

            var handle = Path()
            handle.move(to: CGPoint(x: 60, y: 58))
            handle.addLine(to: CGPoint(x: 73, y: 71))
            context.stroke(handle.applying(place), with: .color(.white), style: StrokeStyle(lineWidth: 7 * scale, lineCap: .round))

            var wave = Path()
            wave.move(to: CGPoint(x: 32, y: 80))
            wave.addCurve(to: CGPoint(x: 47, y: 80), control1: CGPoint(x: 37, y: 76), control2: CGPoint(x: 42, y: 76))
            wave.addCurve(to: CGPoint(x: 62, y: 80), control1: CGPoint(x: 52, y: 84), control2: CGPoint(x: 57, y: 84))
            wave.addCurve(to: CGPoint(x: 77, y: 80), control1: CGPoint(x: 67, y: 76), control2: CGPoint(x: 72, y: 76))
            context.stroke(wave.applying(place), with: .color(Brand.teal), style: StrokeStyle(lineWidth: 3 * scale, lineCap: .round))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
