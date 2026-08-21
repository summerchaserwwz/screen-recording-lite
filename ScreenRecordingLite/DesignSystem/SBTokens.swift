import SwiftUI
import AppKit

// MARK: - Design Tokens

/// Screen Recording Lite design language — near-black precision with lavender-blue focus.
/// Inspired by Linear's dark surface ladder and Raycast's keyboard-first utility chrome.
enum SB {

    // MARK: - Color Palette

    enum Colors {
        // Surface ladder — #010102 → #0f1011 → #141516 → #18191a
        static let background = Color(red: 0.004, green: 0.004, blue: 0.008)
        static let surface = Color(red: 0.059, green: 0.063, blue: 0.067)
        static let surfaceRaised = Color(red: 0.078, green: 0.082, blue: 0.086)
        static let surfaceHover = Color(red: 0.094, green: 0.098, blue: 0.102)
        static let surfaceOverlay = Color.black.opacity(0.62)

        // Hairline borders — hierarchy comes from surfaces, not heavy shadows.
        static let border = Color(red: 0.137, green: 0.145, blue: 0.165)
        static let borderHover = Color(red: 0.204, green: 0.204, blue: 0.227)
        static let borderSubtle = Color.white.opacity(0.05)

        // Text — cool, low-contrast hierarchy.
        static let textPrimary = Color(red: 0.969, green: 0.973, blue: 0.973)
        static let textSecondary = Color(red: 0.816, green: 0.839, blue: 0.878)
        static let textTertiary = Color(red: 0.541, green: 0.561, blue: 0.596)

        // Accent — restrained lavender-blue; no red brand color.
        static let accent = Color(red: 0.369, green: 0.416, blue: 0.824)
        static let accentSubtle = Color(red: 0.369, green: 0.416, blue: 0.824).opacity(0.16)
        static let accentHover = Color(red: 0.510, green: 0.561, blue: 1.0)

        // Semantic
        static let success = Color(red: 0.30, green: 0.85, blue: 0.55)
        static let warning = Color(red: 1.0, green: 0.78, blue: 0.28)
        static let destructive = Color(red: 0.95, green: 0.68, blue: 0.34)

        // NSColor bridge for AppKit drawing (RegionSelectionOverlay, etc.)
        static let accentNS = NSColor(red: 0.369, green: 0.416, blue: 0.824, alpha: 1.0)

        // Semantic aliases
        static let playhead = accent
    }

    // MARK: - Typography — quiet system sans with compact hierarchy

    enum Typo {
        static let heroTitle = Font.system(size: 32, weight: .semibold)
        static let pageTitle = Font.system(size: 22, weight: .semibold)
        static let sectionTitle = Font.system(size: 15, weight: .semibold)
        static let body = Font.system(size: 13)
        static let bodyMedium = Font.system(size: 13, weight: .medium)
        static let bodySmall = Font.system(size: 12)
        static let caption = Font.system(size: 11)
        static let captionMedium = Font.system(size: 11, weight: .medium)
        static let mono = Font.system(size: 10, weight: .medium, design: .monospaced)
        static let monoMd = Font.system(size: 12, weight: .medium, design: .monospaced)
        static let microMono = Font.system(size: 9, weight: .medium, design: .monospaced)
        static let timer = Font.system(size: 48, weight: .ultraLight, design: .monospaced)
        static let timerSm = Font.system(size: 18, weight: .light, design: .monospaced)
        static let label = Font.system(size: 12, weight: .medium)
        static let countdown = Font.system(size: 80, weight: .ultraLight)
        static let counterLg = Font.system(size: 28, weight: .light)
        /// Subtitle-weight text for secondary descriptions
        static let subtitle = Font.system(size: 15, weight: .medium)
    }

    // MARK: - Icon Font Sizing

    enum Icons {
        static let xs = Font.system(size: 10, weight: .medium)
        static let sm = Font.system(size: 12, weight: .semibold)
        static let md = Font.system(size: 14, weight: .medium)
        static let base = Font.system(size: 16, weight: .medium)
        static let lg = Font.system(size: 18, weight: .medium)
        static let hero = Font.system(size: 48, weight: .ultraLight)
    }

    // MARK: - Spacing — compact 4/8/12/16 rhythm

    enum Space {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
        static let xxxl: CGFloat = 48
    }

    // MARK: - Corners — restrained utility chrome

    enum Radius {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 6
        static let md: CGFloat = 8
        static let lg: CGFloat = 12
        static let xl: CGFloat = 16
        static let pill: CGFloat = 100
    }

    // MARK: - Shadows

    enum Shadows {
        struct Preset {
            let color: Color
            let radius: CGFloat
            let x: CGFloat
            let y: CGFloat
        }

        static let subtle = Preset(color: .black.opacity(0.12), radius: 3, x: 0, y: 1)
        static let card = Preset(color: .black.opacity(0.16), radius: 6, x: 0, y: 2)
        static let cardHover = Preset(color: .black.opacity(0.20), radius: 10, x: 0, y: 4)
        static let float = Preset(color: .black.opacity(0.25), radius: 14, x: 0, y: 6)
        static let popup = Preset(color: .black.opacity(0.25), radius: 14, x: 0, y: 6)
        static let playhead = Preset(color: Colors.accent.opacity(0.5), radius: 4, x: 0, y: 0)

        static func glow(_ c: Color) -> Preset {
            Preset(color: c.opacity(0.5), radius: 4, x: 0, y: 0)
        }

        static func button(_ c: Color) -> Preset {
            Preset(color: c.opacity(0.35), radius: 6, x: 0, y: 2)
        }

        static func buttonHover(_ c: Color) -> Preset {
            Preset(color: c.opacity(0.35), radius: 12, x: 0, y: 4)
        }
    }

    // MARK: - Glass — white opacity scale for glass surfaces

    enum Glass {
        static let faint = Color.white.opacity(0.03)
        static let subtle = Color.white.opacity(0.06)
        static let base = Color.white.opacity(0.08)
        static let medium = Color.white.opacity(0.12)
        static let strong = Color.white.opacity(0.16)
    }

    // MARK: - Animation

    enum Anim {
        static let springSnappy = Animation.spring(duration: 0.3, bounce: 0.15)
        static let springGentle = Animation.spring(duration: 0.4, bounce: 0.1)
        static let springBouncy = Animation.spring(duration: 0.5, bounce: 0.25)
        static let fadeQuick = Animation.easeOut(duration: 0.15)
        static let fadeMedium = Animation.easeInOut(duration: 0.25)
        static let pulse = Animation.easeInOut(duration: 0.8).repeatForever(autoreverses: true)
        static let countTick = Animation.easeInOut(duration: 0.3)
    }

    // MARK: - Layout — structural constants

    enum Layout {
        static let controlPanelWidth: CGFloat = 316
        static let tabBarWidth: CGFloat = 36
        static let contentAreaWidth: CGFloat = 280
        static let timelineHeight: CGFloat = 200
        static let segmentTrackHeight: CGFloat = 80
        static let exportPanelWidth: CGFloat = 320
        static let countdownBackdropSize: CGFloat = 140
        static let countdownFrameSize: CGFloat = 200
        static let appIconSize: CGFloat = 120
        static let cardThumbnailHeight: CGFloat = 160
        static let captureModeSelectorWidth: CGFloat = 220
        static let exportProgressWidth: CGFloat = 60
        static let speedPickerWidth: CGFloat = 80
    }
}
