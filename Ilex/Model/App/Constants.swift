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

import Foundation

/// Shared layout values.
struct Constants {
    /// Vertical spacing between a row's title and its detail line.
    static let rowLineSpacing: CGFloat = 2
    /// Spacing between sections of the leaf scoring screen.
    static let scoringSectionSpacing: CGFloat = 20
    /// Spacing between leaf category buttons.
    static let categoryButtonSpacing: CGFloat = 6
    /// Spacing between a category button's icon and its title.
    static let categoryIconSpacing: CGFloat = 4
    /// Minimum height of a category button; large enough to hit with a gloved thumb.
    static let categoryButtonHeight: CGFloat = 64
    /// Height of the divider between Clean and the damage buttons.
    static let categoryDividerHeight: CGFloat = 40
    /// Width of the typed number in a count row.
    static let countFieldWidth: CGFloat = 64
    /// Tallest a tree photo is shown in the form.
    static let photoMaximumHeight: CGFloat = 260
    /// Corner radius of a tree photo.
    static let photoCornerRadius: CGFloat = 12
    /// Smallest and largest number of lines shown by a notes field.
    static let notesLineRange = 3...8
}
