import SwiftUI

struct FeaturedShelfView: View {
    let packages: [BrewPackage]
    let ranks: [String: Int]
    let brew: BrewManager
    let onSelect: (BrewPackage) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.blue)
                Text(L("추천 앱 및 툴"))
                    .font(.system(size: 14, weight: .bold))
                    .tracking(-0.2)
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(packages.prefix(6)) { pkg in
                        featuredCard(pkg)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(18)
        .background(shelfBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.18), Color.primary.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var shelfBackground: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.regularMaterial)
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.blue.opacity(0.14),
                            Color.purple.opacity(0.09),
                            Color.indigo.opacity(0.04),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
    }

    private func featuredCard(_ pkg: BrewPackage) -> some View {
        HStack(spacing: 12) {
            Group {
                if let url = pkg.iconURL {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFit()
                        } else {
                            Image(systemName: pkg.kind == .formula ? "terminal" : "app.badge")
                                .font(.system(size: 22))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Image(systemName: pkg.kind == .formula ? "terminal" : "app.badge")
                        .font(.system(size: 22))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 52, height: 52)
            .background(Color(nsColor: .windowBackgroundColor).opacity(0.55))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: .black.opacity(0.10), radius: 4, x: 0, y: 2)

            VStack(alignment: .leading, spacing: 4) {
                if let rank = ranks[pkg.name] {
                    Text("TOP #\(rank)")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.12), in: Capsule())
                }

                Text(pkg.displayName)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)

                Text(pkg.desc)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 150, alignment: .leading)
        }
        .padding(11)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.72), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.7)
        )
        .shadow(color: .black.opacity(0.05), radius: 3, x: 0, y: 1)
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onTapGesture { onSelect(pkg) }
    }
}
