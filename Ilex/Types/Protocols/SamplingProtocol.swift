//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  SamplingProtocol.swift
//  Ilex
//
//  A sampling protocol describes one study: the species, the sampling units on a
//  plant (holly: N/E/S/W branches), the labels a leaf can carry and the printed
//  card. Protocols are JSON files in Resources/Protocols, so another species or
//  label set needs a new file, not new code or a schema change. A tree stores the
//  protocol id and version it was sampled under, so old trees keep their meaning.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import CoreGraphics
import Foundation

/// One study's description: species, sampling units, leaf labels and card.
nonisolated struct SamplingProtocol: Codable, Sendable, Identifiable {
    /// Protocol family, e.g. `holly`; stored on every tree.
    let id: String
    /// Version within the family; a tree keeps the version it was sampled under.
    let version: Int
    /// Display title.
    let title: String
    /// Scientific name of the species sampled.
    let species: String
    /// What a sampling unit is called, e.g. "Branch".
    let unitName: String
    /// Plural of ``unitName``, e.g. "Branches".
    let unitNamePlural: String
    /// Sampling units on one plant, in display order.
    let units: [SamplingUnitSpec]
    /// Groups the label buttons are shown in, in display order.
    let labelGroups: [LabelGroupSpec]
    /// Labels a leaf can carry, in display order.
    let labels: [LabelSpec]
    /// The printed card leaves are photographed on, if the protocol uses one.
    let card: CardSpec?

    /// The label with a key, if the protocol defines it.
    ///
    /// - Parameter key: Label key, e.g. `mine`.
    /// - Returns: The label, or `nil` for an unknown key.
    func label(_ key: String) -> LabelSpec? {
        labels.first { $0.key == key }
    }

    /// The sampling unit with a key, if the protocol defines it.
    ///
    /// - Parameter key: Unit key, e.g. `N`.
    /// - Returns: The unit, or `nil` for an unknown key.
    func unit(_ key: String) -> SamplingUnitSpec? {
        units.first { $0.key == key }
    }

    /// The labels in a group, in display order.
    ///
    /// - Parameter group: Group key.
    /// - Returns: The group's labels.
    func labels(in group: String) -> [LabelSpec] {
        labels.filter { $0.group == group }
    }

    /// Whether two labels can't be on the same leaf.
    ///
    /// Two labels conflict when either one excludes the other, by being exclusive or by
    /// excluding the other's group. A label never conflicts with itself.
    ///
    /// - Parameters:
    ///   - first: One label.
    ///   - second: The other label.
    /// - Returns: `true` when turning one on must turn the other off.
    func conflicts(_ first: LabelSpec, _ second: LabelSpec) -> Bool {
        guard first.key != second.key else { return false }
        return first.excludes(second) || second.excludes(first)
    }
}

/// One sampling unit on a plant, such as the north branch.
nonisolated struct SamplingUnitSpec: Codable, Sendable, Identifiable, Hashable {
    /// Short key stored on the branch and in exports, e.g. `N`.
    let key: String
    /// Display name, e.g. "North".
    let title: String

    /// Stable identity for SwiftUI.
    var id: String { key }
}

/// A group of labels shown together, such as "Not Herbivory".
nonisolated struct LabelGroupSpec: Codable, Sendable, Identifiable, Hashable {
    /// Group key used by labels and exclusion rules.
    let key: String
    /// Section title on the labelling sheet.
    let title: String
    /// How the group's buttons are coloured.
    let role: LabelRole

    /// Stable identity for SwiftUI.
    var id: String { key }
}

/// The meaning of a label group, which sets its button colour.
nonisolated enum LabelRole: String, Codable, Sendable {
    /// No damage, e.g. "No herbivory".
    case clear
    /// Damage being studied.
    case damage
    /// Something that looks like damage but isn't.
    case lookalike
    /// The labeller can't decide.
    case unsure
}

/// Whether a label is on or off, or counts something.
nonisolated enum LabelKind: String, Codable, Sendable {
    /// On or off; stored with value 1.
    case presence
    /// A whole-number count, such as the number of mines; stored only while above 0.
    case count
}

