import SwiftUI

struct ToolDockView: View {
    @Binding var activeTool: GardenTool
    @Binding var rakeStyle: RakeStyle
    @Binding var placementSize: PlacementSize
    var theme: GardenTheme
    var onSelectTool: (GardenTool) -> Void
    var onSelectRakeStyle: (RakeStyle) -> Void
    var onSelectSize: (PlacementSize) -> Void

    var body: some View {
        VStack(spacing: 10) {
            if activeTool == .rake {
                HStack(spacing: 6) {
                    ForEach(RakeStyle.allCases) { style in
                        Button {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                rakeStyle = style
                                onSelectRakeStyle(style)
                            }
                        } label: {
                            Text(style.label)
                                .font(.system(size: 11, weight: rakeStyle == style ? .semibold : .medium, design: .rounded))
                                .foregroundStyle(rakeStyle == style ? theme.inkColor : theme.subtleInkColor)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(rakeStyle == style ? theme.pillTint : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(theme.isDark ? 0.22 : 0.55), lineWidth: 0.8)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if activeTool == .stone || activeTool == .moss {
                VStack(spacing: 6) {
                    if activeTool == .stone {
                        Text("tap to place  ·  drag to move  ·  double-tap to lift")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.subtleInkColor)
                    }
                    HStack(spacing: 6) {
                        ForEach(PlacementSize.allCases) { size in
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                    placementSize = size
                                    onSelectSize(size)
                                }
                            } label: {
                                Text(size.label)
                                    .font(.system(size: 11, weight: placementSize == size ? .semibold : .medium, design: .rounded))
                                    .foregroundStyle(placementSize == size ? theme.inkColor : theme.subtleInkColor)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(
                                        Capsule()
                                            .fill(placementSize == size ? theme.pillTint : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.white.opacity(theme.isDark ? 0.22 : 0.55), lineWidth: 0.8)
                    )
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack(spacing: 4) {
                ForEach(GardenTool.allCases) { tool in
                    let isSelected = activeTool == tool
                    Button {
                        withAnimation(.spring(response: 0.30, dampingFraction: 0.76)) {
                            activeTool = tool
                            onSelectTool(tool)
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: tool.systemImage)
                                .font(.system(size: 18, weight: isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? (theme.isDark ? Color(red: 0.96, green: 0.93, blue: 0.84) : tool.tintColor) : theme.subtleInkColor)
                                .frame(height: 22)
                            Text(tool.label)
                                .font(.system(size: 10, weight: isSelected ? .semibold : .medium, design: .rounded))
                                .foregroundStyle(isSelected ? theme.inkColor : theme.subtleInkColor)
                        }
                        .frame(width: 60, height: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(isSelected ? theme.pillTint : Color.clear)
                        )
                        .shadow(color: isSelected ? tool.tintColor.opacity(0.16) : .clear, radius: 6, x: 0, y: 3)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tool.label)
                }
            }
            .padding(6)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.white.opacity(theme.isDark ? 0.24 : 0.65), lineWidth: 1.0)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 18, x: 0, y: 8)
        }
    }
}
