//                      _                 _       _
//                   __| |_   _  ___ _ __| | __ _| |__
//                  / _` | | | |/ _ \ '__| |/ _` | '_ \
//                 | (_| | |_| |  __/ |  | | (_| | |_) |
//                  \__,_|\__, |\___|_|  |_|\__,_|_.__/
//                        |_ _/
//
//         Making Population Genetic Software That Doesn't Suck
//
//  CountField.swift
//  Ilex
//
//  Typing is faster for counts like 20; the stepper is easier for small fixes
//  with cold hands, so the row offers both.
//
//  Created by Rodney Dyer on 2026.12.17.
//  Copyright (c) 2021-2026 Administravia LLC.  All Rights Reserved.
//

import SwiftUI

/// A labelled whole-number entry with both a number field and a stepper.
struct CountField: View {
    /// Largest count accepted by the stepper.
    private static let maximumCount = 9_999

    @ScaledMetric private var fieldWidth = Constants.countFieldWidth
    let title: LocalizedStringKey
    @Binding var value: Int

    var body: some View {
        LabeledContent(title) {
            HStack {
                TextField(title, value: $value, format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: fieldWidth)
                Stepper(title, value: $value, in: 0...Self.maximumCount)
                    .labelsHidden()
            }
        }
    }
}

// MARK: - Previews

#Preview {
    @Previewable @State var leaves = 20
    Form {
        CountField(title: "Leaves", value: $leaves)
    }
}
