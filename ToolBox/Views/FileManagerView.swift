import SwiftUI
import UniformTypeIdentifiers

struct FileManagerView: View {
    @EnvironmentObject var store: FileStore
    @State private var showCreateFolder = false
    @State private var folderName = ""
    @State private var showImportPicker = false
    @State private var renameTarget: FileItem?
    @State private var renameText = ""
    @State private var exportURL: URL?
    @State private var showShare = false
    @State private var selection = Set<FileItem.ID>()

    var body: some View {
        NavigationStack {
            Group {
                if store.files.isEmpty {
                    emptyState
                } else {
                    fileList
                }
            }
            .navigationTitle(currentTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showCreateFolder) { createFolderSheet }
            .sheet(isPresented: $showImportPicker) {
                DocumentPicker(isExport: false) { urls in
                    store.importFiles(from: urls)
                }
            }
            .sheet(isPresented: $showShare) {
                if let url = exportURL {
                    ShareSheet(items: [url])
                }
            }
            .alert("重命名", isPresented: Binding(
                get: { renameTarget != nil },
                set: { if !$0 { renameTarget = nil } }
            )) {
                TextField("新名称", text: $renameText)
                Button("取消", role: .cancel) { renameTarget = nil }
                Button("确定") {
                    if let item = renameTarget { store.rename(item, to: renameText) }
                    renameTarget = nil
                }
            }
        }
        .onAppear { store.refresh() }
    }

    // MARK: - 标题
    private var currentTitle: String {
        store.currentDirectory == store.rootDirectory
            ? "文件管理"
            : store.currentDirectory.lastPathComponent
    }

    // MARK: - 空状态
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder")
                .font(.system(size: 64))
                .foregroundStyle(.blue)
            Text("这个文件夹是空的")
                .font(.title2.bold())
            Text("点右上角导入文件,\n或新建一个文件夹")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    // MARK: - 文件列表
    private var fileList: some View {
        List {
            ForEach(store.files) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.iconName)
                        .font(.title2)
                        .foregroundStyle(item.iconColor)
                        .frame(width: 30)

                    if item.isDirectory {
                        Button {
                            store.navigate(to: item.url)
                        } label: {
                            HStack {
                                Text(item.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing) {
                            deleteButton(for: item)
                            renameButton(for: item)
                        }
                    } else {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                Text(item.sizeText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                exportURL = item.url
                                showShare = true
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                                    .foregroundStyle(.blue)
                            }
                            .buttonStyle(.borderless)
                        }
                        .swipeActions(edge: .trailing) {
                            deleteButton(for: item)
                            renameButton(for: item)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .onDelete { store.delete(at: $0) }

            Section {
                Text("共 \(store.files.count) 项 · 本目录 \(store.totalUsage)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
    }

    // MARK: - 滑动操作按钮
    private func deleteButton(for item: FileItem) -> some View {
        Button(role: .destructive) {
            store.delete(item)
        } label: {
            Label("删除", systemImage: "trash")
        }
    }

    private func renameButton(for item: FileItem) -> some View {
        Button {
            renameTarget = item
            renameText = item.name
        } label: {
            Label("重命名", systemImage: "pencil")
        }
        .tint(.orange)
    }

    // MARK: - 工具栏
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            if store.canGoBack {
                Button {
                    store.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                }
            }
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                Button {
                    folderName = ""
                    showCreateFolder = true
                } label: {
                    Label("新建文件夹", systemImage: "folder.badge.plus")
                }
                Button {
                    showImportPicker = true
                } label: {
                    Label("导入文件", systemImage: "square.and.arrow.down")
                }
                Button {
                    store.goRoot()
                } label: {
                    Label("回到根目录", systemImage: "house")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title2)
            }
        }
    }

    // MARK: - 新建文件夹弹窗
    private var createFolderSheet: some View {
        NavigationStack {
            Form {
                TextField("文件夹名称", text: $folderName)
            }
            .navigationTitle("新建文件夹")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { showCreateFolder = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("创建") {
                        store.createFolder(name: folderName)
                        showCreateFolder = false
                    }
                    .disabled(folderName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - 系统文件选择器(导入 / 导出)
struct DocumentPicker: UIViewControllerRepresentable {
    let isExport: Bool
    var onPick: (([URL]) -> Void)?

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let vc: UIDocumentPickerViewController
        if isExport {
            vc = UIDocumentPickerViewController(forExporting: [])
        } else {
            vc = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: false)
            vc.allowsMultipleSelection = true
        }
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var onPick: (([URL]) -> Void)?
        init(onPick: (([URL]) -> Void)?) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick?(urls)
        }
    }
}

// MARK: - 分享面板
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
