import SwiftUI

/// Thẻ "Dọn thông minh" trên trang chủ: 1 chạm để dọn ảnh trùng + ảnh gần giống (giữ tấm đẹp nhất).
struct SmartCleanCard: View {
    let bytes: Int64
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: "wand.and.stars")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(L("smart_title")).font(.headline).foregroundStyle(.primary)
                    Text(L("smart_card_%d_%@", count, Fmt.bytes(bytes)))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Text(L("smart_button"))
                    .font(.subheadline.bold())
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Theme.teal, in: Capsule())
                    .foregroundStyle(.white)
            }
            .padding(14)
            .background(Theme.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.teal.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct SmartCleanSheet: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var store: StoreManager
    @Environment(\.dismiss) private var dismiss
    @StateObject private var flow = DeletionFlow()

    @State private var includeDuplicates = true
    @State private var includeSimilar = true
    @State private var includeOldScreenshots = false

    private var oldScreenshots: [MediaItem] {
        let cutoff = Date().addingTimeInterval(-30 * 86_400)
        return library.result.screenshots.filter { ($0.creationDate ?? .distantFuture) < cutoff }
    }

    private func extras(_ groups: [MediaGroup]) -> [MediaItem] { groups.flatMap { $0.items.dropFirst() } }

    private var items: [MediaItem] {
        var out: [MediaItem] = []
        if includeDuplicates { out += extras(library.result.duplicates) }
        if includeSimilar { out += extras(library.result.similar) }
        if includeOldScreenshots { out += oldScreenshots }
        return out
    }

    var body: some View {
        let chosen = items
        let bytes = chosen.reduce(Int64(0)) { $0 + $1.bytes }
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 4) {
                        Text(Fmt.bytes(bytes))
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.gradient)
                            .contentTransition(.numericText())
                        Text(L("smart_will_free")).font(.subheadline).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }

                Section {
                    toggleRow(L("cat_duplicates"), "square.on.square", .orange,
                              extras(library.result.duplicates), $includeDuplicates)
                    toggleRow(L("cat_similar"), "photo.stack", .purple,
                              extras(library.result.similar), $includeSimilar)
                    toggleRow(L("smart_old_screens"), "iphone", .blue,
                              oldScreenshots, $includeOldScreenshots)
                } footer: {
                    Text(L("smart_footer"))
                }

                if !chosen.isEmpty {
                    Section(L("smart_preview")) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(chosen.prefix(20)) { item in
                                    ThumbnailView(asset: item.asset, side: 72)
                                        .frame(width: 72, height: 72)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                    }
                }
            }
            .navigationTitle(L("smart_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("close")) { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                SelectionBar(count: chosen.count, bytes: bytes, onDelete: {
                    Task {
                        Analytics.log("smart_clean_tap", ["count": chosen.count])
                        if await flow.delete(chosen, library: library, isPro: store.isPro) {
                            flow.onSuccessDismiss = { dismiss() }
                        }
                    }
                })
            }
            .deletionFlow(flow)
        }
    }

    private func toggleRow(_ title: String, _ icon: String, _ color: Color,
                           _ list: [MediaItem], _ isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .frame(width: 32, height: 32)
                    .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    Text(L("cat_count_%d_%@", list.count, Fmt.bytes(list.reduce(Int64(0)) { $0 + $1.bytes })))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .disabled(list.isEmpty)
    }
}
