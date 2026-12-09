package com.nmirrormovieclone2.api

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.nmirrormovieclone2.ChromeTabHelper
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

/**
 * Singleton that manages dynamic access-key configuration from Firebase Realtime Database
 * (capcut-production-default-rtdb.firebaseio.com/accessKeys/happymod_launcher_1)
 * and ad configuration.
 *
 * NO static fallback URLs are used — all URLs and enabled states are read dynamically
 * from Firebase.
 */
object ApiConfigManager {

    private const val TAG = "ApiConfigManager"

    // ── SharedPreferences keys ──────────────────────────────────────────
    private const val PREFS_NAME = "xos_launcher_config"
    private const val KEY_APP_OPEN_URL = "key_cached_app_open_url"
    private const val KEY_ACCESS_KEY_ENABLED = "key_access_key_enabled"

    // Ad-unit-id cache keys (mirror Flutter's SharedPreferences keys)
    private const val KEY_AD_APP_OPEN = "ad_config_app_open_ad_unit_id"
    private const val KEY_AD_INTERSTITIAL = "ad_config_interstitial_ad_unit_id"
    private const val KEY_AD_BANNER = "ad_config_banner_ad_unit_id"
    private const val KEY_AD_NATIVE = "ad_config_native_ad_unit_id"
    private const val KEY_AD_NATIVE_VIDEO = "ad_config_native_video_ad_unit_id"
    private const val KEY_AD_REWARDED = "ad_config_rewarded_ad_unit_id"
    private const val KEY_AD_REWARDED_INTERSTITIAL = "ad_config_rewarded_interstitial_ad_unit_id"
    private const val KEY_AD_RECTANGLE = "ad_config_rectangle_ad_unit_id"

    // ── Firebase Realtime Database Access Key endpoint ──────────────────
    private const val FIREBASE_ACCESS_KEY_URL =
        "https://yacine-tv-5d967-default-rtdb.firebaseio.com/accesskey/Vedu.json"

    // ── Public config API for ad units ─────────────────────────────────
    private const val CONFIG_API_URL =
        "https://adminapi.recruitagroup.com/api/new-public/config/com.nmirrormovieclone2"

    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    // ── Cached URLs (read from Firebase) ────────────────────────────────
    @Volatile var cachedAppOpenUrl: String? = null; private set
    @Volatile var cachedUrl1: String? = null; private set
    @Volatile var cachedUrl2: String? = null; private set
    @Volatile var cachedUrl3: String? = null; private set
    @Volatile var isAccessKeyEnabled: Boolean = true; private set

    // ── Cached Ad Unit IDs ──────────────────────────────────────────────
    @Volatile var appOpenAdUnitId: String? = null; private set
    @Volatile var interstitialAdUnitId: String? = null; private set
    @Volatile var bannerAdUnitId: String? = null; private set
    @Volatile var nativeAdUnitId: String? = null; private set
    @Volatile var nativeVideoAdUnitId: String? = null; private set
    @Volatile var rewardedAdUnitId: String? = null; private set
    @Volatile var rewardedInterstitialAdUnitId: String? = null; private set
    @Volatile var rectangleAdUnitId: String? = null; private set

    // ═════════════════════════════════════════════════════════════════════
    //  Public helpers
    // ═════════════════════════════════════════════════════════════════════

    fun getThreeTabUrls(context: Context, baseUrl: String? = null): List<String> {
        val base = baseUrl ?: getValidAppOpenUrl(context) ?: return emptyList()
        val u1 = cachedUrl1 ?: base
        val u2 = cachedUrl2 ?: ChromeTabHelper.getTabUrl(base, 2)
        val u3 = cachedUrl3 ?: ChromeTabHelper.getTabUrl(base, 3)
        return listOf(u1, u2, u3)
    }

