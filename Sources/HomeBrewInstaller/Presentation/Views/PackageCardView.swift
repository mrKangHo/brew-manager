import SwiftUI
import AppKit

struct PackageCardView: View {
    let pkg: BrewPackage
    let rank: Int?
    let state: InstallState
    let brewInstalled: Bool
    let isOutdated: Bool
    let onInstall: () -> Void
    let onUninstall: () -> Void
    let onUpdate: () -> Void
    let onSelect: () -> Void
    let onOpenPermissionSettings: () -> Void

    @State private var isHovered = false

    private var category: PackageCategory { pkg.category }
    private let cornerRadius: CGFloat = 16

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top, spacing: 12) {
                iconView

                VStack(alignment: .leading, spacing: 5) {
                    Text(pkg.displayName)
                        .font(.system(size: 14, weight: .semibold))
                        .tracking(-0.1)
                        .lineLimit(1)

                    HStack(spacing: 5) {
                        kindBadge
                        categoryBadge
                    }
                }

                Spacer(minLength: 0)

                if let rank {
                    rankBadge(rank)
                }
            }

            Text(pkg.desc.isEmpty ? L("설명 없음") : pkg.desc)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxHeight: .infinity, alignment: .topLeading)

            actionView
        }
        .padding(14)
        .frame(height: 162)
        .background(cardBackground)
        .overlay(cardBorder)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .shadow(
            color: .black.opacity(isHovered ? 0.10 : 0.04),
            radius: isHovered ? 12 : 3,
            x: 0,
            y: isHovered ? 5 : 1
        )
        .scaleEffect(isHovered ? 1.012 : 1)
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: isHovered)
        .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .onTapGesture { onSelect() }
        .onHover { hovering in
            isHovered = hovering
            if hovering { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
    }

    private var cardBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor).opacity(isHovered ? 0.98 : 0.82))
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            category.accentColor.opacity(isHovered ? 0.13 : 0.05),
                            Color.clear,
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private var cardBorder: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(
                isHovered ? category.accentColor.opacity(0.45) : Color.primary.opacity(0.07),
                lineWidth: isHovered ? 1.2 : 0.8
            )
    }

    private var kindBadge: some View {
        Text(pkg.kind == .formula ? "Formula" : "Cask")
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.primary.opacity(0.06), in: Capsule())
    }

    private var categoryBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: category.systemImage)
                .font(.system(size: 8, weight: .semibold))
            Text(category.displayName)
                .font(.system(size: 9, weight: .medium))
        }
        .foregroundStyle(category.accentColor)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(category.accentColor.opacity(0.13), in: Capsule())
    }

    private func rankBadge(_ rank: Int) -> some View {
        Text("#\(rank)")
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.primary.opacity(0.05), in: Capsule())
    }

    private var iconView: some View {
        Group {
            if let url = pkg.iconURL {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFit()
                    } else {
                        fallbackIcon
                    }
                }
            } else {
                fallbackIcon
            }
        }
        .frame(width: 44, height: 44)
        .background(Color(nsColor: .windowBackgroundColor).opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 4, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.primary.opacity(0.07), lineWidth: 0.6)
        )
    }

    private var fallbackIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
            Image(systemName: pkg.kind == .formula ? "terminal" : "app.badge")
                .font(.system(size: 19, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var actionView: some View {
        switch state {
        case .notInstalled:
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button(L("설치"), action: onInstall)
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                    .disabled(!brewInstalled)
            }
        case .installed:
            HStack(spacing: 8) {
                Spacer(minLength: 0)
                if isOutdated {
                    Button(L("업데이트"), action: onUpdate)
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .controlSize(.small)
                } else {
                    Label(L("설치됨"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.system(size: 11, weight: .medium))
                }
                Button(L("삭제"), role: .destructive, action: onUninstall)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
            }
        case .working(let msg):
            HStack(spacing: 7) {
                Spacer(minLength: 0)
                ProgressView().controlSize(.small)
                Text(msg).font(.system(size: 10.5)).foregroundStyle(.secondary)
            }
        case .failed(let msg):
            HStack(spacing: 7) {
                Spacer(minLength: 0)
                Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.red)
                Button(L("재시도"), action: onInstall)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
            }
            .help(msg)
        case .permissionNeeded(let msg):
            HStack(spacing: 7) {
                Spacer(minLength: 0)
                Image(systemName: "lock.circle.fill").foregroundStyle(.orange)
                Button(L("권한 설정"), action: onOpenPermissionSettings)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
            }
            .help(msg)
        }
    }
}
