import SwiftUI

enum Example: String, CaseIterable {
    case calendar = "Calendar event"
    case status = "Order status"
    case filter = "Selected filter"
    case player = "Music player"
    case avatar = "Contact avatar"
    case project = "Project card"
    case checkout = "Checkout button"
    case notification = "Notification"
    case brand = "Brand colour"

    var label: String {
        switch self {
        case .calendar: "Studio visit"
        case .status: "Delivered"
        case .filter: "Photos"
        case .player: "Midnight radio"
        case .avatar: "MK"
        case .project: "Field notes"
        case .checkout: "Pay £24.00"
        case .notification: "Backup complete"
        case .brand: "Go Pro"
        }
    }

    var symbol: String {
        switch self {
        case .calendar: "calendar"
        case .status: "checkmark.circle.fill"
        case .filter: "checkmark"
        case .player: "waveform"
        case .avatar: "person.crop.circle.fill"
        case .project: "folder.fill"
        case .checkout: "lock.fill"
        case .notification: "icloud.fill"
        case .brand: "sparkles"
        }
    }

    var background: Color {
        switch self {
        case .calendar: Color(.sRGB, red: 1, green: 0.79, blue: 0.70)
        case .status: Color(.sRGB, red: 0.74, green: 0.95, blue: 0.83)
        case .filter: Color(.sRGB, red: 0.75, green: 0.87, blue: 1)
        case .player: Color(.sRGB, red: 0.10, green: 0.09, blue: 0.24)
        case .avatar: Color(.sRGB, red: 1, green: 0.63, blue: 0.76)
        case .project: Color(.sRGB, red: 0.27, green: 0.73, blue: 0.72)
        case .checkout: Color(.sRGB, red: 1, green: 0.84, blue: 0.23)
        case .notification: Color(.sRGB, red: 0.12, green: 0.13, blue: 0.15)
        case .brand: Color(.sRGB, red: 0.85, green: 0.78, blue: 1)
        }
    }

    var foreground: Color {
        switch self {
        case .calendar: Color(.sRGB, red: 1, green: 0.64, blue: 0.52)
        case .status: Color(.sRGB, red: 0.48, green: 0.82, blue: 0.66)
        case .filter: Color(.sRGB, red: 0.52, green: 0.74, blue: 0.98)
        case .player: Color(.sRGB, red: 0.30, green: 0.20, blue: 0.52)
        case .avatar: Color(.sRGB, red: 1, green: 1, blue: 1)
        case .project: Color(.sRGB, red: 0.18, green: 0.59, blue: 0.56)
        case .checkout: .white
        case .notification: Color(.sRGB, red: 0.26, green: 0.27, blue: 0.29)
        case .brand: Color(.sRGB, red: 0.67, green: 0.49, blue: 0.91)
        }
    }
}
