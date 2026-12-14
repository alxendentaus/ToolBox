import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// 沙盒文件管理器:根目录固定在 Documents 下。
/// 支持浏览、新建文件夹、重命名、删除、复制/移动、导入导出。
final class FileStore: ObservableObject {
    @Published var currentDirectory: URL
    @Published var files: [FileItem] = []
    @Published var navigationPath: [URL] = []

    /// 用户可在"文件"App 中看到的 App 文档目录
    let rootDirectory: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        self.rootDirectory = docs
        self.currentDirectory = docs
        refresh()
    }

    // MARK: - 浏览

    func refresh() {
        var items: [FileItem] = []
        do {
            let contents = try FileManager.default.contentsOfDirectory(
                at: currentDirectory,
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .creationDateKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
            for url in contents {
                items.append(FileItem(url: url))
            }
        } catch {
            print("读取目录失败: \(error)")
        }
        items.sort {
            if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
        files = items
    }

    func navigate(to url: URL) {
        navigationPath.append(currentDirectory)
        currentDirectory = url
        refresh()
    }

    func goBack() {
        guard let prev = navigationPath.popLast() else { return }
        currentDirectory = prev
        refresh()
    }

    var canGoBack: Bool { !navigationPath.isEmpty }

    func goRoot() {
        navigationPath.removeAll()
        currentDirectory = rootDirectory
        refresh()
    }

    // MARK: - 新建 / 重命名 / 删除

    func createFolder(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let target = currentDirectory.appendingPathComponent(trimmed, isDirectory: true)
        guard !FileManager.default.fileExists(atPath: target.path) else { return }
        do {
            try FileManager.default.createDirectory(at: target, withIntermediateDirectories: false)
            refresh()
        } catch {
            print("新建文件夹失败: \(error)")
        }
    }

    func rename(_ item: FileItem, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        let target = item.url.deletingLastPathComponent().appendingPathComponent(trimmed)
        guard !FileManager.default.fileExists(atPath: target.path) else { return }
        do {
            try FileManager.default.moveItem(at: item.url, to: target)
            refresh()
        } catch {
            print("重命名失败: \(error)")
        }
    }

    func delete(_ item: FileItem) {
        do {
            try FileManager.default.removeItem(at: item.url)
            refresh()
        } catch {
            print("删除失败: \(error)")
        }
    }

    func delete(at offsets: IndexSet) {
        for i in offsets where files.indices.contains(i) {
            delete(files[i])
        }
    }

    // MARK: - 复制 / 移动

    /// 把来源项放入当前目录。move=true 为移动,false 为复制。
    func place(_ source: URL, move: Bool) {
        let dest = uniqueDestination(for: source.lastPathComponent, in: currentDirectory)
        do {
            if move {
                try FileManager.default.moveItem(at: source, to: dest)
            } else {
                try FileManager.default.copyItem(at: source, to: dest)
            }
            refresh()
        } catch {
            print("\(move ? "移动" : "复制")失败: \(error)")
        }
    }

    private func uniqueDestination(for name: String, in dir: URL) -> URL {
        var candidate = dir.appendingPathComponent(name)
        if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
        let ext = candidate.pathExtension
        let base = ext.isEmpty ? name : (name as NSString).deletingPathExtension
        var i = 2
        while true {
            let newName = ext.isEmpty ? "\(base) \(i)" : "\(base) \(i).\(ext)"
            candidate = dir.appendingPathComponent(newName)
            if !FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            i += 1
        }
    }

    // MARK: - 导入(从系统"文件"App)

    /// 把外部选中的文件security-scoped 读取后复制进当前目录
    func importFiles(from urls: [URL]) {
        for url in urls {
            let shouldStop = url.startAccessingSecurityScopedResource()
            defer { if shouldStop { url.stopAccessingSecurityScopedResource() } }
            place(url, move: false)
        }
    }

    var totalUsage: String {
        let used = files.reduce(Int64(0)) { $0 + $1.size }
        return ByteCountFormatter.string(fromByteCount: used, countStyle: .file)
    }
}

/// 文件条目模型
struct FileItem: Identifiable, Equatable {
    let id = UUID()
    let url: URL
    let name: String
    let isDirectory: Bool
    let size: Int64
    let createdAt: Date?
    let modifiedAt: Date?

    init(url: URL) {
        self.url = url
        self.name = url.lastPathComponent
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .creationDateKey, .contentModificationDateKey])
        self.isDirectory = values?.isDirectory ?? false
        self.size = Int64(values?.fileSize ?? 0)
        self.createdAt = values?.creationDate
        self.modifiedAt = values?.contentModificationDate
    }

    var iconName: String {
        if isDirectory { return "folder.fill" }
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg", "png", "gif", "heic", "webp": return "photo"
        case "mp4", "mov", "avi", "mkv": return "video"
        case "mp3", "wav", "aac", "m4a", "flac": return "music.note"
        case "pdf": return "doc.fill"
        case "txt", "md", "docx", "pages": return "doc.text.fill"
        case "zip", "rar", "7z": return "archivebox.fill"
        default: return "doc.fill"
        }
    }

    var iconColor: Color {
        if isDirectory { return .blue }
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg", "png", "gif", "heic", "webp": return .green
        case "mp4", "mov", "avi", "mkv": return .purple
        case "mp3", "wav", "aac", "m4a", "flac": return .pink
        case "zip", "rar", "7z": return .orange
        default: return .gray
        }
    }

    var sizeText: String {
        isDirectory ? "--" : ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}
