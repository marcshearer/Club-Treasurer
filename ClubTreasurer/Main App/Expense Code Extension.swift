//
//  Expense Code Extension.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 03/12/2026.
//

import SwiftUI

extension ExpenseCode {
    
    static func sortOrder(_ first: ExpenseCode, _ second: ExpenseCode) -> Bool {
        let firstSection = (first.expenseSection?.sequence ?? 0)
        let secondSection = (second.expenseSection?.sequence ?? 0)
        if firstSection < secondSection {
            return true
        } else if firstSection > secondSection {
            return false
        } else {
            if first.sequence < second.sequence {
                return true
            } else {
                return false
            }
        }
    }
    
}
