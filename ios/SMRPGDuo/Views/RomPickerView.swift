import SwiftUI

struct RomPickerView: View {
    let session: EmulatorSession
    let compact: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.07, blue: 0.18),
                    Color(red: 0.09, green: 0.13, blue: 0.30),
                    Color(red: 0.04, green: 0.06, blue: 0.14)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: compact ? 18 : 26) {
                    VStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(Color(red: 0.13, green: 0.19, blue: 0.42))
                                .frame(width: compact ? 64 : 84, height: compact ? 64 : 84)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .stroke(SMRPGTheme.gold.opacity(0.8), lineWidth: 2)
                                )
                            Image(systemName: "star.fill")
                                .font(.system(size: compact ? 28 : 38, weight: .semibold))
                                .foregroundStyle(SMRPGTheme.gold)
                        }

                        Text("Mario RPG Duo")
                            .font(.system(size: compact ? 24 : 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Dual-screen Super Mario RPG for iPhone Duo")
                            .font(.system(size: compact ? 13 : 15, weight: .medium))
                            .foregroundStyle(Color(white: 0.74))
                            .multilineTextAlignment(.center)
                    }

                    if let error = session.romError {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(SMRPGTheme.red)
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.84))
                                .multilineTextAlignment(.leading)
                        }
                        .padding(14)
                        .frame(maxWidth: 460, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(red: 0.32, green: 0.10, blue: 0.12).opacity(0.85))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(SMRPGTheme.red.opacity(0.5), lineWidth: 1)
                                )
                        )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Bring Your Own ROM")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)

                        Text("No game content is included. Choose your own legally dumped **Super Mario RPG: Legend of the Seven Stars (USA)** SNES ROM (`.sfc` or `.smc`, 4 MB, unmodified) to begin.")
                            .font(.system(size: 13))
                            .foregroundStyle(Color(white: 0.80))

                        Divider().overlay(Color.white.opacity(0.14))

                        HStack(spacing: 10) {
                            featureBadge(icon: "cpu", text: "SA-1 Core")
                            Spacer(minLength: 4)
                            featureBadge(icon: "sparkles", text: "CRT Metal")
                            Spacer(minLength: 4)
                            featureBadge(icon: "gamecontroller", text: "Pad + Touch")
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: 460, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
                            )
                    )

                    Button {
                        session.presentRomPicker = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "folder.badge.plus")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Choose Mario RPG (USA) ROM")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .frame(maxWidth: 460)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(SMRPGTheme.gold)
                        )
                    }
                    .buttonStyle(.plain)

                    Text("Tip: You can also drop the `.sfc` into the Mario RPG Duo folder in the Files app.")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(white: 0.56))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)
                }
                .padding(compact ? 20 : 36)
                .frame(maxWidth: .infinity)
                .containerRelativeFrame(.horizontal)
            }
        }
    }

    private func featureBadge(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(SMRPGTheme.gold)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(white: 0.88))
                .lineLimit(1)
        }
    }
}
