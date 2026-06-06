package com.example.swproject.wear

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.google.gson.Gson
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody

data class WatchDashboard(
    val stepsToday: Int,
    val stepsGoal: Int,
    val waterMl: Int,
    val waterGoal: Int,
    val loggedCaloriesToday: Int,
    val caloriesGoal: Int,
    val streakDays: Int,
    val userName: String,
    val macros: Macros?,
    val gamification: Gamification?,
    val stepsBadges: StepsBadges?
)

data class Macros(
    val protein: Int,
    val carbs: Int,
    val fats: Int
)

data class Gamification(
    val level: Int,
    val xpTotal: Int
)

data class StepsBadges(
    val cal: Int,
    val km: String,
    val min: Int
)

data class CoachResponse(
    val text: String
)

class FinesseWearApi(private val context: Context) {
    private val prefs = context.getSharedPreferences("wear_prefs", Context.MODE_PRIVATE)
    private val client = OkHttpClient()
    private val gson = Gson()

    var dashboard by mutableStateOf<WatchDashboard?>(null)
        private set
    var coachTip by mutableStateOf("Loading...")
        private set
    var isLoading by mutableStateOf(false)
        private set
    var errorMessage by mutableStateOf<String?>(null)
        private set

    private val apiBase: String
        get() {
            val url = prefs.getString("apiBase", "") ?: ""
            // Standardize emulator localhost for wear
            if (url.contains("localhost") || url.contains("127.0.0.1")) {
                return "http://10.0.2.2:5000"
            }
            return url
        }
        
    private val token: String
        get() = prefs.getString("token", "") ?: ""

    fun fetchDashboard() {
        if (apiBase.isEmpty() || token.isEmpty()) {
            errorMessage = "Sign in on phone first"
            dashboard = demoDashboard()
            return
        }

        isLoading = true
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val request = Request.Builder()
                    .url("$apiBase/api/watch/dashboard")
                    .addHeader("Authorization", "Bearer $token")
                    .build()

                client.newCall(request).execute().use { response ->
                    if (!response.isSuccessful) throw Exception("Failed: ${response.code}")
                    val body = response.body?.string()
                    val data = gson.fromJson(body, WatchDashboard::class.java)
                    withContext(Dispatchers.Main) {
                        dashboard = data
                        errorMessage = null
                        isLoading = false
                    }
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) {
                    errorMessage = "Could not load data"
                    dashboard = demoDashboard()
                    isLoading = false
                }
            }
        }
    }

    fun fetchCoachTip() {
        if (apiBase.isEmpty() || token.isEmpty()) return

        CoroutineScope(Dispatchers.IO).launch {
            try {
                val request = Request.Builder()
                    .url("$apiBase/api/watch/coach-tip")
                    .addHeader("Authorization", "Bearer $token")
                    .build()

                client.newCall(request).execute().use { response ->
                    if (!response.isSuccessful) throw Exception("Failed")
                    val body = response.body?.string()
                    val data = gson.fromJson(body, CoachResponse::class.java)
                    withContext(Dispatchers.Main) {
                        coachTip = data.text
                    }
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) {
                    coachTip = "Keep it up! You're doing great today."
                }
            }
        }
    }

    fun addWater() {
        if (apiBase.isEmpty() || token.isEmpty()) return

        CoroutineScope(Dispatchers.IO).launch {
            try {
                val json = """{"amount_ml": 250}"""
                val body = json.toRequestBody("application/json".toMediaType())
                val request = Request.Builder()
                    .url("$apiBase/api/auth/addWater")
                    .post(body)
                    .addHeader("Authorization", "Bearer $token")
                    .build()

                client.newCall(request).execute().use { response ->
                    if (response.isSuccessful) {
                        withContext(Dispatchers.Main) {
                            fetchDashboard()
                        }
                    }
                }
            } catch (e: Exception) {
                // Ignore
            }
        }
    }

    private fun demoDashboard(): WatchDashboard {
        return WatchDashboard(
            stepsToday = 7430,
            stepsGoal = 10000,
            waterMl = 1600,
            waterGoal = 2500,
            loggedCaloriesToday = 1420,
            caloriesGoal = 2000,
            streakDays = 5,
            userName = "Preview",
            macros = Macros(85, 160, 48),
            gamification = Gamification(3, 1240),
            stepsBadges = StepsBadges(320, "5.2", 48)
        )
    }
}
