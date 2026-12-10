//
//  File.swift
//  Shortcut Menu
//
//  Created by Marc Shearer on 09/03/2021.
//  Copyright © 2021 Marc Shearer. All rights reserved.
//

import SwiftUI

extension View {
    
    func debugAction(_ action: () -> Void) -> Self {
         action()
    
        return self
    }
    
    func debugPrint(_ value: Any) -> Self {
        debugAction { print(value) }
    }
}

struct DebugLayout: Layout {
    let label: String
    let show: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let reported = subviews[0].sizeThatFits(proposal)
        if show {
            print("[\(label)] Proposed: \(proposal) -> Reported: \(reported)")
        }
        return reported
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: proposal)
    }
}

extension View {
    func debugLayout(_ label: String, _ show: Bool = true) -> some View {
        DebugLayout(label: label, show: show) { self }
    }
}

extension View {
    func debugSize() -> some View {
        self.overlay(
            GeometryReader { geo in
                Text("\(Int(geo.size.width))×\(Int(geo.size.height))")
                    .font(.caption2.monospaced())
                    .padding(2)
                    .background(.red)
                    .foregroundStyle(.white)
            }
        )
        .border(.red, width: 1)
    }
}
