//
//  Line Allocation Extension.swift
//  ClubTreasurer
//
//  Created by Marc Shearer on 27/11/2026.
//

import SwiftUI

extension LineAllocation {
    
    var signedAmount: Float { (drCr == .debit ? -1 : 1) * amount }
 
    func cascadeDelete() {
        self.remove()
    }
}
