import WidgetKit
import SwiftUI

private let appGroupId = "group.com.dotdesk.dotDesk"
private let payloadKey = "dotdesk_widget_payload"

struct DeskWidgetPayload: Codable {
    let version: Int?
    let roomCode: String?
    let deskTitle: String
    let headlineNote: String
    let theme: DeskWidgetTheme
    let slots: [DeskWidgetSlot]

    static let placeholder = DeskWidgetPayload(
        version: 1,
        roomCode: "DOT-0000",
        deskTitle: "도트책상",
        headlineNote: "앱에서 16×16 도트를 올려봐요!",
        theme: DeskWidgetTheme(
            id: "warmWood",
            name: "따뜻한 원목",
            wallTop: "#FFF4E0",
            wallBottom: "#FCE7C6",
            deskTop: "#D99B66",
            deskEdge: "#B37442",
            accent: "#E06D53",
            text: "#3E2723",
            badgeBg: "#FFFAF0"
        ),
        slots: []
    )
}

struct DeskWidgetTheme: Codable {
    let id: String
    let name: String
    let wallTop: String
    let wallBottom: String
    let deskTop: String
    let deskEdge: String
    let accent: String
    let text: String
    let badgeBg: String
}

struct DeskWidgetSlot: Codable, Identifiable {
    let slotIndex: Int
    let name: String
    let note: String
    let placedByName: String
    let reaction: String
    let pixels: [String]

    var id: Int { slotIndex }
}

struct DotDeskEntry: TimelineEntry {
    let date: Date
    let payload: DeskWidgetPayload
}

