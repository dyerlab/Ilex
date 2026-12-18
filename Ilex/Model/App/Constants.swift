//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Constants.swift
//  Ilex
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// Shared layout values.
struct Constants {
    /// Fill of a selected Clean button: a dark green that keeps white text at about 5:1 contrast in sunlight.
    static let cleanTint = Color(red: 30 / 255, green: 123 / 255, blue: 52 / 255)
    /// Fill of a selected damage button: a burnt orange that keeps white text at about 5:1 contrast.
    static let damageTint = Color(red: 179 / 255, green: 71 / 255, blue: 0)
    /// Fill of a selected look-alike button: a slate blue that keeps white text at about 7:1 contrast.
    static let lookalikeTint = Color(red: 52 / 255, green: 86 / 255, blue: 139 / 255)
    /// Fill of a selected "Can't tell" button: a dark gray that keeps white text at about 7:1 contrast.
    static let unsureTint = Color(red: 88 / 255, green: 88 / 255, blue: 92 / 255)
    /// Horizontal padding inside a count badge.
    static let categoryBadgePadding: CGFloat = 6
    /// Narrowest a label button gets before the grid adds a row.
    static let categoryButtonMinimumWidth: CGFloat = 96
    /// Width of the − button beside a count label.
    static let countDecrementWidth: CGFloat = 56
    /// Spacing between label groups on the labelling sheet.
    static let labelGroupSpacing: CGFloat = 14
    /// Vertical spacing between a row's title and its detail line.
    static let rowLineSpacing: CGFloat = 2
    /// Spacing between sections of the leaf scoring screen.
    static let scoringSectionSpacing: CGFloat = 20
    /// Spacing between leaf label buttons.
    static let categoryButtonSpacing: CGFloat = 6
    /// Spacing between a category button's icon and its title.
    static let categoryIconSpacing: CGFloat = 4
    /// Minimum height of a category button; large enough to hit with a gloved thumb.
    static let categoryButtonHeight: CGFloat = 64
    /// Height of an icon-only label button in the one-row panel; still above the 44 pt touch minimum.
    static let iconButtonHeight: CGFloat = 40
    /// Corner radius of the icon-only label buttons.
    static let iconButtonCornerRadius: CGFloat = 12
    /// Size of the checkmark on a selected category button.
    static let categoryCheckmarkInset: CGFloat = 4
    /// Width of the typed number in a count row.
    static let countFieldWidth: CGFloat = 64
    /// Tallest a tree photo is shown in the form.
    static let photoMaximumHeight: CGFloat = 260
    /// Corner radius of a tree photo.
    static let photoCornerRadius: CGFloat = 12
    /// Side of a list-row thumbnail.
    static let thumbnailSize: CGFloat = 48
    /// Corner radius of a list-row thumbnail.
    static let thumbnailCornerRadius: CGFloat = 8
    /// Height of the photo at the top of the tree page.
    static let heroHeight: CGFloat = 300
    /// Diameter of the herbivory donut over the tree photo.
    static let heroDonutSize: CGFloat = 124
    /// Space between the donut and its glass circle.
    static let heroDonutPadding: CGFloat = 8
    /// Diameter of the herbivory donut at the top of the tree list.
    static let studyDonutSize: CGFloat = 132
    /// Height of one bar in the herbivory-by-sex chart.
    static let sexBarHeight: CGFloat = 30
    /// Size of the tree symbol on a tree without a photo.
    static let heroPlaceholderSymbolSize: CGFloat = 110
    /// Space between entries of the legend under the tree photo.
    static let heroLegendSpacing: CGFloat = 12
    /// Height of a chart on the Explore screen.
    static let exploreChartHeight: CGFloat = 260
    /// Height of each tree's bar in the Explore land-cover chart.
    static let exploreRowHeight: CGFloat = 16
    /// Width of the tree labels in the Explore land-cover chart.
    static let exploreTreeLabelWidth: CGFloat = 56
    /// Height of a herbivory pie on the tree and branch pages.
    static let summaryChartHeight: CGFloat = 240
    /// Space above and below a herbivory pie.
    static let summaryChartPadding: CGFloat = 8
    /// Diameter of a herbivory pie marker on the map.
    static let mapPieSize: CGFloat = 34
    /// White ring around a map pie marker.
    static let mapPieRing: CGFloat = 3
    /// Padding inside the map legend.
    static let mapLegendPadding: CGFloat = 10
    /// Corner radius of the map legend.
    static let mapLegendCornerRadius: CGFloat = 14
    /// Size of a colour swatch in the map legend.
    static let mapLegendSwatch: CGFloat = 10
    /// Smallest and largest number of lines shown by a notes field.
    static let notesLineRange = 3...8
    /// Size of the symbol at the top of the welcome screen.
    static let welcomeSymbolSize: CGFloat = 72
    /// Space between the welcome screen's groups.
    static let welcomeSpacing: CGFloat = 28
}
