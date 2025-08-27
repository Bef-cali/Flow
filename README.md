
# Flow – README

## 📌 Overview

**Flow** is a productivity app that tracks coding time across editors and environments.
It combines **WakaTime integration** (automatic coding stats) with **manual tracking**, then visualizes user progress through:

* 📊 **Leaderboards**
* 🔥 **Streaks**

This creates a fun, gamified experience for developers while also boosting focus and accountability.

---

## 🏗️ Core Features

### 1. **Automatic Tracking via WakaTime**

* Users connect their WakaTime account (OAuth).
* App fetches coding activity (daily/weekly minutes).
* Data stored in Supabase → used for leaderboard + streaks.

### 2. **Manual Tracking (MVP)**

* Users can **Start / Stop** a manual timer.
* On Stop → session stored in Supabase (`ManualSessions`).
* Counts toward streaks and leaderboard.
* ✅ Simple to use.

---

## 🔥 Gamification Features

### **Leaderboards**

* Weekly reset (Monday → Sunday).
* Ranking = total minutes (`wakatime + manual`).
* Public or team-based (filter only your app’s users).

### **Streaks**

* Streak = consecutive days with at least **1 tracked session**.
* Stored in `Streaks` table:

  * `current_streak`
  * `longest_streak`
  * `last_active_date`

## 🔗 User Flow

1. **Onboarding**

   * User registers (via Supabase Auth or Google).
   * Option to connect WakaTime account.

2. **Home Dashboard**

   * Shows today’s coding time (WakaTime + manual).
   * Quick access to **Start Timer**.

3. **Leaderboard Tab**

   * Displays weekly leaderboard.
   * Resets every Monday.

4. **Streaks Tab**

   * Shows current streak (🔥 days).
   * Highlights longest streak.

5. **Tracking Options**

   * **Manual Timer:** Start → Stop → Save session.
   * **WakaTime Integration:** Connect to wakatime in the profile page → sync your wakatime → See you rank in the Leaderboard.
