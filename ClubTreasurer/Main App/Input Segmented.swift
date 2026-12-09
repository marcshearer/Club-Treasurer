//
//  Input Picker.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 08/12/2026.
//

import SwiftUI

struct InputSegmented<SelectionValue: Hashable>: View {
    let options: [(title: String, value: SelectionValue)]
    @Binding var selection: SelectionValue
    var width: CGFloat = 70
    var cornerRadius: CGFloat = 10
    var height: CGFloat = 30
   

    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let isSelected = selection == option.value

                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        selection = option.value
                    }
                } label: {
                    Text(option.title)
                        .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? .primary : .secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: cornerRadius - 2)
                                    .fill(Color(nsColor: .controlBackgroundColor))
                                    .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .frame(width: width)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .frame(height: height)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color(nsColor: .quaternaryLabelColor).opacity(0.4))
        )
    }
}
