//
//  WatchWidgetsBundle.swift
//  WatchWidgets
//
//  Created by Aiden Mathew on 8/19/25.
//

import WidgetKit
import SwiftUI

// MARK: - Bundle

@main
struct WatchWidgetsBundle: WidgetBundle {
    @WidgetBundleBuilder
    var body: some Widget {
      //  PlayButtonWidget()
        //CarWidget()
        SpeedometerWidget()
    }
}
