import SwiftUI
import UIKit

@main
struct PromptKitApp: App {
    var body: some Scene {
        WindowGroup { Composer() }
    }
}

private struct Composer: View {
    @Environment(\.openURL) private var openURL
    @AppStorage("history.v1") private var archive = Data()
    @State private var draft = Draft()
    @State private var showingHistory = false
    @State private var openFailed = false
    @State private var notice = ""

    private var history: History? {
        if archive.isEmpty { return History() }
        return try? JSONDecoder().decode(History.self, from: archive)
    }

    var body: some View {
        let prompt = draft.prompt
        NavigationStack {
            Form {
                Section("画面") {
                    TextField("例：橘猫坐在窗边，夕阳", text: $draft.text, axis: .vertical)
                        .lineLimit(2...5)
                }
                Section {
                    picker("风格", Draft.styles, $draft.style)
                    picker("镜头", Draft.cameras, $draft.camera)
                    picker("光线", Draft.lights, $draft.light)
                    picker("质量", Draft.qualities, $draft.quality)
                }
                Section("提示词") {
                    if prompt.isEmpty {
                        Text(draft.text.isEmpty ? "输入描述，自动生成" : "未匹配，试试英文")
                            .foregroundStyle(.secondary)
                    } else {
                        Text(prompt).textSelection(.enabled)
                        if !draft.unmatchedText.isEmpty {
                            Text("未识别：\(draft.unmatchedText)")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        HStack {
                            Button("复制") { copy(prompt) }
                            Spacer()
                            Button("保存") { save() }
                        }
                        .buttonStyle(.borderless)
                    }
                }
                Section("负面词") {
                    TextField("英文负面词", text: $draft.negative, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("复制负面词") { copy(draft.negative) }
                        .disabled(draft.negative.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("PromptKit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("重置") { draft = Draft() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("历史") { showingHistory = true }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    copy(prompt)
                    if let url = URL(string: "drawthings://") {
                        openURL(url) { accepted in
                            if !accepted { openFailed = true }
                        }
                    }
                } label: {
                    Label("复制并打开 Draw Things", systemImage: "arrow.up.forward.app")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(prompt.isEmpty)
                .padding()
                .background(.bar)
            }
            .overlay(alignment: .top) {
                if !notice.isEmpty {
                    Text(notice).font(.callout).padding(10).background(.regularMaterial, in: Capsule())
                        .allowsHitTesting(false)
                }
            }
            .task(id: notice) {
                guard !notice.isEmpty else { return }
                try? await Task.sleep(for: .seconds(1.3))
                if !Task.isCancelled { notice = "" }
            }
            .alert("无法打开 Draw Things", isPresented: $openFailed) {
                Button("好", role: .cancel) {}
            } message: { Text("已复制，请手动粘贴。") }
            .sheet(isPresented: $showingHistory) { historyView }
        }
        .tint(.indigo)
    }

    private func picker(_ title: String, _ options: [String], _ selection: Binding<String>) -> some View {
        Picker(title, selection: selection) {
            Text("无").tag("")
            ForEach(options, id: \.self) { Text($0).tag($0) }
        }
    }

    private var historyView: some View {
        let entries = history?.items ?? []
        return NavigationStack {
            List {
                ForEach(entries, id: \.self) { item in
                    Button {
                        draft = item
                        showingHistory = false
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.text).lineLimit(1)
                            Text(item.prompt).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                }
                .onDelete { offsets in
                    guard var updated = history else {
                        notice = "历史无法读取，已保留原数据"
                        return
                    }
                    updated.items.remove(atOffsets: offsets)
                    store(updated)
                }
            }
            .overlay {
                if entries.isEmpty {
                    ContentUnavailableView(history == nil ? "历史无法读取" : "暂无历史", systemImage: "clock")
                }
            }
            .navigationTitle("历史")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("完成") { showingHistory = false } }
        }
    }

    private func copy(_ text: String) {
        UIPasteboard.general.string = text
        notice = "已复制"
        if !draft.prompt.isEmpty { save(message: "已复制") }
    }

    private func save(message: String = "已保存") {
        guard var updated = history else {
            notice = "历史无法读取，已保留原数据"
            return
        }
        updated.save(draft)
        if store(updated) { notice = message }
    }

    @discardableResult
    private func store(_ updated: History) -> Bool {
        guard let data = try? JSONEncoder().encode(updated) else {
            notice = "历史未保存"
            return false
        }
        archive = data
        return true
    }
}
