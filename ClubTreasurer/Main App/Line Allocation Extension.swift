//
//  Line Allocation Extension.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 27/11/2026.
//

import SwiftUI

extension LineAllocation {

    // MARK: - Delete self and sub-components
    
    func cascadeDelete() {
        self.remove()
    }
    
    // MARK: - Useful derived variables
    
    var signedAmount: Float { (drCr == .debit ? -1 : 1) * amount }

}