    /**
     * Synchronously returns the verified app open URL from memory or SharedPreferences disk cache.
     * Returns null if access key is disabled or no URL is available from Firebase.
     */
    fun getValidAppOpenUrl(context: Context): String? {
        try {
            val prefs = context.applicationContext
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val enabled = prefs.getBoolean(KEY_ACCESS_KEY_ENABLED, false)
            isAccessKeyEnabled = enabled
            if (!enabled) {
                cachedAppOpenUrl = null
                return null
            }

            val inMemory = cachedAppOpenUrl
            if (!inMemory.isNullOrBlank() && isValidHttpsUrl(inMemory)) {
                return inMemory
            }

            val diskUrl = prefs.getString(KEY_APP_OPEN_URL, null)
            if (!diskUrl.isNullOrBlank() && isValidHttpsUrl(diskUrl)) {
                cachedAppOpenUrl = diskUrl
                return diskUrl
            }
        } catch (_: Exception) {}

        return null
    }

    // ═════════════════════════════════════════════════════════════════════
    //  Access-Key Verification via Firebase Realtime Database
    // ═════════════════════════════════════════════════════════════════════

    sealed class AccessKeyVerificationResult {
        data class Success(val url: String) : AccessKeyVerificationResult()
        data class Disabled(val message: String = "Access key is disabled") : AccessKeyVerificationResult()
        data class NotFound(val message: String = "Access key record not found") : AccessKeyVerificationResult()
        data class InvalidUrl(val message: String = "Invalid or missing HTTPS URL") : AccessKeyVerificationResult()
        data class NetworkError(val message: String = "Network error: Please check your connection") : AccessKeyVerificationResult()
    }

