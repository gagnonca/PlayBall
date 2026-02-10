//
//  MascotImageStore.swift
//  PlayBall
//

import UIKit

final class MascotImageStore {
    static let shared = MascotImageStore()

    private let mascotsDirectory: URL

    private init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        mascotsDirectory = documents.appendingPathComponent("mascots", isDirectory: true)
        try? FileManager.default.createDirectory(at: mascotsDirectory, withIntermediateDirectories: true)
    }

    func imageURL(for teamID: UUID) -> URL {
        mascotsDirectory.appendingPathComponent("\(teamID.uuidString).jpg")
    }

    func hasImage(for teamID: UUID) -> Bool {
        FileManager.default.fileExists(atPath: imageURL(for: teamID).path)
    }

    func loadImage(for teamID: UUID) -> UIImage? {
        let url = imageURL(for: teamID)
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    @discardableResult
    func saveImage(from temporaryURL: URL, for teamID: UUID) -> Bool {
        guard let image = UIImage(contentsOfFile: temporaryURL.path),
              let data = image.jpegData(compressionQuality: 0.85) else { return false }
        do {
            try data.write(to: imageURL(for: teamID), options: .atomic)
            return true
        } catch {
            return false
        }
    }

    func deleteImage(for teamID: UUID) {
        let url = imageURL(for: teamID)
        try? FileManager.default.removeItem(at: url)
    }
}
