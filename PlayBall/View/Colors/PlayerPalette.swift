//
//  PlayerPalette.swift
//  PlayBall
//
//  Created by Corey Gagnon on 5/1/25.
//

import SwiftUI
import UIKit

struct PlayerPalette {
    static let colors: [Color] = [
        .rosewater,
        .pink,
        .mauve,
        .red,
        .peach,
        .yellow,
        .green,
        .sky,
        .blue,
        .lavender,
    ]

    static func color(for index: Int) -> Color {
        colors[index % colors.count]
    }
}

extension PlayerPalette {
    /// Returns the palette color with the smallest Euclidean RGB distance to either `a` or `b`.
    static func closest(toEither a: Color, or b: Color) -> Color {
        let ua = UIColor(a), ub = UIColor(b)
        var ra: CGFloat = 0, ga: CGFloat = 0, ba: CGFloat = 0, aa: CGFloat = 0
        var rb: CGFloat = 0, gb: CGFloat = 0, bb: CGFloat = 0, ab: CGFloat = 0
        ua.getRed(&ra, green: &ga, blue: &ba, alpha: &aa)
        ub.getRed(&rb, green: &gb, blue: &bb, alpha: &ab)

        return colors.min(by: { lhs, rhs in
            let ul = UIColor(lhs), ur = UIColor(rhs)
            var rl: CGFloat = 0, gl: CGFloat = 0, bl: CGFloat = 0, al: CGFloat = 0
            var rr: CGFloat = 0, gr: CGFloat = 0, br: CGFloat = 0, ar: CGFloat = 0
            ul.getRed(&rl, green: &gl, blue: &bl, alpha: &al)
            ur.getRed(&rr, green: &gr, blue: &br, alpha: &ar)
            let dl = min(pow(ra-rl,2)+pow(ga-gl,2)+pow(ba-bl,2), pow(rb-rl,2)+pow(gb-gl,2)+pow(bb-bl,2))
            let dr = min(pow(ra-rr,2)+pow(ga-gr,2)+pow(ba-br,2), pow(rb-rr,2)+pow(gb-gr,2)+pow(bb-br,2))
            return dl < dr
        }) ?? colors[0]
    }

    static func hexCode(for index: Int) -> String {
        switch index % colors.count {
        case 0: return "#dc8a78" // rosewater
        case 1: return "#ea76cb" // pink
        case 2: return "#8839ef" // mauve
        case 3: return "#d20f39" // red
        case 4: return "#fe640b" // peach
        case 5: return "#df8e1d" // yellow
        case 6: return "#40a02b" // green
        case 7: return "#04a5e5" // sky
        case 8: return "#1e66f5" // blue
        case 9: return "#7287fd" // lavender
        default: return "#999999"
        }
    }
}
