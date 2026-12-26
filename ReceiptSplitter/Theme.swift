import SwiftUI
import UIKit

enum Theme {
    static let background = Color(hex: 0x090B0E)
    static let surface = Color(hex: 0x11151B)
    static let card = Color(hex: 0x151A22)
    static let cardElevated = Color(hex: 0x1C222D)
    static let line = Color(hex: 0x252D38)
    static let lineStrong = Color(hex: 0x343F4E)
    static let text = Color(hex: 0xF5F2EB)
    static let muted = Color(hex: 0x939CA9)
    static let subtle = Color(hex: 0x67707D)
    static let accent = Color(hex: 0x5EE3B0)
    static let accentDeep = Color(hex: 0x2BB686)
    static let onAccent = Color(hex: 0x05140F)
    static let gold = Color(hex: 0xF5C26B)
    static let heroTop = Color(hex: 0x18392D)
    static let heroBottom = Color(hex: 0x0E1F1A)
    static let heroLine = Color(hex: 0x2A5B49)
    static let heroText = Color(hex: 0xA6ECD0)
    static let danger = Color(hex: 0xF27D7D)

    static let palette: [Color] = [
        Color(hex: 0x5EE3B0),
        Color(hex: 0xF5C26B),
        Color(hex: 0x8BB4FF),
        Color(hex: 0xF291AA),
        Color(hex: 0xC4A7FF),
        Color(hex: 0x7AD9EB),
        Color(hex: 0xFCA47C),
        Color(hex: 0xB8E986)
    ]
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: 1.0
        )
    }
}

enum Haptics {
    static func tap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}

private struct PrimaryButtonLabel: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(Theme.onAccent)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Theme.accent, Theme.accentDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .opacity(isEnabled ? 1.0 : 0.35)
            )
            .shadow(color: Theme.accent.opacity(isEnabled ? 0.22 : 0), radius: 14, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonLabel(configuration: configuration)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(Theme.text)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Theme.lineStrong, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct DashedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(Theme.accent)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.accent.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.25, dash: [6, 5]))
            )
            .opacity(configuration.isPressed ? 0.72 : 1.0)
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16, radius: CGFloat = 18) -> some View {
        self
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
    }

    func keyboardDoneButton() -> some View {
        self.toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil
                    )
                }
                .fontWeight(.semibold)
            }
        }
    }
}

struct ScreenHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundColor(Theme.text)
            Text(subtitle)
                .font(.system(size: 15))
                .foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StepProgressBar: View {
    let currentStep: Int
    let totalSteps: Int = 3

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...totalSteps, id: \.self) { step in
                Capsule()
                    .fill(step <= currentStep ? Theme.accent : Theme.line)
                    .frame(height: 4)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(currentStep) of \(totalSteps)")
    }
}

struct Avatar: View {
    let person: Person
    var size: CGFloat = 42

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.palette[person.colorIndex % Theme.palette.count])
            if person.initial.isEmpty {
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.44, weight: .semibold))
                    .foregroundColor(Theme.onAccent)
            } else {
                Text(person.initial)
                    .font(.system(size: size * 0.44, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.onAccent)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
