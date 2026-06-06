import Foundation

struct WatchDashboard: Codable {
    let stepsToday: Int
    let stepsGoal: Int
    let waterMl: Int
    let waterGoal: Int
    let loggedCaloriesToday: Int
    let caloriesGoal: Int
    let streakDays: Int
    let userName: String
    
    struct Macros: Codable {
        let protein: Int
        let carbs: Int
        let fats: Int
    }
    let macros: Macros?
    
    struct Gamification: Codable {
        let level: Int
        let xpTotal: Int
    }
    let gamification: Gamification?
    
    struct StepsBadges: Codable {
        let cal: Int
        let km: String
        let min: Int
    }
    let stepsBadges: StepsBadges?
}

struct CoachResponse: Codable {
    let text: String
}

class FinesseAPI: ObservableObject {
    private var baseURL: String { "\(WatchSharedConfig.apiBaseURL)/api" }

    private var token: String { WatchSharedConfig.authToken }

    @Published var dashboard: WatchDashboard?
    @Published var coachTip: String = "Loading..."
    @Published var isLoading = false
    @Published var errorMessage: String?

    func fetchDashboard() {
        isLoading = true
        guard let url = URL(string: "\(baseURL)/watch/dashboard") else { return }

        var request = URLRequest(url: url)
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        URLSession.shared.dataTask(with: request) { data, response, _ in
            DispatchQueue.main.async {
                self.isLoading = false
                if let data = data,
                   let decoded = try? JSONDecoder().decode(WatchDashboard.self, from: data) {
                    self.dashboard = decoded
                    self.errorMessage = nil
                    return
                }

                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                if code == 401 || self.token.isEmpty {
                    self.errorMessage = "Sign in on iPhone first"
                    self.dashboard = self.demoDashboard()
                } else {
                    self.errorMessage = "Could not load data — open app on iPhone"
                }
            }
        }.resume()
    }

    func fetchCoachTip() {
        guard let url = URL(string: "\(baseURL)/watch/coach-tip") else { return }

        var request = URLRequest(url: url)
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        URLSession.shared.dataTask(with: request) { data, _, _ in
            DispatchQueue.main.async {
                if let data = data,
                   let decoded = try? JSONDecoder().decode(CoachResponse.self, from: data) {
                    self.coachTip = decoded.text
                } else {
                    self.coachTip = "Keep it up! You're doing great today."
                }
            }
        }.resume()
    }

    func addWater() {
        guard let url = URL(string: "\(baseURL)/auth/addWater") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(["amount_ml": 250])

        URLSession.shared.dataTask(with: request) { _, _, _ in
            DispatchQueue.main.async {
                self.fetchDashboard()
            }
        }.resume()
    }

    private func demoDashboard() -> WatchDashboard {
        WatchDashboard(
            stepsToday: 7430,
            stepsGoal: 10000,
            waterMl: 1600,
            waterGoal: 2500,
            loggedCaloriesToday: 1420,
            caloriesGoal: 2000,
            streakDays: 5,
            userName: "Preview",
            macros: WatchDashboard.Macros(protein: 85, carbs: 160, fats: 48),
            gamification: WatchDashboard.Gamification(level: 3, xpTotal: 1240),
            stepsBadges: WatchDashboard.StepsBadges(cal: 320, km: "5.2", min: 48)
        )
    }
}