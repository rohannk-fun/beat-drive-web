import Foundation
import MusicKit

@MainActor
final class BeatDriveMusicKitService {
    static let shared = BeatDriveMusicKitService()
    private let player = ApplicationMusicPlayer.shared
    private(set) var authorized = false

    func requestAuthorization() async -> String {
        let status = await MusicAuthorization.request()
        authorized = status == .authorized
        return authorized ? "authorized" : "denied"
    }

    func searchCatalog(term: String) async throws -> [[String: String]] {
        guard authorized else { throw MusicBridgeError.notAuthorized }
        var request = MusicCatalogSearchRequest(term: term, types: [Song.self])
        request.limit = 20
        let response = try await request.response()
        return response.songs.map { song in
            ["id": song.id.rawValue, "title": song.title, "artist": song.artistName,
             "album": song.albumTitle ?? "", "duration": String(song.duration ?? 0),
             "artwork": song.artwork?.url(width: 512, height: 512)?.absoluteString ?? ""]
        }
    }

    func playCatalogSong(id: String) async throws {
        guard authorized else { throw MusicBridgeError.notAuthorized }
        let request = MusicCatalogResourceRequest<Song>(matching: \.id, equalTo: MusicItemID(id))
        let response = try await request.response()
        guard let song = response.items.first else { throw MusicBridgeError.notFound }
        player.queue = .init(for: [song])
        try await player.play()
    }
    func play() async throws { try await player.play() }
    func pause() { player.pause() }
    func skipNext() async throws { try await player.skipToNextEntry() }
    func skipPrevious() async throws { try await player.skipToPreviousEntry() }
    var playbackTime: TimeInterval { player.playbackTime }
    var isPlaying: Bool { player.state.playbackStatus == .playing }
    var currentTitle: String { player.queue.currentEntry?.title ?? "" }
}
enum MusicBridgeError: Error { case notAuthorized, notFound }
