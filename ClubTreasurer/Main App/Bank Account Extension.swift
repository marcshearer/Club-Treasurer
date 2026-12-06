//
//  Bank Account Extension.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 01/12/2026.
//

extension BankAccount {
    
    var statements: [Statement] {
        MasterData.shared.statements.filter({ $0.bankAccount == self}).sorted(by: {Statement.sortOrder($0, $1)})
    }
    
    static func sortOrder(_ first: BankAccount, _ second: BankAccount) -> Bool {
        first.sequence < second.sequence
    }
    
    var status: String {
        let count = statements.count
        return "\(count) Statement\(count == 1 ? "" : "s")"
    }
    
    func cascadeDelete() {
        for statement in statements {
            statement.cascadeDelete()
        }
        self.remove()
    }
}
