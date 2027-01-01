// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — extra tools: staged changes list, appearance.
// Settings-style grouped lists; Liquid Glass from the system bars and
// the .glass / .glassProminent button styles.
import SwiftUI
import UIKit

// MARK: - Accent color

enum AccentChoice: String, CaseIterable {
    case cyan, orange, pink, green, purple
    var color: Color {
        switch self {
        // Deeper than system cyan so info icons/links pass contrast on white.
        case .cyan: return Color(red: 0.0, green: 0.52, blue: 0.78)
        case .orange: return .orange
        case .pink: return .pink
        case .green: return .green
        case .purple: return .purple
        }
    }
    var label: String {
        switch self {
        case .cyan: return L("シアン")
        case .orange: return L("オレンジ")
        case .pink: return L("ピンク")
        case .green: return L("グリーン")
        case .purple: return L("パープル")
        }
    }
}


struct AppearanceView: View {
    // The checkmark follows local state, not @AppStorage.
    // ContentView also observes "poth0le.accent" to tint the
    // whole UI, and with both views reading the same key this
    // view's @AppStorage value went stale after the first
    // change: the tint changed on every tap, but the checkmark
    // stayed on the previously chosen colour. Writing the
    // default still updates ContentView's tint, and @State
    // always redraws these rows.
    @State private var selectedRaw =
        UserDefaults.standard.string(forKey: "poth0le.accent")
        ?? AccentChoice.cyan.rawValue
    var body: some View {
        List {
            Section {
                ForEach(AccentChoice.allCases, id: \.rawValue) { choice in
                    Button {
                        selectedRaw = choice.rawValue
                        UserDefaults.standard.set(choice.rawValue,
                                                  forKey: "poth0le.accent")
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 1))
                                .foregroundStyle(.clear)
                                .frame(width: DS.rowIcon, height: DS.rowIcon)
                                .accentDisc(color: choice.color)
                                .accessibilityHidden(true)
                            Text(choice.label).foregroundStyle(.primary)
                            Spacer()
                            if selectedRaw == choice.rawValue {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(
                        selectedRaw == choice.rawValue ? .isSelected : [])
                }
            } header: {
                Text(L("アクセントカラー"))
            } footer: {
                Text(L("タブやボタンの色が変わります。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("外観"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Staged changes

struct StagedChangesView: View {
    @EnvironmentObject var store: Store
    private var keys: [String] { store.staged.keys.sorted() }
    private var shareText: String {
        // Identity keys never leave the device, even in a shared list.
        var lines: [String] = []
        if let islandRender = store.stagedIslandRender {
            lines.append(CL("Dynamic Islandを常に描画 → \(islandRender ? "オン" : "オフ")",
                            "Always Render Dynamic Island → \(islandRender ? "On" : "Off")",
                            "始终绘制Dynamic Island → \(islandRender ? "开" : "关")",
                            "Dibujar siempre Dynamic Island → \(islandRender ? "Activado" : "Desactivado")"))
        }
        lines += keys.filter { !Store.identityKeys.contains($0) }.map { key in
            let name = KnownKeys.names[key].map { "\($0) " } ?? ""
            switch store.staged[key] {
            case .set(let v):
                return "\(name)[\(key)] \(Store.describeWithKind(store.extra[key])) → \(Store.describeWithKind(v))"
            case .remove:
                return L("\(name)[\(key)] \(Store.describeWithKind(store.extra[key])) → 削除")
            case nil:
                return key
            }
        }
        return lines.joined(separator: "\n")
    }
    var body: some View {
        List {
            if keys.isEmpty && store.stagedIslandRender == nil {
                Section {
                    ContentUnavailableView(L("予約中の変更はありません"),
                                           systemImage: "arrow.left.arrow.right",
                                           description: Text(L("プリセットやキー編集で変更を予約すると、ここに変更の一覧が出ます。")))
                        .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    ShareLink(item: shareText) {
                        Label(L("変更の一覧を共有"), systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { store.clearStaged() } label: {
                        Label(L("予約をすべて取り消す"), systemImage: "arrow.uturn.backward")
                    }
                } footer: {
                    Text(L("\(store.stagedCount) 件を予約中。共有に識別子は含まれません。"))
                }
                Section {
                    if let islandRender = store.stagedIslandRender {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            VStack(alignment: .leading, spacing: DS.textSpacing) {
                                Text(L("Dynamic Islandを常に描画"))
                                Text(CL(islandRender ? "オンにします" : "オフにします",
                                        islandRender ? "Turn On" : "Turn Off",
                                        islandRender ? "开启" : "关闭",
                                        islandRender ? "Activar" : "Desactivar"))
                                    .font(.footnote.bold())
                            }
                            Spacer(minLength: 0)
                            Button(role: .destructive) {
                                store.stagedIslandRender = nil
                            } label: {
                                Image(systemName: "arrow.uturn.backward")
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L("この変更を取り消す"))
                        }
                        .padding(.vertical, 2)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                store.stagedIslandRender = nil
                            } label: {
                                Label(L("取り消す"), systemImage: "arrow.uturn.backward")
                            }
                        }
                    }
                    ForEach(keys, id: \.self) { key in
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            if let name = KnownKeys.names[key] {
                                Text(name)
                            }
                            Text(key).font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary).lineLimit(1)
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(Store.describeWithKind(store.extra[key]))
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Image(systemName: "arrow.right").font(.caption)
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                                Text(newDescription(key)).font(.footnote.bold())
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                Button(role: .destructive) {
                                    store.unstage(key)
                                } label: {
                                    Image(systemName: "arrow.uturn.backward")
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(L("この変更を取り消す"))
                            }
                        }
                        .padding(.vertical, 2)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                store.unstage(key)
                            } label: {
                                Label(L("取り消す"), systemImage: "arrow.uturn.backward")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("変更の一覧"))
        .navigationBarTitleDisplayMode(.inline)
    }
    private func newDescription(_ key: String) -> String {
        switch store.staged[key] {
        case .set(let v): return Store.describeWithKind(v)
        case .remove: return L("削除")
        case nil: return "—"
        }
    }
}

