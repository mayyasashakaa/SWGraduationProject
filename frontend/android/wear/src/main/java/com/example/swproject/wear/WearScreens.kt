package com.example.swproject.wear

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.material.CircularProgressIndicator
import androidx.wear.compose.material.Text
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.material.PositionIndicator
import androidx.wear.compose.material.Scaffold
import androidx.wear.compose.foundation.lazy.rememberScalingLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState

val finesseAccent = Color(0xFF7C6EFA)
val finesseAccentEnd = Color(0xFF9B6EFA)
val finesseBg = Color(0xFF0F0F14)
val finesseCard = Color(0xFF1E1E2E)
val finesseIconBg = Color(0xFF252535)
val finesseTeal = Color(0xFF14B8A6)
val finesseBlue = Color(0xFF38BDF8)
val finesseAmber = Color(0xFFF59E0B)
val finesseGreen = Color(0xFF4ADE80)
val finessePink = Color(0xFFEC4899)
val finesseTextPrim = Color(0xDEFFFFFF)
val finesseTextSec = Color(0x99FFFFFF)
val finesseTextHint = Color(0x54FFFFFF)
val finesseDivider = Color(0x0FFFFFFF)

@kotlin.OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)
@Composable
fun MainTabView(api: FinesseWearApi) {
    val pagerState = rememberPagerState(pageCount = { 5 })
    HorizontalPager(
        state = pagerState,
        modifier = Modifier
            .fillMaxSize()
            .background(finesseBg)
    ) { page ->
        when (page) {
            0 -> DashboardView(api)
            1 -> StepsView(api)
            2 -> WaterView(api)
            3 -> CaloriesView(api)
            4 -> CoachView(api)
        }
    }
}

@Composable
fun DashboardView(api: FinesseWearApi) {
    val d = api.dashboard
    val listState = rememberScalingLazyListState()
    
    Scaffold(
        positionIndicator = { PositionIndicator(scalingLazyListState = listState) }
    ) {
        ScalingLazyColumn(
            modifier = Modifier.fillMaxSize().background(finesseBg),
            state = listState,
            horizontalAlignment = Alignment.CenterHorizontally,
            contentPadding = PaddingValues(top = 20.dp, bottom = 20.dp)
        ) {
            if (api.isLoading && d == null) {
                item {
                    CircularProgressIndicator(
                        modifier = Modifier.padding(top = 40.dp),
                        indicatorColor = finesseAccent
                    )
                }
            } else if (d != null) {
                item {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                        Box(
                            modifier = Modifier
                                .size(20.dp)
                                .clip(CircleShape)
                                .background(finesseAccent),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("D", color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Bold) // Substitute for dumbbell
                        }
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Finesse", color = finesseAccent, fontSize = 14.sp, fontWeight = FontWeight.ExtraBold)
                    }
                }
                
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Text("Hey, ${d.userName}", color = finesseTextHint, fontSize = 12.sp)
                }
                
                if (api.errorMessage != null) {
                    item {
                        Text(api.errorMessage!!, color = finessePink, fontSize = 10.sp, textAlign = TextAlign.Center)
                    }
                }

                item {
                    Spacer(modifier = Modifier.height(6.dp))
                    Box(modifier = Modifier.fillMaxWidth(0.8f).height(1.dp).background(finesseDivider))
                    Spacer(modifier = Modifier.height(6.dp))
                }

                item {
                    Row(modifier = Modifier.fillMaxWidth(0.9f), horizontalArrangement = Arrangement.SpaceEvenly) {
                        MiniStatCard("W", formatSteps(d.stepsToday), "steps", finesseAmber, Modifier.weight(1f))
                        Spacer(modifier = Modifier.width(4.dp))
                        MiniStatCard("O", "${d.waterMl / 250}/${d.waterGoal / 250}", "cups", finesseBlue, Modifier.weight(1f))
                        Spacer(modifier = Modifier.width(4.dp))
                        MiniStatCard("C", "${d.loggedCaloriesToday}", "kcal", finesseTeal, Modifier.weight(1f))
                    }
                }

                item {
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(
                        modifier = Modifier
                            .clip(RoundedCornerShape(8.dp))
                            .background(finesseAccent.copy(alpha = 0.12f))
                            .border(0.5.dp, finesseAccent.copy(alpha = 0.25f), RoundedCornerShape(8.dp))
                            .padding(horizontal = 10.dp, vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("★", color = finesseAmber, fontSize = 10.sp)
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("${d.streakDays} day streak", color = finesseAccent, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        }
    }
}

fun formatSteps(s: Int): String {
    return if (s >= 1000) "${s / 1000}.${(s % 1000) / 100}k" else "$s"
}

@Composable
fun MiniStatCard(icon: String, value: String, label: String, color: Color, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(8.dp))
            .background(finesseCard)
            .padding(vertical = 8.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(icon, color = color, fontSize = 12.sp)
        Text(value, color = finesseTextPrim, fontSize = 11.sp, fontWeight = FontWeight.Bold)
        Text(label, color = finesseTextHint, fontSize = 9.sp)
    }
}
@Composable
fun SmallBadge(label: String, value: String, color: Color, modifier: Modifier = Modifier) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(7.dp))
            .background(finesseCard)
            .padding(vertical = 4.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(label, color = finesseTextHint, fontSize = 7.sp)
        Text(value, color = color, fontSize = 10.sp, fontWeight = FontWeight.Bold)
    }
}
@Composable
fun StepsView(api: FinesseWearApi) {
    val d = api.dashboard ?: return
    ScalingLazyColumn(
        modifier = Modifier.fillMaxSize().background(finesseBg),
        horizontalAlignment = Alignment.CenterHorizontally,
        contentPadding = PaddingValues(top = 20.dp, bottom = 20.dp)
    ) {
        item { FinesseScreenHeader("W", "Steps", finesseAmber) }
        item {
            Text("${d.stepsToday}", color = finesseTextPrim, fontSize = 34.sp, fontWeight = FontWeight.Light)
            Text("of ${d.stepsGoal} goal", color = finesseTextHint, fontSize = 10.sp)
        }
        item { FinesseProgressBar(d.stepsToday.toDouble(), d.stepsGoal.toDouble(), finesseAmber) }
        item {
            val pct = if (d.stepsGoal > 0) (d.stepsToday.toDouble() / d.stepsGoal * 100).toInt() else 0
            Text("$pct%", color = finesseAmber, fontSize = 11.sp, fontWeight = FontWeight.Bold)
        }
        item {
            Spacer(modifier = Modifier.height(4.dp))
            Row(modifier = Modifier.fillMaxWidth(0.9f), horizontalArrangement = Arrangement.SpaceEvenly) {
                SmallBadge("Cal", "${d.stepsBadges?.cal ?: 0}", finesseTeal, Modifier.weight(1f))
                Spacer(modifier = Modifier.width(4.dp))
                SmallBadge("Km", d.stepsBadges?.km ?: "0.0", finesseTextSec, Modifier.weight(1f))
                Spacer(modifier = Modifier.width(4.dp))
                SmallBadge("Min", "${d.stepsBadges?.min ?: 0}", finesseGreen, Modifier.weight(1f))
            }
        }
    }
}

