//
//  Bank Account Extension.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 01/12/2026.
//

extension BankAccount {
    
    // MARK: - Sub-components
    
    var statements: [Statement] {
        MasterData.shared.statements.filter({ $0.bankAccount == self}).sorted(by: {Statement.sortOrder($0, $1)})
    }
    
    // MARK: - Delete self and sub-components
    
    func cascadeDelete() {
        for statement in statements {
            statement.cascadeDelete()
        }
        self.remove()
    }

    // MARK: - Useful derived variables
    
    var status: String {
        let count = statements.count
        return "\(count) Statement\(count == 1 ? "" : "s")"
    }
    
}
