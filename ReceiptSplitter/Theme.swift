import SwiftUI
import UIKit

enum Theme {
    static let background = Color(hex: 0x0D0F12)
    static let card = Color(hex: 0x171A1F)
    static let line = Color(hex: 0x262B33)
    static let text = Color(hex: 0xF4F1EA)
    static let muted = Color(hex: 0x9AA1AC)
    static let accent = Color(hex: 0x5EE3B0)
    static let onAccent = Color(hex: 0x06130E)
    static let heroTop = Color(hex: 0x1B3A2F)
    static let heroBottom = Color(hex: 0x12251F)
    static let heroLine = Color(hex: 0x2B5A49)
    static let heroText = Color(hex: 0x9FE9CB)
    static let palette: [Color] = [
        Color(hex: 0x5EE3B0), Color(hex: 0xF2B66D), Color(hex: 0x8FB4FF),
        Color(hex: 0xF08FA8), Color(hex: 0xC3A6FF), Color(hex: 0x7ED6E8)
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

private struct PrimaryButtonLabel: View {
    let configuration: ButtonStyle.Configuration
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(Theme.onAccent)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.accent.opacity(isEnabled ? 1.0 : 0.35))
            )
            .opacity(configuration.isPressed ? 0.85 : 1.0)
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
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(Theme.text)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color(hex: 0x2A3039), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.85 : 1.0)
    }
}

struct DashedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(Theme.accent)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color(hex: 0x3A424D), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
            )
            .opacity(configuration.isPressed ? 0.7 : 1.0)
    }
}

extension View {
    func cardStyle() -> some View {
        self
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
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
            }
        }
    }
}

struct ScreenHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 34, weight: .heavy))
                .foregroundColor(Theme.text)
            Text(subtitle)
                .font(.system(size: 16))
                .foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Avatar: View {
    let person: Person
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle().fill(Theme.palette[person.colorIndex % Theme.palette.count])
            if person.initial.isEmpty {
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundColor(Color(hex: 0x0D0F12))
            } else {
                Text(person.initial)
                    .font(.system(size: size * 0.45, weight: .heavy))
                    .foregroundColor(Color(hex: 0x0D0F12))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