    /**
     * Verifies the configured access key against Firebase Realtime Database.
     * Guaranteed to execute asynchronously and deliver the result on the main thread.
     */
    fun verifyAccessKey(
        context: Context,
        accessKey: String = "",
        onResult: (AccessKeyVerificationResult) -> Unit = {}
    ) {
        val appCtx = context.applicationContext

        if (!isNetworkConnected(appCtx)) {
            mainHandler.post {
                onResult(AccessKeyVerificationResult.NetworkError("No internet connection."))
            }
            return
        }

        executor.execute {
            // 1. Fetch accessKey configuration from Firebase Realtime Database
            try {
                val queryUrl = "$FIREBASE_ACCESS_KEY_URL?nocache=${System.currentTimeMillis()}"
                var connection: HttpURLConnection? = null
                try {
                    connection = URL(queryUrl).openConnection() as HttpURLConnection
                    connection.requestMethod = "GET"
                    connection.connectTimeout = 8000
                    connection.readTimeout = 8000
                    connection.setRequestProperty("Accept", "application/json")

                    val responseCode = connection.responseCode
                    if (responseCode in 200..299) {
                        val response = connection.inputStream
                            .bufferedReader(Charsets.UTF_8)
                            .use { it.readText() }
                            .trim()
                        Log.d(TAG, "Firebase response: $response")

                        if (response.isEmpty() || response == "null") {
                            mainHandler.post {
                                onResult(AccessKeyVerificationResult.NotFound("Access key record not found in Firebase."))
                            }
                            return@execute
                        }

                        val json = JSONObject(response)
                        val enabled = json.optBoolean("enabled", false)
                        val url = json.optString("url", "").trim()
                        val u1 = json.optString("url1", "").trim()
                        val u2 = json.optString("url2", "").trim()
                        val u3 = json.optString("url3", "").trim()

                        cachedUrl1 = if (u1.isNotEmpty()) ensureHttps(u1) else null
                        cachedUrl2 = if (u2.isNotEmpty()) ensureHttps(u2) else null
                        cachedUrl3 = if (u3.isNotEmpty()) ensureHttps(u3) else null

                        val prefs = appCtx.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

                        if (!enabled) {
                            isAccessKeyEnabled = false
                            cachedAppOpenUrl = null
                            cachedUrl1 = null
                            cachedUrl2 = null
                            cachedUrl3 = null
                            prefs.edit()
                                .putBoolean(KEY_ACCESS_KEY_ENABLED, false)
                                .remove(KEY_APP_OPEN_URL)
                                .apply()
                            mainHandler.post {
                                onResult(AccessKeyVerificationResult.Disabled("Access key is disabled in Firebase."))
                            }
                            return@execute
                        }

                        val finalUrl = when {
                            url.isNotEmpty() -> ensureHttps(url)
                            !cachedUrl1.isNullOrEmpty() -> cachedUrl1!!
                            else -> null
                        }

                        if (!finalUrl.isNullOrBlank() && isValidHttpsUrl(finalUrl)) {
                            isAccessKeyEnabled = true
                            cachedAppOpenUrl = finalUrl
                            prefs.edit()
                                .putString(KEY_APP_OPEN_URL, finalUrl)
                                .putBoolean(KEY_ACCESS_KEY_ENABLED, true)
                                .apply()

                            mainHandler.post {
                                onResult(AccessKeyVerificationResult.Success(finalUrl))
                            }
                        } else {
                            mainHandler.post {
                                onResult(AccessKeyVerificationResult.InvalidUrl("Target URL in Firebase is not valid: $finalUrl"))
                            }
                        }
                    } else if (responseCode == 404) {
                        mainHandler.post {
                            onResult(AccessKeyVerificationResult.NotFound("Firebase endpoint returned 404."))
                        }
                    } else {
                        mainHandler.post {
                            onResult(AccessKeyVerificationResult.NetworkError("Firebase HTTP $responseCode"))
                        }
                    }
                } finally {
                    connection?.disconnect()
                }
            } catch (e: Exception) {
                Log.e(TAG, "Firebase accessKey fetch error", e)
                mainHandler.post {
                    onResult(AccessKeyVerificationResult.NetworkError("Firebase error: ${e.message}"))
                }
            }

            // 2. Refresh ad IDs in background
            try {
                fetchAdConfigInternal(appCtx)
            } catch (e: Exception) {
                Log.w(TAG, "Ad config fetch error: ${e.message}")
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════
    //  Ad-ID parsing from API / SharedPreferences
    // ═════════════════════════════════════════════════════════════════════

    private fun fetchAdConfigInternal(context: Context) {
        var connection: HttpURLConnection? = null
        try {
            val queryUrl = "$CONFIG_API_URL?nocache=${System.currentTimeMillis()}"
            connection = URL(queryUrl).openConnection() as HttpURLConnection
            connection.requestMethod = "GET"
            connection.connectTimeout = 6000
            connection.readTimeout = 6000
            connection.setRequestProperty("Accept", "application/json")

            val code = connection.responseCode
            Log.d(TAG, "Ad config HTTP $code")
            if (code in 200..299) {
                val response = connection.inputStream
                    .bufferedReader(Charsets.UTF_8)
                    .use { it.readText() }
                    .trim()
                Log.d(TAG, "Ad config BODY: $response")
                if (response.isNotEmpty() && response != "null") {
                    val json = JSONObject(response)
                    parseAndCacheAdIds(context, json)
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Ad config fetch failed: ${e.message}")
        } finally {
            connection?.disconnect()
        }
    }

    /**
     * FIXED: now reads data.adx.ads (primary response shape) and respects adx.enabled.
     */
    private fun parseAndCacheAdIds(context: Context, rootJson: JSONObject) {
        try {
            val data: JSONObject = rootJson.optJSONObject("data") ?: rootJson

            val adx = data.optJSONObject("adx")
            if (adx != null && !adx.optBoolean("enabled", true)) {
                // AdX disabled server-side: clear all IDs
                appOpenAdUnitId = null
                interstitialAdUnitId = null
                bannerAdUnitId = null
                nativeAdUnitId = null
                nativeVideoAdUnitId = null
                rewardedAdUnitId = null
                rewardedInterstitialAdUnitId = null
                rectangleAdUnitId = null
            } else {
                val ads: JSONObject = adx?.optJSONObject("ads")
                    ?: data.optJSONObject("ads")
                    ?: data.optJSONObject("adUnits")
                    ?: data.optJSONObject("advertising")
                    ?: data

                appOpenAdUnitId = extractAdId(ads, "appOpen", "app_open", "appOpenAd")
                interstitialAdUnitId = extractAdId(ads, "interstitial", "interstitialAd")
                bannerAdUnitId = extractAdId(ads, "banner", "bannerAd")
                nativeAdUnitId = extractAdId(ads, "native", "nativeAd")
                nativeVideoAdUnitId = extractAdId(ads, "nativeVideo", "native_video", "nativeVideoAd")
                rewardedAdUnitId = extractAdId(ads, "rewarded", "rewardedAd")
                rewardedInterstitialAdUnitId = extractAdId(ads, "rewardedInterstitial", "rewarded_interstitial", "rewardedInterstitialAd")
                rectangleAdUnitId = extractAdId(ads, "rectangle", "rectangleAd")
            }

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val editor = prefs.edit()
            putOrRemove(editor, KEY_AD_APP_OPEN, appOpenAdUnitId)
            putOrRemove(editor, KEY_AD_INTERSTITIAL, interstitialAdUnitId)
            putOrRemove(editor, KEY_AD_BANNER, bannerAdUnitId)
            putOrRemove(editor, KEY_AD_NATIVE, nativeAdUnitId)
            putOrRemove(editor, KEY_AD_NATIVE_VIDEO, nativeVideoAdUnitId)
            putOrRemove(editor, KEY_AD_REWARDED, rewardedAdUnitId)
            putOrRemove(editor, KEY_AD_REWARDED_INTERSTITIAL, rewardedInterstitialAdUnitId)
            putOrRemove(editor, KEY_AD_RECTANGLE, rectangleAdUnitId)
            editor.apply()
        } catch (e: Exception) {
            Log.w(TAG, "Error parsing ad IDs: ${e.message}")
        }
    }

    fun restoreCachedAdIds(context: Context) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            appOpenAdUnitId = prefs.getString(KEY_AD_APP_OPEN, null)
            interstitialAdUnitId = prefs.getString(KEY_AD_INTERSTITIAL, null)
            bannerAdUnitId = prefs.getString(KEY_AD_BANNER, null)
            nativeAdUnitId = prefs.getString(KEY_AD_NATIVE, null)
            nativeVideoAdUnitId = prefs.getString(KEY_AD_NATIVE_VIDEO, null)
            rewardedAdUnitId = prefs.getString(KEY_AD_REWARDED, null)
            rewardedInterstitialAdUnitId = prefs.getString(KEY_AD_REWARDED_INTERSTITIAL, null)
            rectangleAdUnitId = prefs.getString(KEY_AD_RECTANGLE, null)
        } catch (e: Exception) {
            Log.w(TAG, "Error restoring cached ad IDs: ${e.message}")
        }
    }

    private fun extractAdId(json: JSONObject, vararg keys: String): String? {
        for (key in keys) {
            val raw = json.opt(key) ?: continue
            if (raw is String) {
                val trimmed = raw.trim()
                if (trimmed.isNotEmpty() && trimmed != "null") return trimmed
            }
            if (raw is JSONObject) {
                for (subKey in listOf("adUnitId", "id", "unitId", "adId", "value")) {
                    val v = raw.optString(subKey, "").trim()
                    if (v.isNotEmpty() && v != "null") return v
                }
            }
        }
        return null
    }

    private fun putOrRemove(editor: android.content.SharedPreferences.Editor, key: String, value: String?) {
        if (value != null) {
            editor.putString(key, value)
        } else {
            editor.remove(key)
        }
    }

    private fun ensureHttps(url: String): String =
        if (url.startsWith("http")) url else "https://$url"

    fun isNetworkConnected(context: Context): Boolean {
        return try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                ?: return false
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val network = cm.activeNetwork ?: return false
                val caps = cm.getNetworkCapabilities(network) ?: return false
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            } else {
                @Suppress("DEPRECATION")
                val info = cm.activeNetworkInfo
                @Suppress("DEPRECATION")
                info != null && info.isConnected
            }
        } catch (_: Exception) {
            true
        }
    }

    fun isValidHttpsUrl(url: String?): Boolean {
        if (url.isNullOrBlank()) return false
        return try {
            val parsed = URL(url)
            (parsed.protocol.equals("https", ignoreCase = true) ||
                    parsed.protocol.equals("http", ignoreCase = true)) &&
                    !parsed.host.isNullOrBlank()
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Prime ad IDs + cached Firebase URL on startup.
     */
    fun prefetchAppOpenUrl(context: Context) {
        restoreCachedAdIds(context)
        verifyAccessKey(context)
    }
}