struct DotDeskProvider: TimelineProvider {
    func placeholder(in context: Context) -> DotDeskEntry {
        DotDeskEntry(date: Date(), payload: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (DotDeskEntry) -> Void) {
        completion(DotDeskEntry(date: Date(), payload: loadPayload()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DotDeskEntry>) -> Void) {
        let cached = loadPayload()
        guard let defaults = UserDefaults(suiteName: appGroupId),
              defaults.bool(forKey: "dotdesk_is_paired"),
              let roomCode = defaults.string(forKey: "dotdesk_room_code"), !roomCode.isEmpty,
              let supabaseUrl = defaults.string(forKey: "dotdesk_supabase_url"), !supabaseUrl.isEmpty,
              let supabaseKey = defaults.string(forKey: "dotdesk_supabase_key"), !supabaseKey.isEmpty else {
            let entry = DotDeskEntry(date: Date(), payload: cached)
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
            return
        }

        let myName = defaults.string(forKey: "dotdesk_my_name") ?? "나"
        let partnerName = defaults.string(forKey: "dotdesk_partner_name") ?? "짝꿍"

        fetchFreshPayloadFromSupabase(
            supabaseUrl: supabaseUrl,
            supabaseKey: supabaseKey,
            roomCode: roomCode,
            myName: myName,
            partnerName: partnerName
        ) { freshPayload in
            let resolved = freshPayload ?? cached
            if let fresh = freshPayload,
               let encoded = try? JSONEncoder().encode(fresh),
               let rawString = String(data: encoded, encoding: .utf8) {
                defaults.set(rawString, forKey: payloadKey)
            }
            let entry = DotDeskEntry(date: Date(), payload: resolved)
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        }
    }

    private func loadPayload() -> DeskWidgetPayload {
        guard let defaults = UserDefaults(suiteName: appGroupId),
              let raw = defaults.string(forKey: payloadKey),
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(DeskWidgetPayload.self, from: data) else {
            return .placeholder
        }
        return decoded
    }

    private func fetchFreshPayloadFromSupabase(
        supabaseUrl: String,
        supabaseKey: String,
        roomCode: String,
        myName: String,
        partnerName: String,
        completion: @escaping (DeskWidgetPayload?) -> Void
    ) {
        let trimmedBase = supabaseUrl.hasSuffix("/") ? String(supabaseUrl.dropLast()) : supabaseUrl
        guard let encodedRoom = roomCode.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "\(trimmedBase)/rest/v1/desk_rooms?room_code=eq.\(encodedRoom)&select=state_json,updated_at&limit=1") else {
            completion(nil)
            return
        }

        var request = URLRequest(url: url, timeoutInterval: 5.0)
        request.httpMethod = "GET"
        request.setValue(supabaseKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(supabaseKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { data, response, error in
            guard error == nil,
                  let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let data = data,
                  let rows = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
                  let first = rows.first,
                  let stateJson = first["state_json"] as? [String: Any] else {
                completion(nil)
                return
            }

            let themeId = (stateJson["themeId"] as? String) ?? "warmWood"
            let headlineNote = (stateJson["lastHeadlineNote"] as? String) ?? "도트 책상을 눌러 물건을 올려봐요!"
            let slotsDict = (stateJson["slots"] as? [String: Any]) ?? [:]
            var parsedSlots: [DeskWidgetSlot] = []

            for slotIdx in 0..<6 {
                guard let item = slotsDict[String(slotIdx)] as? [String: Any],
                      let sprite = item["sprite"] as? [String: Any] else {
                    continue
                }
                let rawPixels = (sprite["pixels"] as? [NSNumber]) ?? []
                var hexPixels: [String] = []
                hexPixels.reserveCapacity(256)
                for p in 0..<min(rawPixels.count, 256) {
                    let argb = rawPixels[p].int64Value
                    if argb == 0 {
                        hexPixels.append("")
                    } else {
                        let rgb = argb & 0x00FFFFFF
                        hexPixels.append(String(format: "#%06X", rgb))
                    }
                }
                while hexPixels.count < 256 {
                    hexPixels.append("")
                }

                parsedSlots.append(
                    DeskWidgetSlot(
                        slotIndex: slotIdx,
                        name: (sprite["name"] as? String) ?? "",
                        note: (item["note"] as? String) ?? "",
                        placedByName: (item["placedByName"] as? String) ?? "",
                        reaction: (item["reaction"] as? String) ?? "",
                        pixels: hexPixels
                    )
                )
            }

            let payload = DeskWidgetPayload(
                version: 1,
                roomCode: roomCode,
                deskTitle: "\(myName) ♥ \(partnerName)",
                headlineNote: headlineNote,
                theme: themeSpec(for: themeId),
                slots: parsedSlots
            )
            completion(payload)
        }.resume()
    }

    private func themeSpec(for themeId: String) -> DeskWidgetTheme {
        switch themeId {
        case "creamMilk":
            return DeskWidgetTheme(id: themeId, name: "몽글 크림", wallTop: "#FFF0F5", wallBottom: "#FFE4EE", deskTop: "#FFFBF4", deskEdge: "#EBD9C5", accent: "#EC5B8A", text: "#4A2C3A", badgeBg: "#FFFFFF")
        case "midnightNeon":
            return DeskWidgetTheme(id: themeId, name: "새벽 네온", wallTop: "#1A1B3A", wallBottom: "#282452", deskTop: "#37325E", deskEdge: "#231F42", accent: "#4BE8C8", text: "#F5F3FF", badgeBg: "#2B2754")
        case "picnicGrass":
            return DeskWidgetTheme(id: themeId, name: "초록 피크닉", wallTop: "#DFF4FF", wallBottom: "#C7ECFF", deskTop: "#91D18B", deskEdge: "#69AE64", accent: "#F28B30", text: "#234022", badgeBg: "#F7FFF5")
        case "cherryBlossom":
            return DeskWidgetTheme(id: themeId, name: "벚꽃 봄날", wallTop: "#FFE5EE", wallBottom: "#FFD1E1", deskTop: "#F5DFC8", deskEdge: "#D9B89A", accent: "#E84A7F", text: "#4A2535", badgeBg: "#FFF8FA")
        case "retroGameboy":
            return DeskWidgetTheme(id: themeId, name: "레트로 게임보이", wallTop: "#CADC9F", wallBottom: "#BACF8A", deskTop: "#8BAC0F", deskEdge: "#306230", accent: "#0F380F", text: "#0F380F", badgeBg: "#D9E6B8")
        default:
            return DeskWidgetTheme(id: "warmWood", name: "따뜻한 원목", wallTop: "#FFF4E0", wallBottom: "#FCE7C6", deskTop: "#D99B66", deskEdge: "#B37442", accent: "#E06D53", text: "#3E2723", badgeBg: "#FFFAF0")
        }
    }
}

struct PixelSpriteCanvas: View {
    let pixels: [String]

    var body: some View {
        Canvas { context, size in
            let cellW = size.width / 16.0
            let cellH = size.height / 16.0
            for index in 0..<min(pixels.count, 256) {
                let hex = pixels[index]
                if hex.isEmpty { continue }
                let x = CGFloat(index % 16) * cellW
                let y = CGFloat(index / 16) * cellH
                let rect = CGRect(x: x, y: y, width: cellW + 0.35, height: cellH + 0.35)
                context.fill(Path(rect), with: .color(Color(hex: hex)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct DotDeskWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: DotDeskEntry

    var body: some View {
        let theme = entry.payload.theme
        let maxItems = family == .systemSmall ? 2 : 6
        let visibleSlots = Array(entry.payload.slots.prefix(maxItems))
        let useTwoRows = family != .systemSmall && visibleSlots.count > 4

        VStack(spacing: 0) {
            // Wall + Note header
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 9))
                        .foregroundColor(Color(hex: theme.accent))
                    Text(entry.payload.deskTitle)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(Color(hex: theme.accent))
                        .lineLimit(1)
                    Spacer()
                }
                Text(entry.payload.headlineNote)
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundColor(Color(hex: theme.text))
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(hex: theme.wallTop))

            // Desk surface with crisp 16x16 pixel items (supports up to 6 slots)
            ZStack {
                Color(hex: theme.deskTop)
                if visibleSlots.isEmpty {
                    Text("도트를 올려보세요 ✨")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: theme.text))
                } else if useTwoRows {
                    let topRow = Array(visibleSlots.prefix(3))
                    let bottomRow = Array(visibleSlots.dropFirst(3))
                    VStack(spacing: 4) {
                        HStack(spacing: 18) {
                            ForEach(topRow) { slot in
                                slotItemView(slot: slot, size: 34, textColor: Color(hex: theme.text), compact: true)
                            }
                        }
                        HStack(spacing: 18) {
                            ForEach(bottomRow) { slot in
                                slotItemView(slot: slot, size: 34, textColor: Color(hex: theme.text), compact: true)
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                } else {
                    HStack(spacing: family == .systemSmall ? 10 : 14) {
                        ForEach(visibleSlots) { slot in
                            slotItemView(
                                slot: slot,
                                size: family == .systemSmall ? 46 : 54,
                                textColor: Color(hex: theme.text),
                                compact: false
                            )
                        }
                    }
                    .padding(.horizontal, 10)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 3D Desk front lip
            Rectangle()
                .fill(Color(hex: theme.deskEdge))
                .frame(height: 10)
        }
        .widgetBackground(Color(hex: theme.wallTop))
    }

    @ViewBuilder
    private func slotItemView(slot: DeskWidgetSlot, size: CGFloat, textColor: Color, compact: Bool) -> some View {
        VStack(spacing: 1) {
            ZStack(alignment: .topTrailing) {
                PixelSpriteCanvas(pixels: slot.pixels)
                    .frame(width: size, height: size)
                if !slot.reaction.isEmpty {
                    Text(slot.reaction)
                        .font(.system(size: compact ? 9 : 11))
                        .offset(x: 4, y: -3)
                }
            }
            if !compact {
                Text(slot.name)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(textColor)
                    .lineLimit(1)
            }
        }
    }
}

struct DotDeskWidget: Widget {
    let kind: String = "DotDeskWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DotDeskProvider()) { entry in
            DotDeskWidgetView(entry: entry)
        }
        .configurationDisplayName("도트책상")
        .description("상대방이 몰래 올려둔 16×16 도트 물건을 홈 화면에서 바로 보세요.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

@main
struct DotDeskWidgetBundle: WidgetBundle {
    var body: some Widget {
        DotDeskWidget()
    }
}

private extension View {
    @ViewBuilder
    func widgetBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(color, for: .widget)
        } else {
            background(color)
        }
    }
}

private extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}