/// One label a leaf can carry.
nonisolated struct LabelSpec: Codable, Sendable, Identifiable, Hashable {
    /// Key stored on the label row and in exports, e.g. `mine`.
    let key: String
    /// Button title.
    let title: String
    /// On/off or count.
    let kind: LabelKind
    /// Key of the group the label is shown in.
    let group: String
    /// Excludes every other label (e.g. "Can't tell").
    let exclusive: Bool
    /// Groups whose labels this label excludes (e.g. "No herbivory" excludes `herbivory`).
    let excludesGroups: [String]
    /// Still being trialled; may be dropped in a later protocol version.
    let provisional: Bool
    /// SF Symbol shown on the button.
    let systemImage: String
    /// Longer description for help text.
    let detail: String?

    /// Stable identity for SwiftUI.
    var id: String { key }

    /// Whether this label rules out another one.
    ///
    /// - Parameter other: The other label.
    /// - Returns: `true` when this label is exclusive or excludes the other's group.
    func excludes(_ other: LabelSpec) -> Bool {
        exclusive || excludesGroups.contains(other.group)
    }

    private enum CodingKeys: String, CodingKey {
        case key, title, kind, group, exclusive, excludesGroups, provisional, systemImage, detail
    }

    /// Creates a label; used by tests and by decoding.
    init(key: String,
         title: String,
         kind: LabelKind = .presence,
         group: String,
         exclusive: Bool = false,
         excludesGroups: [String] = [],
         provisional: Bool = false,
         systemImage: String = "tag",
         detail: String? = nil) {
        self.key = key
        self.title = title
        self.kind = kind
        self.group = group
        self.exclusive = exclusive
        self.excludesGroups = excludesGroups
        self.provisional = provisional
        self.systemImage = systemImage
        self.detail = detail
    }

    /// Decodes a label, defaulting the optional rule fields so protocol files stay short.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        key = try container.decode(String.self, forKey: .key)
        title = try container.decode(String.self, forKey: .title)
        kind = try container.decodeIfPresent(LabelKind.self, forKey: .kind) ?? .presence
        group = try container.decode(String.self, forKey: .group)
        exclusive = try container.decodeIfPresent(Bool.self, forKey: .exclusive) ?? false
        excludesGroups = try container.decodeIfPresent([String].self, forKey: .excludesGroups) ?? []
        provisional = try container.decodeIfPresent(Bool.self, forKey: .provisional) ?? false
        systemImage = try container.decodeIfPresent(String.self, forKey: .systemImage) ?? "tag"
        detail = try container.decodeIfPresent(String.self, forKey: .detail)
    }
}

/// The printed card leaves are laid on: its corner markers set position and scale.
nonisolated struct CardSpec: Codable, Sendable, Hashable {
    /// Title printed on the card.
    let title: String
    /// Side of one square marker, border included, in millimetres.
    let markerSizeMM: Double
    /// The area leaves are laid in, `[left, top, right, bottom]` in the markers' millimetre frame,
    /// just inside the printed corner guides.
    let leafAreaMM: [Double]
    /// The corner markers.
    let markers: [CardMarkerSpec]

    /// ``leafAreaMM`` as a rectangle.
    var leafArea: CGRect {
        guard leafAreaMM.count == 4 else { return .zero }
        return CGRect(x: leafAreaMM[0], y: leafAreaMM[1],
                      width: leafAreaMM[2] - leafAreaMM[0], height: leafAreaMM[3] - leafAreaMM[1])
    }
}

/// One corner marker: where its centre is and the bits that identify it.
nonisolated struct CardMarkerSpec: Codable, Sendable, Hashable {
    /// Which corner of the card the marker is in.
    let corner: CardCorner
    /// Marker centre in millimetres, `[x, y]`, from the top-left marker's centre, y down.
    let centerMM: [Double]
    /// Rows of the inner bit grid, top to bottom; `#` is black, `.` is white.
    let bits: [String]
}

/// A corner of the card.
nonisolated enum CardCorner: String, Codable, Sendable, CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight
}
