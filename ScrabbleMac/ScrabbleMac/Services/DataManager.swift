import Foundation

class DataManager {
    static let shared = DataManager()

    let appSupportDirectory: URL
    let dataDirectory: URL

    private init() {
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        appSupportDirectory = appSupport.appendingPathComponent("Nigel", isDirectory: true)
        dataDirectory = appSupportDirectory.appendingPathComponent("data", isDirectory: true)
    }

    func initializeData() throws {
        let fileManager = FileManager.default

        if !fileManager.fileExists(atPath: dataDirectory.path) {
            try fileManager.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        }

        try copyResourceIfNeeded(resource: "standard", extension: "txt", toSubdirectory: "layouts")
        try copyResourceIfNeeded(resource: "english", extension: "csv", toSubdirectory: "letterdistributions")
        try copyResourceIfNeeded(resource: "CSW21_words", extension: "txt", toSubdirectory: nil)
    }

    func getWordListURL() -> URL {
        return dataDirectory.appendingPathComponent("CSW21_words.txt")
    }

    func getLayoutsDirectory() -> URL {
        return dataDirectory.appendingPathComponent("layouts", isDirectory: true)
    }

    func getLetterDistributionsDirectory() -> URL {
        return dataDirectory.appendingPathComponent("letterdistributions", isDirectory: true)
    }

    func getDataPath() -> String {
        return dataDirectory.path
    }

    private func copyResourceIfNeeded(resource: String, extension ext: String, toSubdirectory subdir: String?) throws {
        let fileManager = FileManager.default

        guard let sourceURL = Bundle.main.url(forResource: resource, withExtension: ext) else {
            throw DataManagerError.resourceNotFound("\(resource).\(ext)")
        }

        let destinationDir: URL
        if let subdir = subdir {
            destinationDir = dataDirectory.appendingPathComponent(subdir, isDirectory: true)
        } else {
            destinationDir = dataDirectory
        }

        if !fileManager.fileExists(atPath: destinationDir.path) {
            try fileManager.createDirectory(at: destinationDir, withIntermediateDirectories: true)
        }

        let destinationURL = destinationDir.appendingPathComponent("\(resource).\(ext)")

        if !fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.copyItem(at: sourceURL, to: destinationURL)
        }
    }

    enum DataManagerError: Error {
        case resourceNotFound(String)
        case copyFailed(String)
    }
}