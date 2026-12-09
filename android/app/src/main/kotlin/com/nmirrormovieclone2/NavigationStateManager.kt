package com.nmirrormovieclone2

import android.content.Context
import android.util.Log

object NavigationStateManager {

    private const val TAG = "NavigationStateManager"
    private const val PREFS_NAME = "xos_launcher_nav_state"

    private const val KEY_PENDING_PACKAGE = "pending_pkg"
    private const val KEY_PENDING_ACTIVITY = "pending_activity"
    private const val KEY_PENDING_LABEL = "pending_label"
    private const val KEY_PENDING_INTENT_URI = "pending_intent_uri"
    private const val KEY_BROWSER_OPENED = "browser_opened"
    private const val KEY_WAITING_FOR_CHROME_RETURN = "waiting_for_chrome_return"
    private const val KEY_TIMESTAMP = "timestamp"
    private const val KEY_CURRENT_TAB_STEP = "current_tab_step"
    private const val KEY_TAB1_URL = "tab1_url"
    private const val KEY_TAB2_URL = "tab2_url"
    private const val KEY_TAB3_URL = "tab3_url"

    // In-memory static cache surviving activity recreation within the process
    @Volatile
    private var memPackage: String? = null
    @Volatile
    private var memActivity: String? = null
    @Volatile
    private var memLabel: String? = null
    @Volatile
    private var memIntentUri: String? = null
    @Volatile
    private var memBrowserOpened: Boolean = false
    @Volatile
    private var memWaitingForChromeReturn: Boolean = false
    @Volatile
    private var memTimestamp: Long = 0L
    @Volatile
    private var memCurrentTabStep: Int = 0
    @Volatile
    private var memTab1Url: String? = null
    @Volatile
    private var memTab2Url: String? = null
    @Volatile
    private var memTab3Url: String? = null

    data class PendingApp(
        val packageName: String,
        val activityName: String?,
        val label: String?,
        val intentUri: String? = null
    )

