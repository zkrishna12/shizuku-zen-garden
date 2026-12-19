import SwiftUI

struct MindfulQuoteCardView: View {
    let quote: MindfulQuote
    let theme: GardenTheme
    var onNext: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                HStack(spacing: 5) {
                    Image(systemName: "leaf.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.isDark ? Color(red: 0.88, green: 0.84, blue: 0.64) : BotanicalPalette.mossGreen)
                    Text("MINDFUL MOMENT")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(theme.subtleInkColor)
                }

                Spacer()

                HStack(spacing: 10) {
                    Button(action: onNext) {
                        Image(systemName: "arrow.trianglehead.2.clockwise")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(theme.subtleInkColor)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Next Quote")

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(theme.subtleInkColor)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hide Quote")
                }
            }

            Text("\u{201C}\(quote.text)\u{201D}")
                .font(.system(size: 14, weight: .medium, design: .serif))
                .foregroundStyle(theme.inkColor)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Text("— \(quote.author)")
                .font(.system(size: 12, weight: .semibold, design: .serif))
                .italic()
                .foregroundStyle(theme.isDark ? Color(red: 0.90, green: 0.86, blue: 0.68) : BotanicalPalette.mossGreen)

            Rectangle()
                .fill(theme.subtleInkColor.opacity(0.22))
                .frame(height: 0.7)
                .padding(.vertical, 1)

            Text(quote.meditation)
                .font(.system(size: 11.5, weight: .regular, design: .rounded))
                .foregroundStyle(theme.subtleInkColor)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(theme.isDark ? 0.20 : 0.65), lineWidth: 0.9)
        )
        .shadow(color: Color.black.opacity(theme.isDark ? 0.24 : 0.06), radius: 14, x: 0, y: 6)
    }
}