@Composable
fun WaterView(api: FinesseWearApi) {
    val d = api.dashboard ?: return
    ScalingLazyColumn(
        modifier = Modifier.fillMaxSize().background(finesseBg),
        horizontalAlignment = Alignment.CenterHorizontally,
        contentPadding = PaddingValues(top = 20.dp, bottom = 20.dp)
    ) {
        item { FinesseScreenHeader("O", "Water", finesseBlue) }
        item {
            Text(String.format("%.1f L", d.waterMl / 1000.0), color = finesseBlue, fontSize = 34.sp, fontWeight = FontWeight.Light)
            Text("of ${String.format("%.1f L", d.waterGoal / 1000.0)} goal", color = finesseTextHint, fontSize = 10.sp)
        }
        item { FinesseProgressBar(d.waterMl.toDouble(), d.waterGoal.toDouble(), finesseBlue) }
        item {
            val pct = if (d.waterGoal > 0) (d.waterMl.toDouble() / d.waterGoal * 100).toInt() else 0
            Text("$pct%", color = finesseBlue, fontSize = 11.sp, fontWeight = FontWeight.Bold)
        }
        item {
            Spacer(modifier = Modifier.height(8.dp))
            Box(
                modifier = Modifier
                    .fillMaxWidth(0.8f)
                    .clip(RoundedCornerShape(8.dp))
                    .background(finesseBlue.copy(alpha = 0.12f))
                    .border(0.5.dp, finesseBlue.copy(alpha = 0.25f), RoundedCornerShape(8.dp))
                    .clickable { api.addWater() }
                    .padding(vertical = 8.dp),
                contentAlignment = Alignment.Center
            ) {
                Text("+ Add glass", color = finesseBlue, fontSize = 12.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
fun CaloriesView(api: FinesseWearApi) {
    val d = api.dashboard ?: return
    ScalingLazyColumn(
        modifier = Modifier.fillMaxSize().background(finesseBg),
        horizontalAlignment = Alignment.CenterHorizontally,
        contentPadding = PaddingValues(top = 20.dp, bottom = 20.dp)
    ) {
        item { FinesseScreenHeader("C", "Calories", finesseTeal) }
        item {
            Text("${d.loggedCaloriesToday}", color = finesseTeal, fontSize = 34.sp, fontWeight = FontWeight.Light)
            Text("of ${d.caloriesGoal} kcal", color = finesseTextHint, fontSize = 10.sp)
        }
        item { FinesseProgressBar(d.loggedCaloriesToday.toDouble(), d.caloriesGoal.toDouble(), finesseTeal) }
        item {
            val rem = d.caloriesGoal - d.loggedCaloriesToday
            Text("$rem kcal remaining", color = if (rem > 0) finesseGreen else finessePink, fontSize = 11.sp, fontWeight = FontWeight.Bold)
        }
        item {
            Spacer(modifier = Modifier.height(4.dp))
            Row(modifier = Modifier.fillMaxWidth(0.9f), horizontalArrangement = Arrangement.SpaceEvenly) {
                SmallBadge("P", "${d.macros?.protein ?: 0}g", finesseBlue, Modifier.weight(1f))
                Spacer(modifier = Modifier.width(4.dp))
                SmallBadge("C", "${d.macros?.carbs ?: 0}g", finesseAmber, Modifier.weight(1f))
                Spacer(modifier = Modifier.width(4.dp))
                SmallBadge("F", "${d.macros?.fats ?: 0}g", finessePink, Modifier.weight(1f))
            }
        }
    }
}

@Composable
fun CoachView(api: FinesseWearApi) {
    ScalingLazyColumn(
        modifier = Modifier.fillMaxSize().background(finesseBg),
        horizontalAlignment = Alignment.CenterHorizontally,
        contentPadding = PaddingValues(top = 20.dp, bottom = 20.dp)
    ) {
        item { FinesseScreenHeader("A", "AI Coach", finesseAccent) }
        item { Spacer(modifier = Modifier.height(6.dp)) }
        item {
            Box(
                modifier = Modifier
                    .fillMaxWidth(0.9f)
                    .clip(RoundedCornerShape(8.dp))
                    .background(finesseCard)
                    .border(0.5.dp, finesseAccent.copy(alpha = 0.2f), RoundedCornerShape(8.dp))
                    .padding(10.dp)
            ) {
                Text(api.coachTip, color = finesseTextSec, fontSize = 12.sp, maxLines = 4, overflow = TextOverflow.Ellipsis)
            }
        }
        item {
            Spacer(modifier = Modifier.height(8.dp))
            Row(
                modifier = Modifier
                    .clip(RoundedCornerShape(8.dp))
                    .clickable { api.fetchCoachTip() }
                    .padding(horizontal = 8.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("↻", color = finesseAccent, fontSize = 12.sp)
                Spacer(modifier = Modifier.width(4.dp))
                Text("Refresh tip", color = finesseAccent, fontSize = 11.sp, fontWeight = FontWeight.Bold)
            }
        }
        item {
            Spacer(modifier = Modifier.height(4.dp))
            Row(
                modifier = Modifier
                    .clip(RoundedCornerShape(7.dp))
                    .background(finesseAccent.copy(alpha = 0.10f))
                    .padding(horizontal = 7.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("★", color = finesseAmber, fontSize = 8.sp)
                Spacer(modifier = Modifier.width(4.dp))
                
                val level = api.dashboard?.gamification?.level ?: 1
                val xp = api.dashboard?.gamification?.xpTotal ?: 0
                Text("Level $level · $xp XP", color = finesseAccentEnd, fontSize = 9.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
fun FinesseScreenHeader(icon: String, title: String, color: Color) {
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(bottom = 8.dp)) {
        Box(
            modifier = Modifier
                .size(24.dp)
                .clip(RoundedCornerShape(7.dp))
                .background(color.copy(alpha = 0.15f)),
            contentAlignment = Alignment.Center
        ) {
            Text(icon, color = color, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        }
        Spacer(modifier = Modifier.width(6.dp))
        Text(title, color = color, fontSize = 14.sp, fontWeight = FontWeight.Black)
    }
}

@Composable
fun FinesseProgressBar(value: Double, max: Double, color: Color) {
    val progress = if (max > 0) (value / max).coerceIn(0.0, 1.0) else 0.0
    Box(modifier = Modifier.fillMaxWidth(0.7f).padding(vertical = 6.dp).height(4.dp)) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            drawRoundRect(color = finesseCard, cornerRadius = androidx.compose.ui.geometry.CornerRadius(3.dp.toPx()))
            drawRoundRect(
                color = color,
                size = androidx.compose.ui.geometry.Size((size.width * progress).toFloat(), size.height),
                cornerRadius = androidx.compose.ui.geometry.CornerRadius(3.dp.toPx())
            )
        }
    }
}
