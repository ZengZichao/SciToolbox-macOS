import SwiftUI

// MARK: - LocalSearchView（B2：本地全文搜索页）

/// 本地全文搜索——基于 SQLite FTS5 索引收藏、集合条目与结果集。
/// 断网可用，不发起任何网络请求。
struct LocalSearchView: View {
    @StateObject private var index = LocalSearchIndex.shared
    @StateObject private var favorites = LocalFavorites.shared
    @State private var query = ""
    @State private var offlineItem: OfflineDetailIdentifiable?

    private var trimmed: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var results: [LocalSearchIndex.LocalHit] {
        guard !trimmed.isEmpty else { return [] }
        return index.query(trimmed)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            searchField
            thinDivider()
            if trimmed.isEmpty {
                StateView(state: .empty(text: L10n.t(.localSearchEmpty)))
            } else if results.isEmpty {
                StateView(state: .empty(text: L10n.t(.noResultMatch, trimmed)))
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(results) { hit in
                            hitRow(hit)
                            thinDivider()
                        }
                    }
                }
            }
        }
        .navigationTitle(L10n.t(.localSearchTitle))
        .sheet(item: $offlineItem) { item in
            OfflineDetailSheet(detail: item.detail)
        }
    }

    private var header: some View {
        HStack(spacing: Theme.sp3) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundColor(Theme.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.t(.localSearchTitle))
                    .font(.system(size: Theme.fsHeadline, weight: .semibold))
                    .foregroundColor(Theme.ink)
                Text(L10n.t(.localSearchEmpty))
                    .font(.system(size: Theme.fsSmall))
                    .foregroundColor(Theme.ink3)
            }
            Spacer()
        }
        .padding(.horizontal, Theme.sp5)
        .padding(.vertical, Theme.sp4)
    }

    private var searchField: some View {
        HStack(spacing: Theme.sp2) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundColor(Theme.ink3)
            TextField(L10n.t(.localSearchPlaceholder), text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: Theme.fsBody))
            if !query.isEmpty {
                Button(action: { query = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.ink2)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(L10n.t(.clearSearch))
            }
        }
        .padding(.horizontal, Theme.sp4)
        .padding(.vertical, Theme.sp2 + 2)
        .background(Theme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.radiusMd))
        .overlay(RoundedRectangle(cornerRadius: Theme.radiusMd).strokeBorder(Theme.line, lineWidth: 0.5))
        .padding(.horizontal, Theme.sp5)
        .padding(.bottom, Theme.sp4)
    }

    private func hitRow(_ hit: LocalSearchIndex.LocalHit) -> some View {
        Button(action: { open(hit) }) {
            HStack(spacing: Theme.sp3) {
                Image(systemName: icon(for: hit.kind))
                    .font(.system(size: 13))
                    .foregroundColor(Theme.accent)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Theme.sp2) {
                        Text(kindLabel(hit.kind))
                            .font(.system(size: Theme.fsCaption, weight: .medium))
                            .foregroundColor(Theme.ink3)
                            .padding(.horizontal, Theme.sp1 + 2)
                            .padding(.vertical, 1)
                            .background(Theme.cardBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        Text(hit.title)
                            .font(.system(size: Theme.fsBody))
                            .foregroundColor(Theme.ink)
                            .lineLimit(1)
                    }
                    if !hit.snippet.isEmpty {
                        Text(hit.snippet)
                            .font(.system(size: Theme.fsCaption))
                            .foregroundColor(Theme.ink3)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .light))
                    .foregroundColor(Theme.ink4)
            }
            .padding(.horizontal, Theme.sp5)
            .padding(.vertical, Theme.sp3)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("\(kindLabel(hit.kind)): \(hit.title)")
    }

    private func open(_ hit: LocalSearchIndex.LocalHit) {
        if hit.kind == "favorite",
           let fav = favorites.favorites.first(where: { $0.toolId == hit.toolId && $0.itemId == hit.itemId }),
           let detail = fav.offlineDetail {
            offlineItem = OfflineDetailIdentifiable(detail: detail)
            return
        }
        NotificationCenter.default.post(
            name: .navigateToTool,
            object: nil,
            userInfo: ["toolId": hit.toolId, "query": hit.itemId, "autoDetail": true]
        )
    }

    private func kindLabel(_ kind: String) -> String {
        switch kind {
        case "favorite": return DT.t("收藏", "Favorite")
        case "collection": return DT.t("集合", "Collection")
        case "resultset": return DT.t("结果集", "Result Set")
        default: return kind
        }
    }

    private func icon(for kind: String) -> String {
        switch kind {
        case "favorite": return "star"
        case "collection": return "folder"
        case "resultset": return "tray.full"
        default: return "doc.text"
        }
    }
}

// MARK: - OfflineDetailSheet（离线快照查看）

/// 离线详情快照的通用 sheet —— 收藏、本地搜索等离线场景复用。
struct OfflineDetailSheet: View {
    let detail: OfflineDetail

    var body: some View {
        KeyValueDetail(
            model: detail.toDetailModel(),
            accentColor: Theme.categoryColor(.localTools),
            onCopy: { Clipboard.copy($0, tip: L10n.t(.copied)) },
            onAction: { action in
                if action.kind == .export {
                    let base = action.exportFileName ?? "export"
                    let ext = action.exportExt ?? "txt"
                    let ok = ExportUtil.saveTextFile(action.payload, defaultName: base, ext: ext)
                    if ok { Clipboard.showToast(L10n.t(.exported, "\(base).\(ext)")) }
                } else {
                    Clipboard.copy(action.payload, tip: action.label)
                }
            },
            onXLink: { link in
                NotificationCenter.default.post(
                    name: .navigateToTool,
                    object: nil,
                    userInfo: ["toolId": link.toolId, "query": link.query, "autoDetail": true]
                )
            }
        )
        .frame(minWidth: 520, minHeight: 420)
    }
}

struct OfflineDetailIdentifiable: Identifiable {
    let detail: OfflineDetail
    var id: String { "\(detail.headerTitle)–\(detail.capturedAt.timeIntervalSince1970)" }
}
