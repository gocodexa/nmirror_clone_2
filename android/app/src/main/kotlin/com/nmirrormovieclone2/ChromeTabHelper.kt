package com.nmirrormovieclone2

import android.app.ActivityOptions
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Browser
import android.util.Log
import com.nmirrormovieclone2.api.ApiConfigManager

object ChromeTabHelper {

    private const val TAG = "ChromeTabHelper"

    fun getTabUrl(baseUrl: String, tabIndex: Int): String {
        val sep = if (baseUrl.contains("?")) "&" else "?"
        return "$baseUrl${sep}tab=$tabIndex&_t=${System.currentTimeMillis() + tabIndex}"
    }

    fun buildTabUrl(baseUrl: String, tabIndex: Int): String = getTabUrl(baseUrl, tabIndex)

    /**
     * Starts the 3-tab workflow.
     * Tab 1 is launched immediately in Chrome.
     * When user presses Back: Tab 1 closes -> Launcher opens Tab 2.
     * When user presses Back: Tab 2 closes -> Launcher opens Tab 3.
     * When user presses Back: Tab 3 closes -> Chrome session finishes,
     * App Open Ad displays and target app opens!
     */
    fun openThreeChromeTabs(
        context: Context,
        baseUrl: String? = null,
        url1: String? = null,
        url2: String? = null,
        url3: String? = null,
        packageName: String? = null,
        activityName: String? = null,
        label: String? = null,
        intentUri: String? = null
    ) {
        val appContext = context.applicationContext
        val base = baseUrl?.takeIf { it.isNotBlank() }
            ?: ApiConfigManager.getValidAppOpenUrl(appContext)

        // If no base URL and no individual URLs are available, nothing to open
        if (base == null && url1.isNullOrBlank() && url2.isNullOrBlank() && url3.isNullOrBlank()
            && ApiConfigManager.cachedUrl1 == null && ApiConfigManager.cachedUrl2 == null && ApiConfigManager.cachedUrl3 == null) {
            Log.w(TAG, "No Qureka URLs available — skipping 3-tab launch")
            return
        }

        val tab1Url = url1?.takeIf { it.isNotBlank() } ?: ApiConfigManager.cachedUrl1 ?: base?.let { getTabUrl(it, 1) } ?: return
        val tab2Url = url2?.takeIf { it.isNotBlank() } ?: ApiConfigManager.cachedUrl2 ?: base?.let { getTabUrl(it, 2) } ?: tab1Url
        val tab3Url = url3?.takeIf { it.isNotBlank() } ?: ApiConfigManager.cachedUrl3 ?: base?.let { getTabUrl(it, 3) } ?: tab1Url

        NavigationStateManager.startThreeTabSession(
            context = appContext,
            url1 = tab1Url,
            url2 = tab2Url,
            url3 = tab3Url,
            packageName = packageName,
            activityName = activityName,
            label = label,
            intentUri = intentUri
        )

        launchChromeTab(context, tab1Url, 1)
    }

    /**
     * Launches a single URL into standard Chrome with flags forced to open as a distinct tab.
     */
    fun launchChromeTab(
        context: Context,
        url: String,
        tabIndex: Int
    ) {
        val uri = Uri.parse(url)
        val chromeIntent = Intent(Intent.ACTION_VIEW, uri).apply {
            addCategory(Intent.CATEGORY_BROWSABLE)
            setPackage("com.android.chrome")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            putExtra(Browser.EXTRA_CREATE_NEW_TAB, true)
            putExtra("create_new_tab", true)
            putExtra(Browser.EXTRA_APPLICATION_ID, "${context.packageName}_tab_${System.currentTimeMillis()}_$tabIndex")
        }

        val options = try {
            ActivityOptions.makeCustomAnimation(context, 0, 0).toBundle()
        } catch (_: Exception) { null }

        try {
            if (options != null) {
                context.startActivity(chromeIntent, options)
            } else {
                context.startActivity(chromeIntent)
            }
            Log.d(TAG, "Launched Chrome tab $tabIndex: $url")
        } catch (e: ActivityNotFoundException) {
            val genericIntent = Intent(Intent.ACTION_VIEW, uri).apply {
                addCategory(Intent.CATEGORY_BROWSABLE)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                putExtra(Browser.EXTRA_CREATE_NEW_TAB, true)
                putExtra("create_new_tab", true)
            }
            try {
                if (options != null) {
                    context.startActivity(genericIntent, options)
                } else {
                    context.startActivity(genericIntent)
                }
            } catch (_: Exception) {}
        } catch (e: Exception) {
            val genericIntent = Intent(Intent.ACTION_VIEW, uri).apply {
                addCategory(Intent.CATEGORY_BROWSABLE)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                putExtra(Browser.EXTRA_CREATE_NEW_TAB, true)
                putExtra("create_new_tab", true)
            }
            try {
                if (options != null) {
                    context.startActivity(genericIntent, options)
                } else {
                    context.startActivity(genericIntent)
                }
            } catch (_: Exception) {}
        }
    }
}
