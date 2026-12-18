//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  LabelSource.swift
//  Ilex
//
//  Keeping what a model suggested apart from what a person decided is what makes
//  the labels usable for measuring and retraining a model later.
//
//  Created by Rodney Dyer on 2026.12.18.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import Foundation

/// Who or what set a leaf label.
nonisolated enum LabelSource: String, Codable, Sendable, CaseIterable {
    /// Set by a person.
    case manual
    /// Suggested by a model and not yet reviewed.
    case suggested
    /// Suggested by a model and accepted by a person.
    case confirmed
}

/// The outcome of a collaborator checking a label.
nonisolated enum LabelVerdict: String, Codable, Sendable, CaseIterable {
    /// The verifier agrees with the label.
    case agree
    /// The verifier changed the label.
    case corrected
}
