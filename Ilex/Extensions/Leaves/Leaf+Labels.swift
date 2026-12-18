//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  Leaf+Labels.swift
//  Ilex
//
//  Labels follow the leaf's protocol: turning a label on removes every label it
//  conflicts with (e.g. "No herbivory" removes the herbivory labels, "Can't tell"
//  removes everything), and a count label exists only while its count is above 0.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation
import SwiftData

extension Leaf {
    /// The protocol of the leaf's tree.
    var samplingProtocol: SamplingProtocol {
        branch?.samplingProtocol ?? ProtocolLibrary.current
    }

    /// Labels in protocol order; keys the protocol doesn't know come last.
    var sortedLabels: [LeafLabel] {
        let order = samplingProtocol.labels.map(\.key)
        return (labels ?? []).sorted { first, second in
            (order.firstIndex(of: first.key) ?? order.count, first.key)
                < (order.firstIndex(of: second.key) ?? order.count, second.key)
        }
    }

    /// True once the leaf has at least one label.
    var isLabelled: Bool {
        !(labels ?? []).isEmpty
    }

    /// Short description such as "Leaf mine ×2, Chewing" or "Not labelled".
    var summary: String {
        let parts = sortedLabels.map { label in
            let title = samplingProtocol.label(label.key)?.title ?? label.key
            let isCount = samplingProtocol.label(label.key)?.kind == .count
            return isCount ? "\(title) ×\(Int(label.value))" : title
        }
        guard !parts.isEmpty else { return String(localized: "Not labelled") }
        return parts.formatted(.list(type: .and, width: .narrow))
    }

    /// Compact label list for exports, e.g. `mine=2;chewing`.
    var labelCode: String {
        sortedLabels.map { label in
            samplingProtocol.label(label.key)?.kind == .count ? "\(label.key)=\(Int(label.value))" : label.key
        }
        .joined(separator: ";")
    }

    /// The label row for a key, if that label is on.
    ///
    /// - Parameter key: Protocol label key.
    /// - Returns: The label, or `nil` when it is off.
    func label(_ key: String) -> LeafLabel? {
        (labels ?? []).first { $0.key == key }
    }

    /// Whether a label is on.
    ///
    /// - Parameter spec: The label.
    /// - Returns: `true` when the leaf carries it.
    func has(_ spec: LabelSpec) -> Bool {
        label(spec.key) != nil
    }

    /// The count recorded for a label; `0` when it is off.
    ///
    /// - Parameter spec: The label.
    /// - Returns: The count.
    func count(_ spec: LabelSpec) -> Int {
        label(spec.key).map { Int($0.value) } ?? 0
    }

    /// Turns a presence label on or off; turning it on removes the labels it conflicts with.
    ///
    /// - Parameters:
    ///   - spec: The label.
    ///   - collectorID: ID of the person labelling.
    ///   - context: Context that owns the leaf.
    func toggle(_ spec: LabelSpec, by collectorID: String?, in context: ModelContext) {
        if let existing = label(spec.key) {
            delete(existing, in: context)
        } else {
            add(spec, value: 1, by: collectorID, in: context)
        }
        branch?.touch()
    }

    /// Sets a count label; `0` removes it, and going above `0` removes the labels it conflicts with.
    ///
    /// - Parameters:
    ///   - spec: The label.
    ///   - count: New count; negative values count as `0`.
    ///   - collectorID: ID of the person labelling.
    ///   - context: Context that owns the leaf.
    func setCount(_ spec: LabelSpec, to count: Int, by collectorID: String?, in context: ModelContext) {
        let newCount = max(count, 0)
        guard newCount != self.count(spec) else { return }
        if newCount == 0 {
            if let existing = label(spec.key) {
                delete(existing, in: context)
            }
        } else if let existing = label(spec.key) {
            existing.value = Double(newCount)
            existing.labeledBy = collectorID
            existing.createdAt = .now
        } else {
            add(spec, value: Double(newCount), by: collectorID, in: context)
        }
        branch?.touch()
    }

    /// Sets the notes, storing `nil` for empty text.
    ///
    /// - Parameter text: New notes.
    func setNotes(_ text: String) {
        let newValue = text.isEmpty ? nil : text
        guard notes != newValue else { return }
        notes = newValue
        branch?.touch()
    }

    // MARK: - Private

    private func add(_ spec: LabelSpec, value: Double, by collectorID: String?, in context: ModelContext) {
        let protocolSpec = samplingProtocol
        for existing in labels ?? [] {
            guard let other = protocolSpec.label(existing.key) else { continue }
            if protocolSpec.conflicts(spec, other) {
                delete(existing, in: context)
            }
        }
        let label = LeafLabel(key: spec.key, value: value, source: LabelSource.manual.rawValue, labeledBy: collectorID)
        context.insert(label)
        label.leaf = self
    }

    private func delete(_ label: LeafLabel, in context: ModelContext) {
        labels?.removeAll { $0.persistentModelID == label.persistentModelID }
        context.delete(label)
    }
}