    /**
     * Initializes the 3-tab session.
     * Step 1 starts immediately by launching Tab 1.
     * Back Press 1 -> closes Tab 1 and advances to Tab 2.
     * Back Press 2 -> closes Tab 2 and advances to Tab 3.
     * Back Press 3 -> closes Tab 3 and finishes session (showing ad & opening pending app).
     */
    fun startThreeTabSession(
        context: Context,
        url1: String,
        url2: String,
        url3: String,
        packageName: String? = null,
        activityName: String? = null,
        label: String? = null,
        intentUri: String? = null
    ) {
        val now = System.currentTimeMillis()
        memWaitingForChromeReturn = true
        memBrowserOpened = true
        memTimestamp = now
        memCurrentTabStep = 1
        memTab1Url = url1
        memTab2Url = url2
        memTab3Url = url3
        memPackage = packageName
        memActivity = activityName
        memLabel = label
        memIntentUri = intentUri

        try {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_WAITING_FOR_CHROME_RETURN, true)
                .putBoolean(KEY_BROWSER_OPENED, true)
                .putLong(KEY_TIMESTAMP, now)
                .putInt(KEY_CURRENT_TAB_STEP, 1)
                .putString(KEY_TAB1_URL, url1)
                .putString(KEY_TAB2_URL, url2)
                .putString(KEY_TAB3_URL, url3)
                .putString(KEY_PENDING_PACKAGE, packageName)
                .putString(KEY_PENDING_ACTIVITY, activityName)
                .putString(KEY_PENDING_LABEL, label)
                .putString(KEY_PENDING_INTENT_URI, intentUri)
                .apply()
            Log.d(TAG, "Started 3-tab session at step 1. Target: $packageName")
        } catch (e: Exception) {
            Log.e(TAG, "Error starting 3-tab session", e)
        }
    }

    fun isWaitingForChromeReturn(context: Context): Boolean {
        val now = System.currentTimeMillis()
        if (memWaitingForChromeReturn) {
            val elapsed = now - memTimestamp
            if (elapsed in 0..(15 * 60 * 1000)) {
                return true
            } else if (elapsed > 15 * 60 * 1000) {
                memWaitingForChromeReturn = false
            }
        }
        return try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val waiting = prefs.getBoolean(KEY_WAITING_FOR_CHROME_RETURN, false)
            val ts = prefs.getLong(KEY_TIMESTAMP, 0L)
            val elapsed = now - ts
            waiting && (elapsed in 0..(15 * 60 * 1000))
        } catch (_: Exception) {
            false
        }
    }

    fun getCurrentTabStep(context: Context): Int {
        if (memCurrentTabStep > 0) return memCurrentTabStep
        return try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val step = prefs.getInt(KEY_CURRENT_TAB_STEP, 1)
            memCurrentTabStep = step
            step
        } catch (_: Exception) {
            1
        }
    }

    fun advanceTabStep(context: Context, nextStep: Int) {
        memCurrentTabStep = nextStep
        memTimestamp = System.currentTimeMillis()
        try {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putInt(KEY_CURRENT_TAB_STEP, nextStep)
                .putLong(KEY_TIMESTAMP, memTimestamp)
                .apply()
            Log.d(TAG, "Advanced tab step to: $nextStep")
        } catch (e: Exception) {
            Log.e(TAG, "Error advancing tab step", e)
        }
    }

    fun getTabUrl(context: Context, tabIndex: Int): String? {
        return when (tabIndex) {
            1 -> memTab1Url ?: try {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getString(KEY_TAB1_URL, null)
            } catch (_: Exception) { null }
            2 -> memTab2Url ?: try {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getString(KEY_TAB2_URL, null)
            } catch (_: Exception) { null }
            3 -> memTab3Url ?: try {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).getString(KEY_TAB3_URL, null)
            } catch (_: Exception) { null }
            else -> null
        }
    }

    fun hasPendingLaunch(context: Context): Boolean {
        if (memBrowserOpened && (!memPackage.isNullOrBlank() || !memIntentUri.isNullOrBlank())) {
            return true
        }
        return try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.getBoolean(KEY_BROWSER_OPENED, false) &&
                    (!prefs.getString(KEY_PENDING_PACKAGE, null).isNullOrBlank() ||
                     !prefs.getString(KEY_PENDING_INTENT_URI, null).isNullOrBlank())
        } catch (_: Exception) {
            false
        }
    }

    fun getPendingLaunch(context: Context): PendingApp? {
        var pkg = memPackage
        var act = memActivity
        var lbl = memLabel
        var uri = memIntentUri
        var opened = memBrowserOpened
        var ts = memTimestamp

        if (!opened || (pkg.isNullOrBlank() && uri.isNullOrBlank())) {
            try {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                opened = prefs.getBoolean(KEY_BROWSER_OPENED, false)
                pkg = prefs.getString(KEY_PENDING_PACKAGE, null)
                act = prefs.getString(KEY_PENDING_ACTIVITY, null)
                lbl = prefs.getString(KEY_PENDING_LABEL, null)
                uri = prefs.getString(KEY_PENDING_INTENT_URI, null)
                ts = prefs.getLong(KEY_TIMESTAMP, 0L)
            } catch (e: Exception) {
                Log.e(TAG, "Error reading pending launch from disk", e)
            }
        }

        if (opened && (!pkg.isNullOrBlank() || !uri.isNullOrBlank())) {
            if (System.currentTimeMillis() - ts < 15 * 60 * 1000) {
                return PendingApp(pkg ?: "", act, lbl, uri)
            }
        }
        return null
    }

    fun consumePendingLaunch(context: Context): PendingApp? {
        val pending = getPendingLaunch(context)
        clear(context)
        return pending
    }

    fun clear(context: Context) {
        memPackage = null
        memActivity = null
        memLabel = null
        memIntentUri = null
        memBrowserOpened = false
        memWaitingForChromeReturn = false
        memTimestamp = 0L
        memCurrentTabStep = 0
        memTab1Url = null
        memTab2Url = null
        memTab3Url = null
        try {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .clear()
                .apply()
            Log.d(TAG, "Navigation state cleared")
        } catch (_: Exception) {}
    }
}
