import SwiftUI

struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Brand emblem
                        VStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Theme.accent, Theme.accentDeep],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                Image(systemName: "doc.text.viewfinder")
                                    .font(.system(size: 38, weight: .bold))
                                    .foregroundColor(Theme.onAccent)
                            }
                            .frame(width: 80, height: 80)
                            .shadow(color: Theme.accent.opacity(0.28), radius: 18, x: 0, y: 8)

                            VStack(spacing: 4) {
                                Text("SplitEase Receipts")
                                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                                    .foregroundColor(Theme.text)
                                Text("Version \(appVersion) (Build \(buildNumber))")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Theme.accent)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Theme.accent.opacity(0.14)))
                            }
                        }
                        .padding(.top, 12)

                        // Creator & Studio
                        VStack(alignment: .leading, spacing: 12) {
                            sectionLabel("CREATED BY")

                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(LinearGradient(colors: [Theme.heroTop, Theme.heroBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .overlay(Circle().stroke(Theme.heroLine, lineWidth: 1))
                                    Text("TC")
                                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                                        .foregroundColor(Theme.accent)
                                }
                                .frame(width: 46, height: 46)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("CasΔηoשα")
                                        .font(.system(size: 18, weight: .heavy))
                                        .foregroundColor(Theme.text)
                                    Text("TransCasa · Independent iOS Studio")
                                        .font(.system(size: 13))
                                        .foregroundColor(Theme.muted)
                                }
                                Spacer()
                            }

                            Divider().background(Theme.line)

                            linkRow(icon: "globe", title: "Website", detail: "transcasa.ca", urlString: "https://transcasa.ca")
                            linkRow(icon: "envelope.fill", title: "Feedback & Inquiries", detail: "info@transcasa.ca", urlString: "mailto:info@transcasa.ca")
                            linkRow(icon: "lifepreserver.fill", title: "Support", detail: "support@transcasa.ca", urlString: "mailto:support@transcasa.ca")
                        }
                        .cardStyle()

                        // Privacy pledge
                        VStack(alignment: .leading, spacing: 10) {
                            sectionLabel("PRIVACY & ARCHITECTURE")

                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(Theme.accent)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("100% On-Device Processing")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(Theme.text)
                                    Text("Receipt scanning, optical text recognition, split math, history storage, and PDF/image exports all run privately on your device. No accounts, no tracking, and no cloud uploads.")
                                        .font(.system(size: 13))
                                        .foregroundColor(Theme.muted)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .cardStyle()

                        // Attributions
                        VStack(alignment: .leading, spacing: 10) {
                            sectionLabel("ON-DEVICE TECHNOLOGIES & ATTRIBUTIONS")

                            attributionRow(name: "Apple Vision", detail: "On-device optical character recognition (VNRecognizeTextRequest)")
                            attributionRow(name: "Apple VisionKit", detail: "Multi-page document camera scanning (VNDocumentCameraViewController)")
                            attributionRow(name: "Apple PhotosUI", detail: "Privacy-preserving receipt photo import (PhotosPicker)")
                            attributionRow(name: "SwiftUI & UIKit PDF", detail: "Native visual summary card & printable PDF report generation")
                        }
                        .cardStyle()

                        Text("© 2026 TransCasa. All rights reserved.")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.subtle)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("About SplitEase Receipts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(1.1)
            .foregroundColor(Theme.muted)
    }

    private func linkRow(icon: String, title: String, detail: String, urlString: String) -> some View {
        Group {
            if let url = URL(string: urlString) {
                Link(destination: url) {
                    HStack(spacing: 12) {
                        Image(systemName: icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.accent)
                            .frame(width: 24)
                        Text(title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.text)
                        Spacer()
                        Text(detail)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Theme.muted)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.subtle)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func attributionRow(name: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(Theme.text)
            Text(detail)
                .font(.system(size: 12))
                .foregroundColor(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
