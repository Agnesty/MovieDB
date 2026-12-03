import SwiftUI

@main
struct MovieDBApp: App {
    private let dependencies = AppDependencies.live

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                GenresRouter(dependencies: dependencies).makeModule()
            }
        }
    }
}
