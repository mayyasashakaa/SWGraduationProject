import Foundation

// MARK: - Data Models

struct WatchDashboard: Codable {
    let stepsToday: Int
    let stepsGoal: Int
    let waterMl: Int
    let waterGoal: Int
    let loggedCaloriesToday: Int
    let caloriesGoal: Int
    let streakDays: Int
    let userName: String
}

struct CoachResponse: Codable {
    let text: String
}

// MARK: - API Service

class FinesseAPI: ObservableObject {
    
    // غير هذا للـ URL تبع السيرفر
    private let baseURL = "http://localhost:5000/api"
    private var token: String {
        UserDefaults.standard.string(forKey: "auth_token") ?? ""
    }
    
    @Published var dashboard: WatchDashboard?
    @Published var coachTip: String = "Loading..."
    @Published var isLoading = false
    @Published var errorMessage: String?

    // جيب بيانات الـ dashboard
    func fetchDashboard() {
        isLoading = true
        guard let url = URL(string: "\(baseURL)/watch/dashboard") else { return }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        URLSession.shared.dataTask(with: request) { data, _, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let data = data,
                   let decoded = try? JSONDecoder().decode(WatchDashboard.self, from: data) {
                    self.dashboard = decoded
                } else {
                    // بيانات تجريبية لو ما في اتصال
                    self.dashboard = WatchDashboard(
                        stepsToday: 7430,
                        stepsGoal: 10000,
                        waterMl: 1600,
                        waterGoal: 2500,
                        loggedCaloriesToday: 1420,
                        caloriesGoal: 2000,
                        streakDays: 5,
                        userName: "Ahmad"
                    )
                }
            }
        }.resume()
    }
    
    // جيب تيب من الـ AI Coach
    func fetchCoachTip() {
        guard let url = URL(string: "\(baseURL)/watch/coach-tip") else { return }
        
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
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
    
    // أضف كوب ماء
    func addWater() {
        guard let url = URL(string: "\(baseURL)/water/add") else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(["amount_ml": 250])
        
        URLSession.shared.dataTask(with: request) { _, _, _ in
            DispatchQueue.main.async {
                self.fetchDashboard()
            }
        }.resume()
    }
}