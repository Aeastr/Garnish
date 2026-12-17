// Render with the recording catalogue supplied locally. See render-player.sh.
import AppKit
import Ink
import SwiftUI

struct Album: Decodable {
    struct Track: Decodable { let title: String }
    let artwork: String
    let artist: String
    let tracks: [Track]
}

struct Song {
    let album: Album
    let track: String
    let cover: NSImage
    let background: Color
    let result: Ink.Result
}

struct PlayerGrid: View {
    let songs: [Song]
    let dark: Bool

    var body: some View {
        HStack(spacing: 26) {
            column("Original", adapted: false)
            column("Ink", adapted: true)
        }
        .padding(2)
        .background(dark ? Color(.sRGB, red: 0.051, green: 0.067, blue: 0.09) : .white)
    }

    private func column(_ heading: String, adapted: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(heading).font(.system(size: 19, weight: .semibold))
                .foregroundStyle(Color(.sRGB, white: dark ? 0.93 : 0.14))
            ForEach(songs.indices, id: \.self) { index in
                let song = songs[index]
                let ratio = adapted ? song.result.ratio : song.result.originalRatio!
                HStack(spacing: 10) {
                    player(song)
                        .foregroundStyle(adapted ? song.result.color : Color.white)
                    Text(String(format: "%.2f:1", ratio))
                        .font(.system(size: 16, weight: .medium)).monospacedDigit()
                        .foregroundStyle(Color(.sRGB, white: dark ? 0.78 : 0.34))
                        .frame(width: 62, alignment: .trailing)
                }
            }
        }
    }

    private func player(_ song: Song) -> some View {
        HStack(spacing: 9) {
            Image(nsImage: song.cover).resizable().interpolation(.high)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(song.track).lineLimit(1).minimumScaleFactor(0.9).font(.system(size: 17, weight: .semibold))
                Text(song.album.artist).font(.system(size: 14, weight: .medium))
            }
            Spacer(minLength: 0)
            Image(systemName: "waveform")
            Image(systemName: "pause.fill")
            Image(systemName: "forward.fill")
        }
        .font(.system(size: 18, weight: .semibold))
        .padding(.leading, 10).padding(.trailing, 14)
        .frame(width: 294, height: 68)
        .background(song.background, in: RoundedRectangle(cornerRadius: 15))
    }
}

@main struct RenderPlayer {
    @MainActor static func main() throws {
        let source = URL(fileURLWithPath: CommandLine.arguments[1])
        let output = URL(fileURLWithPath: CommandLine.arguments[2])
        let data = try Data(contentsOf: source.appendingPathComponent("AlbumCatalog.json"))
        let albums = try JSONDecoder().decode([Album].self, from: data)
        // Flat player backgrounds chosen from the palettes of the three covers.
        struct Selection {
            let name: String
            let track: String
            let background: Color
        }
        let playlist = [
            Selection(name: "Brat", track: "360",
                      background: Color(.sRGB, red: 0.67, green: 0.91, blue: 0.16)),
            Selection(name: "ILoveMyComputer", track: "iPod Touch",
                      background: Color(.sRGB, red: 0.19, green: 0.21, blue: 0.27)),
            Selection(name: "RayOfLight", track: "Ray of Light",
                      background: Color(.sRGB, red: 0.48, green: 0.81, blue: 0.87))
        ]
        let songs = playlist.map { entry in
            let track = entry.track
            let background = entry.background
            let album = albums.first { $0.artwork == "PreviewAlbum" + entry.name }!
            precondition(album.tracks.contains { $0.title == track })
            let url = source.appendingPathComponent("AlbumArtwork.xcassets/\(album.artwork).imageset/cover.jpg")
            let cover = NSImage(contentsOf: url)!
            let result = Ink.resolve(.white, against: background, using: .strongNeutrals)!
            precondition(result.meetsTarget)
            print(track, result.originalRatio!, result.ratio)
            return Song(album: album, track: track, cover: cover, background: background, result: result)
        }
        for dark in [false, true] {
            let theme = dark ? "dark" : "light"
            let renderer = ImageRenderer(content: PlayerGrid(songs: songs, dark: dark))
            renderer.scale = 2
            let bitmap = NSBitmapImageRep(cgImage: renderer.cgImage!)
            let file = output.appendingPathComponent("dynamic-\(theme).png")
            try bitmap.representation(using: .png, properties: [:])!.write(to: file)
        }
    }
}
