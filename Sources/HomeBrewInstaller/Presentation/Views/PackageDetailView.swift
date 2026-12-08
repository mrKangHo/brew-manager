import SwiftUI
import AppKit

struct PackageDetailView: View {
    let pkg: BrewPackage
    let rank: Int?
    @ObservedObject var brew: BrewManager

    @Environment(\.openURL) private var openURL

    private var category: PackageCategory { pkg.category }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                hero

                if !pkg.desc.isEmpty {
                    descriptionCard
                }

                infoCard

                Spacer(minLength: 0)
            }
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(backdrop)
        .navigationTitle(pkg.displayName)
    }

    private var backdrop: some View {
        LinearGradient(
            colors: [category.accentColor.opacity(0.12), Color.clear],
            startPoint: .top,
            endPoint: .center
        )
        .ignoresSafeArea()
    }

    private var hero: some View {
        HStack(alignment: .top, spacing: 20) {
            iconView
                .frame(width: 88, height: 88)
                .background(Color(nsColor: .windowBackgroundColor).opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 5)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 0.8)
                )

            VStack(alignment: .leading, spacing: 8) {
                Text(pkg.displayName)
                    .font(.system(size: 26, weight: .bold))
                    .tracking(-0.4)

                Text(pkg.name)
                    .font(.system(size: 12.5, design: .monospaced))
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    chip(pkg.kind == .formula ? "Formula" : "Cask", tint: .secondary)
                    chip(category.displayName, icon: category.systemImage, tint: category.accentColor)
                    if let rank {
                        chip("#\(rank)", icon: "chart.bar.fill", tint: .blue)
                    }
                }
            }

            Spacer(minLength: 8)

            actionButton
        }
    }

    private func chip(_ text: String, icon: String? = nil, tint: Color) -> some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .semibold))
            }
            Text(text)
                .font(.system(size: 10.5, weight: .medium))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(tint.opacity(0.12), in: Capsule())
    }

    private var descriptionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("설명"))
                .font(.system(size: 13, weight: .bold))
            Text(pkg.desc)
                .font(.system(size: 13))
                .foregroundStyle(.primary.opacity(0.85))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.8)
        )
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("정보"))
                .font(.system(size: 13, weight: .bold))

            VStack(spacing: 0) {
                infoRow(icon: "number", title: L("이름"), value: pkg.name, mono: true)
                rowDivider
                infoRow(icon: "shippingbox", title: L("종류"), value: pkg.kind.rawValue)
                rowDivider
                infoRow(icon: category.systemImage, title: L("카테고리"), value: category.displayName)

                if let rank {
                    rowDivider
                    infoRow(icon: "chart.bar", title: L("인기 순위"), value: "#\(rank)", mono: true)
                }

                if let homepage = pkg.homepage, let url = URL(string: homepage) {
                    rowDivider
                    HStack(spacing: 10) {
                        Image(systemName: "link")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                        Text(L("웹사이트"))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .frame(width: 84, alignment: .leading)
                        Button {
                            openURL(url)
                        } label: {
                            HStack(spacing: 3) {
                                Text(homepage)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 9, weight: .bold))
                            }
                        }
                        .buttonStyle(.link)
                        .font(.system(size: 12))
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 9)
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.8)
        )
    }

    private var rowDivider: some View {
        Divider().opacity(0.5)
    }

    private func infoRow(icon: String, title: String, value: String, mono: Bool = false) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: 84, alignment: .leading)
            Text(value)
                .font(.system(size: 12, weight: .medium, design: mono ? .monospaced : .default))
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 9)
    }

    @ViewBuilder
    private var actionButton: some View {
        switch brew.state(for: pkg) {
        case .notInstalled:
            Button(L("설치")) { Task { await brew.install(pkg) } }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .disabled(!brew.isBrewInstalled)
        case .installed:
            HStack(spacing: 8) {
                if brew.isOutdated(pkg) {
                    Button(L("업데이트")) { Task { await brew.update(pkg) } }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .controlSize(.large)
                } else {
                    Label(L("설치됨"), systemImage: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.green)
                }
                Button(L("삭제"), role: .destructive) { Task { await brew.uninstall(pkg) } }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
            }
        case .working(let msg):
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(msg).font(.system(size: 12)).foregroundStyle(.secondary)
            }
        case .failed:
            Button(L("재시도")) { Task { await brew.install(pkg) } }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
        case .permissionNeeded:
            HStack(spacing: 8) {
                Button(L("권한 설정 열기")) { brew.openAppManagementSettings() }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                Button(L("재시도")) { Task { await brew.install(pkg) } }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
            }
        }
    }

    @ViewBuilder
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
    }

    private var fallbackIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(nsColor: .controlBackgroundColor))
            Image(systemName: pkg.kind == .formula ? "terminal" : "app.badge")
                .font(.system(size: 38, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
        }
    }
}
