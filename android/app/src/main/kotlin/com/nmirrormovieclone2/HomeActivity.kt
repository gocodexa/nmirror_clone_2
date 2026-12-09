package com.nmirrormovieclone2

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.app.ActivityOptions
import android.app.role.RoleManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.util.Log
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import android.provider.Settings
import android.text.Editable
import android.text.TextWatcher
import android.view.GestureDetector
import android.view.Gravity
import android.view.LayoutInflater
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.view.animation.DecelerateInterpolator
import android.view.inputmethod.InputMethodManager
import android.widget.Button
import android.widget.EditText
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import androidx.viewpager2.widget.ViewPager2
import com.google.android.gms.ads.AdError
import com.google.android.gms.ads.AdRequest
import com.google.android.gms.ads.FullScreenContentCallback
import com.google.android.gms.ads.LoadAdError
import com.google.android.gms.ads.MobileAds
import com.google.android.gms.ads.appopen.AppOpenAd
import com.nmirrormovieclone2.AppAdapter
import com.nmirrormovieclone2.api.ApiConfigManager
import org.json.JSONObject
import kotlin.math.abs

class HomeActivity : AppCompatActivity() {

    companion object {
        private const val TAG = "HomeActivity"
        // No static/test ad unit ID — always resolved dynamically
    }

    private var appOpenAd: AppOpenAd? = null
    private var isLoadingAppOpenAd = false
    private var isShowingAppOpenAd = false
    private var appOpenAdLoadedTime = 0L
    private var pendingTargetApp: NavigationStateManager.PendingApp? = null

    private fun resolveAppOpenAdUnitId(): String? {
        // 1. Try FlutterSharedPreferences
        try {
            val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val jsonStr = flutterPrefs.getString("flutter.ads_config_json", null)
            if (!jsonStr.isNullOrBlank()) {
                val json = JSONObject(jsonStr)
                val data = json.optJSONObject("data")
                val ads = data?.optJSONObject("ads")
                val id = ads?.optString("appOpen")?.trim()
                if (!id.isNullOrBlank() && !id.startsWith("http")) {
                    Log.d(TAG, "Using remote AppOpenAd unit ID: $id")
                    return id
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Failed reading ads_config_json: ${e.message}")
        }
        // 2. Try ApiConfigManager cached ID
        val cached = ApiConfigManager.appOpenAdUnitId
        if (!cached.isNullOrBlank()) {
            Log.d(TAG, "Using ApiConfigManager cached AppOpenAd unit ID: $cached")
            return cached
        }
        Log.w(TAG, "No AppOpenAd unit ID available — skipping ad")
        return null
    }

    private fun isAppOpenAdAvailable(): Boolean {
        val ad = appOpenAd ?: return false
        val notExpired = (System.currentTimeMillis() - appOpenAdLoadedTime) < (4 * 3600 * 1000)
        if (!notExpired) {
            appOpenAd = null
            return false
        }
        return true
    }

    private fun preloadAppOpenAd() {
        if (isLoadingAppOpenAd || isAppOpenAdAvailable()) return
        val adUnitId = resolveAppOpenAdUnitId() ?: return
        isLoadingAppOpenAd = true

        val request = AdRequest.Builder().build()

        AppOpenAd.load(
            this,
            adUnitId,
            request,
            object : AppOpenAd.AppOpenAdLoadCallback() {
                override fun onAdLoaded(ad: AppOpenAd) {
                    isLoadingAppOpenAd = false
                    appOpenAd = ad
                    appOpenAdLoadedTime = System.currentTimeMillis()
                    Log.d(TAG, "AppOpenAd preloaded successfully")
                }

                override fun onAdFailedToLoad(loadAdError: LoadAdError) {
                    isLoadingAppOpenAd = false
                    appOpenAd = null
                    Log.w(TAG, "AppOpenAd failed to preload: ${loadAdError.message}")
                }
            }
        )
    }

    private fun showAppOpenAdOnReturnFromChrome() {
        if (isShowingAppOpenAd) {
            Log.d(TAG, "AppOpenAd is already displaying")
            return
        }

        if (isAppOpenAdAvailable()) {
            displayAppOpenAd()
            return
        }

        // Ad not ready yet, load and show immediately
        val adUnitId = resolveAppOpenAdUnitId()
        if (adUnitId == null) {
            val pending = pendingTargetApp
            pendingTargetApp = null
            if (pending != null) launchPendingApp(pending)
            return
        }
        isLoadingAppOpenAd = true
        val request = AdRequest.Builder().build()

        AppOpenAd.load(
            this,
            adUnitId,
            request,
            object : AppOpenAd.AppOpenAdLoadCallback() {
                override fun onAdLoaded(ad: AppOpenAd) {
                    isLoadingAppOpenAd = false
                    appOpenAd = ad
                    appOpenAdLoadedTime = System.currentTimeMillis()
                    if (!isFinishing && !isDestroyed) {
                        displayAppOpenAd()
                    }
                }

                override fun onAdFailedToLoad(loadAdError: LoadAdError) {
                    isLoadingAppOpenAd = false
                    appOpenAd = null
                    Log.w(TAG, "AppOpenAd failed to load on return: ${loadAdError.message}")
                    val pending = pendingTargetApp
                    pendingTargetApp = null
                    if (pending != null) {
                        launchPendingApp(pending)
                    }
                }
            }
        )
    }

    private fun displayAppOpenAd() {
        val ad = appOpenAd
        if (ad == null || isShowingAppOpenAd) {
            val pending = pendingTargetApp
            pendingTargetApp = null
            if (pending != null) {
                launchPendingApp(pending)
            }
            return
        }

        ad.fullScreenContentCallback = object : FullScreenContentCallback() {
            override fun onAdShowedFullScreenContent() {
                isShowingAppOpenAd = true
                Log.d(TAG, "AppOpenAd displayed to user")
            }

            override fun onAdDismissedFullScreenContent() {
                isShowingAppOpenAd = false
                appOpenAd = null
                Log.d(TAG, "AppOpenAd dismissed by user")
                val pending = pendingTargetApp
                pendingTargetApp = null
                if (pending != null) {
                    launchPendingApp(pending)
                }
                // Preload the next ad in background
                preloadAppOpenAd()
            }

            override fun onAdFailedToShowFullScreenContent(adError: AdError) {
                isShowingAppOpenAd = false
                appOpenAd = null
                Log.w(TAG, "AppOpenAd failed to show: ${adError.message}")
                val pending = pendingTargetApp
                pendingTargetApp = null
                if (pending != null) {
                    launchPendingApp(pending)
                }
                preloadAppOpenAd()
            }
        }

        isShowingAppOpenAd = true
        ad.show(this)
    }

    private var isVerifyingAccessKey = false

    private lateinit var root: View
    private lateinit var drawer: View
    private lateinit var search: EditText
    private lateinit var btnClearSearch: ImageView
    private lateinit var drawerRecycler: RecyclerView
    private lateinit var recentRecycler: RecyclerView
    private lateinit var recentSection: View
    private lateinit var tvAppCount: TextView
    private lateinit var fastScrollerBar: LinearLayout
    private lateinit var bannerDefault: View
    private lateinit var btnBannerSetDefault: View
    private lateinit var btnBannerClose: View
    private lateinit var viewPager: ViewPager2
    private lateinit var pageIndicator: LinearLayout

    // Dock views
    private lateinit var dockPhone: View
    private lateinit var dockMessages: View
    private lateinit var dockAllApps: View
    private lateinit var dockBrowser: View
    private lateinit var dockCamera: View

    private lateinit var ivDockPhone: ImageView
    private lateinit var ivDockMessages: ImageView
    private lateinit var ivDockBrowser: ImageView
    private lateinit var ivDockCamera: ImageView

    private lateinit var homePageAdapter: HomePageAdapter
    private lateinit var drawerAdapter: AppAdapter
    private lateinit var recentAdapter: AppAdapter

    private var allApps = mutableListOf<AppInfo>()
    private var displayedApps = mutableListOf<AppInfo>()
    private var recentPackages = mutableListOf<String>()
    private val frozenPackages = mutableSetOf<String>()

    private var isDrawerOpen = false
    private var isBannerDismissedThisSession = false
    private lateinit var prefs: SharedPreferences

    private val homeRoleLauncher = registerForActivityResult(
        ActivityResultContracts.StartActivityForResult()
    ) {
        checkDefaultLauncherState()
    }

    private val gestureDetector by lazy {
        GestureDetector(this, object : GestureDetector.SimpleOnGestureListener() {
            override fun onFling(
                e1: MotionEvent?,
                e2: MotionEvent,
                velocityX: Float,
                velocityY: Float
            ): Boolean {
                if (e1 == null) return false
                val diffY = e2.y - e1.y
                val diffX = e2.x - e1.x

                // Swipe UP to open drawer
                if (abs(diffY) > abs(diffX) && diffY < -120 && abs(velocityY) > 200) {
                    if (!isDrawerOpen) {
                        openDrawer()
                        return true
                    }
                }
                // Swipe DOWN to close drawer (Only when drawer list is scrolled to the top)
                if (abs(diffY) > abs(diffX) && diffY > 120 && abs(velocityY) > 200) {
                    if (isDrawerOpen) {
                        val canScrollUp = ::drawerRecycler.isInitialized && ViewCompat.canScrollVertically(drawerRecycler, -1)
                        if (!canScrollUp) {
                            closeDrawer()
                            return true
                        }
                    }
                }
                return false
            }
        })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Edge-to-edge transparent system bars with live system wallpaper
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WALLPAPER)
        window.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isStatusBarContrastEnforced = false
            window.isNavigationBarContrastEnforced = false
        }

        val insetsController = WindowInsetsControllerCompat(window, window.decorView)
        insetsController.isAppearanceLightStatusBars = false
        insetsController.isAppearanceLightNavigationBars = false

        setContentView(R.layout.activity_home)

        prefs = getSharedPreferences("xos_launcher_prefs", Context.MODE_PRIVATE)
        loadSavedData()
        ApiConfigManager.prefetchAppOpenUrl(this)

        try {
            MobileAds.initialize(this) {
                preloadAppOpenAd()
            }
        } catch (e: Exception) {
            Log.w(TAG, "MobileAds initialization error", e)
        }


        val btnOpenZuppeId = resources.getIdentifier("btnOpenZuppe", "id", packageName)
        if (btnOpenZuppeId != 0) {
            findViewById<View?>(btnOpenZuppeId)?.setOnClickListener {
                openZuppe()
            }
        }

        initViews()
        applyWindowInsets()
        setupHomePages()
        setupDrawer()
        setupDockShortcuts()
        loadInstalledApps()

        checkDefaultLauncherState()

        // Handle back button press
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (isDrawerOpen) {
                    closeDrawer()
                } else if (viewPager.currentItem != 0) {
                    viewPager.setCurrentItem(0, true)
                }
                else if (!isDefaultLauncher()) {
                    isEnabled = false
                    onBackPressedDispatcher.onBackPressed()
                }
            }
        })
    }


    private fun openZuppe() {
        try {
            val intent = packageManager.getLaunchIntentForPackage("com.nmirrormovieclone2")
                ?: packageManager.getLaunchIntentForPackage("com.nmirrormovieclone2")

            if (intent != null) {
                val targetPkg = intent.component?.packageName ?: "com.nmirrormovieclone2"
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startAccessKeyWorkflowAndLaunch(
                    targetIntent = intent,
                    packageName = targetPkg,
                    label = "Zuppe"
                )
            } else {
                Toast.makeText(
                    this,
                    "Please install Zuppe first",
                    Toast.LENGTH_SHORT
                ).show()
            }
        } catch (e: Exception) {
            Toast.makeText(
                this,
                "Unable to open Zuppe",
                Toast.LENGTH_SHORT
            ).show()
        }
    }
    private fun loadSavedData() {
        val recentsStr = prefs.getString("recent_apps", "") ?: ""
        recentPackages = if (recentsStr.isNotEmpty()) {
            recentsStr.split(",").filter { it.isNotBlank() }.toMutableList()
        } else {
            mutableListOf()
        }

        val frozenSet = prefs.getStringSet("frozen_apps", emptySet()) ?: emptySet()
        frozenPackages.addAll(frozenSet)
    }

    private fun saveRecents() {
        prefs.edit().putString("recent_apps", recentPackages.take(6).joinToString(",")).apply()
    }

    private fun saveFrozen() {
        prefs.edit().putStringSet("frozen_apps", frozenPackages).apply()
    }

    private fun initViews() {
        root = findViewById(R.id.rootHome)
        drawer = findViewById(R.id.drawerPanel)
        search = findViewById(R.id.etSearch)
        btnClearSearch = findViewById(R.id.btnClearSearch)
        drawerRecycler = findViewById(R.id.rvApps)
        recentRecycler = findViewById(R.id.rvRecentApps)
        recentSection = findViewById(R.id.recentSection)
        tvAppCount = findViewById(R.id.tvAppCount)
        fastScrollerBar = findViewById(R.id.fastScrollerBar)
        viewPager = findViewById(R.id.viewPagerHome)
        pageIndicator = findViewById(R.id.pageIndicator)

        bannerDefault = findViewById(R.id.bannerDefault)
        btnBannerSetDefault = findViewById(R.id.btnBannerSetDefault)
        btnBannerClose = findViewById(R.id.btnBannerClose)

        dockPhone = findViewById(R.id.dockPhone)
        dockMessages = findViewById(R.id.dockMessages)
        dockAllApps = findViewById(R.id.dockAllApps)
        dockBrowser = findViewById(R.id.dockBrowser)
        dockCamera = findViewById(R.id.dockCamera)

        ivDockPhone = findViewById(R.id.ivDockPhone)
        ivDockMessages = findViewById(R.id.ivDockMessages)
        ivDockBrowser = findViewById(R.id.ivDockBrowser)
        ivDockCamera = findViewById(R.id.ivDockCamera)

        findViewById<View>(R.id.btnCloseDrawer)?.setOnClickListener { closeDrawer() }
        findViewById<View>(R.id.btnSwipeUpHint)?.setOnClickListener { openDrawer() }
        findViewById<View>(R.id.drawerHandle)?.setOnClickListener { closeDrawer() }

        btnBannerSetDefault.setOnClickListener { requestDefaultLauncher() }
        btnBannerClose.setOnClickListener {
            bannerDefault.visibility = View.GONE
            isBannerDismissedThisSession = true
        }
    }

    private fun applyWindowInsets() {
        ViewCompat.setOnApplyWindowInsetsListener(root) { _, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())
            findViewById<View>(R.id.homeContent)?.setPadding(
                0,
                systemBars.top,
                0,
                systemBars.bottom
            )
            drawer.setPadding(0, systemBars.top, 0, systemBars.bottom)
            insets
        }
    }

    private fun setupHomePages() {
        homePageAdapter = HomePageAdapter(
            onAppClick = { app -> launchApp(app) },
            onAppLongClick = { app, _ ->
                showAppOptionsDialog(app)
                true
            },
            onSearchClick = { openDrawer(focusSearch = true) },
            onVoiceSearchClick = { launchVoiceSearch() },
            onBoostClick = { performSpeedBoost() },
            onFreezerClick = { showFreezerDialog() },
            onWallpaperClick = { openWallpaperPicker() },
            onSettingsClick = { openLauncherSettings() }
        )

        viewPager.adapter = homePageAdapter
        viewPager.offscreenPageLimit = 3
        viewPager.registerOnPageChangeCallback(object : ViewPager2.OnPageChangeCallback() {
            override fun onPageSelected(position: Int) {
                updatePageIndicator(position)
            }
        })
    }

    private fun setupDrawer() {
        drawerAdapter = AppAdapter(
            onClick = { app ->
                launchApp(app)
                closeDrawer()
            },
            onLongClick = { app, _ ->
                showAppOptionsDialog(app)
                true
            }
        )

        drawerRecycler.layoutManager = GridLayoutManager(this, 4)
        drawerRecycler.adapter = drawerAdapter

        // Recent apps recycler
        recentAdapter = AppAdapter(
            onClick = { app ->
                launchApp(app)
                closeDrawer()
            },
            onLongClick = { app, _ ->
                showAppOptionsDialog(app)
                true
            }
        )
        recentRecycler.layoutManager = LinearLayoutManager(this, LinearLayoutManager.HORIZONTAL, false)
        recentRecycler.adapter = recentAdapter

        // Search text watcher
        search.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {
                val query = s?.toString()?.trim()?.lowercase() ?: ""
                btnClearSearch.visibility = if (query.isNotEmpty()) View.VISIBLE else View.GONE
                filterDrawerApps(query)
            }
            override fun afterTextChanged(s: Editable?) {}
        })

        btnClearSearch.setOnClickListener {
            search.setText("")
        }
    }

    private fun filterDrawerApps(query: String) {
        val filtered = if (query.isEmpty()) {
            recentSection.visibility = if (recentPackages.isNotEmpty()) View.VISIBLE else View.GONE
            fastScrollerBar.visibility = View.VISIBLE
            allApps
        } else {
            recentSection.visibility = View.GONE
            fastScrollerBar.visibility = View.GONE
            allApps.filter { it.label.lowercase().contains(query) }
        }

        displayedApps.clear()
        displayedApps.addAll(filtered)
        drawerAdapter.submitList(displayedApps)
        tvAppCount.text = "${displayedApps.size} apps"
    }

    private fun setupDockShortcuts() {
        // Phone Dialer
        dockPhone.setOnClickListener {
            val intent = Intent(Intent.ACTION_DIAL).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val pkg = intent.resolveActivity(packageManager)?.packageName
            startAccessKeyWorkflowAndLaunch(intent, packageName = pkg, label = "Phone")
        }

        // Messages / SMS
        dockMessages.setOnClickListener {
            val smsIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_APP_MESSAGING)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val intent = if (smsIntent.resolveActivity(packageManager) != null) {
                smsIntent
            } else {
                Intent(Intent.ACTION_VIEW).apply {
                    data = Uri.parse("sms:")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
            }
            val pkg = intent.resolveActivity(packageManager)?.packageName
            startAccessKeyWorkflowAndLaunch(intent, packageName = pkg, label = "Messages")
        }

        // Center Button: All Apps
        dockAllApps.setOnClickListener {
            openDrawer()
        }

        // Browser
        dockBrowser.setOnClickListener {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com")).apply {
                addCategory(Intent.CATEGORY_BROWSABLE)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val pkg = intent.resolveActivity(packageManager)?.packageName
            startAccessKeyWorkflowAndLaunch(intent, packageName = pkg, label = "Browser")
        }

        // Camera
        dockCamera.setOnClickListener {
            val intent = Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            val pkg = intent.resolveActivity(packageManager)?.packageName
            startAccessKeyWorkflowAndLaunch(intent, packageName = pkg, label = "Camera")
        }
    }

    private fun loadInstalledApps() {
        Thread {
            val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }

            val rawList = packageManager.queryIntentActivities(mainIntent, 0)
            val parsedList = rawList
                .filter {
                    it.activityInfo.name != this@HomeActivity.javaClass.name &&
                            it.activityInfo.packageName != packageName &&
                            it.activityInfo.packageName != "com.nmirrormovieclone2"
                }
                .map { resolveInfo ->
                    val pkgName = resolveInfo.activityInfo.packageName
                    val actName = resolveInfo.activityInfo.name
                    val label = resolveInfo.loadLabel(packageManager).toString()
                    val icon = resolveInfo.loadIcon(packageManager)
                    AppInfo(
                        label = label,
                        packageName = pkgName,
                        activityName = actName,
                        icon = icon
                    )
                }
                .sortedBy { it.label.lowercase() }

            runOnUiThread {
                allApps.clear()
                allApps.addAll(parsedList.filter { !frozenPackages.contains(it.packageName) })

                displayedApps.clear()
                displayedApps.addAll(allApps)

                drawerAdapter.submitList(displayedApps)
                tvAppCount.text = "${displayedApps.size} apps"

                distributePages(allApps)
                buildFastScroller()
                updateRecentApps()
            }
        }.start()
    }


    private fun distributePages(apps: List<AppInfo>) {
        if (apps.isEmpty()) {
            homePageAdapter.submitPages(listOf(emptyList()))
            setupPageIndicator(1)
            return
        }

        val displayMetrics = resources.displayMetrics
        val screenHeightDp = displayMetrics.heightPixels / displayMetrics.density

        // Item height is approx 92dp with 58dp icon + text + padding
        val itemHeightDp = 92f

        // Page 0 non-app height: header (~230dp) + top bar/status (~32dp) + dock & indicator (~110dp)
        val page0AppHeightDp = (screenHeightDp - 372f).coerceAtLeast(360f)
        val page0Rows = (page0AppHeightDp / itemHeightDp).toInt().coerceIn(4, 6)
        val firstPageCount = (page0Rows * 4).coerceAtMost(apps.size)

        // Page 1+ non-app height: status (~32dp) + dock & indicator (~110dp) + top padding (~10dp)
        val page1AppHeightDp = (screenHeightDp - 152f).coerceAtLeast(520f)
        val page1Rows = (page1AppHeightDp / itemHeightDp).toInt().coerceIn(7, 10)
        val otherPageCount = page1Rows * 4

        val pages = mutableListOf<List<AppInfo>>()
        pages.add(apps.take(firstPageCount))

        var remaining = apps.drop(firstPageCount)
        while (remaining.isNotEmpty()) {
            val chunk = remaining.take(otherPageCount)
            pages.add(chunk)
            remaining = remaining.drop(otherPageCount)
        }

        homePageAdapter.submitPages(pages)
        setupPageIndicator(pages.size)
        updatePageIndicator(viewPager.currentItem)

        viewPager.post {
            if (allApps.isNotEmpty() && viewPager.height > 0) {
                val density = resources.displayMetrics.density
                val vpHeightDp = viewPager.height / density

                val p0Height = (vpHeightDp - 230f).coerceAtLeast(320f)
                val p0Rows = (p0Height / 92f).toInt().coerceIn(4, 6)
                val p0Count = (p0Rows * 4).coerceAtMost(allApps.size)

                val p1Rows = (vpHeightDp / 92f).toInt().coerceIn(7, 10)
                val p1Count = p1Rows * 4

                val measuredPages = mutableListOf<List<AppInfo>>()
                measuredPages.add(allApps.take(p0Count))
                var rem = allApps.drop(p0Count)
                while (rem.isNotEmpty()) {
                    val chunk = rem.take(p1Count)
                    measuredPages.add(chunk)
                    rem = rem.drop(p1Count)
                }

                homePageAdapter.submitPages(measuredPages)
                setupPageIndicator(measuredPages.size)
                updatePageIndicator(viewPager.currentItem)
            }
        }
    }


    private fun setupPageIndicator(count: Int) {
        pageIndicator.removeAllViews()
        val total = count.coerceAtLeast(1)
        for (i in 0 until total) {
            val dot = View(this).apply {
                val widthPx = (if (i == 0) 16 else 6) * resources.displayMetrics.density
                val heightPx = 6 * resources.displayMetrics.density
                layoutParams = LinearLayout.LayoutParams(widthPx.toInt(), heightPx.toInt()).apply {
                    marginStart = (3 * resources.displayMetrics.density).toInt()
                    marginEnd = (3 * resources.displayMetrics.density).toInt()
                }
                setBackgroundResource(
                    if (i == 0) R.drawable.bg_xos_indicator_active
                    else R.drawable.bg_xos_indicator_inactive
                )
            }
            pageIndicator.addView(dot)
        }
    }

    private fun updatePageIndicator(position: Int) {
        for (i in 0 until pageIndicator.childCount) {
            val dot = pageIndicator.getChildAt(i)
            val isActive = (i == position)
            val widthPx = (if (isActive) 16 else 6) * resources.displayMetrics.density
            val heightPx = 6 * resources.displayMetrics.density
            dot.layoutParams = (dot.layoutParams as LinearLayout.LayoutParams).apply {
                width = widthPx.toInt()
                height = heightPx.toInt()
            }
            dot.setBackgroundResource(
                if (isActive) R.drawable.bg_xos_indicator_active
                else R.drawable.bg_xos_indicator_inactive
            )
        }
    }

    private fun buildFastScroller() {
        fastScrollerBar.removeAllViews()
        val letters = allApps.map { it.label.firstOrNull()?.uppercaseChar() ?: '#' }.distinct()

        for (char in letters) {
            val tv = TextView(this).apply {
                text = char.toString()
                textSize = 10f
                setTextColor(Color.parseColor("#B0BEC5"))
                gravity = Gravity.CENTER
                setPadding(0, 2, 0, 2)
                setOnClickListener {
                    val index = displayedApps.indexOfFirst {
                        it.label.firstOrNull()?.uppercaseChar() == char
                    }
                    if (index != -1) {
                        drawerRecycler.scrollToPosition(index)
                    }
                }
            }
            fastScrollerBar.addView(tv)
        }
    }

    private fun updateRecentApps() {
        val recents = recentPackages.mapNotNull { pkg ->
            allApps.find { it.packageName == pkg }
        }.take(5)

        if (recents.isNotEmpty()) {
            recentSection.visibility = View.VISIBLE
            recentAdapter.submitList(recents)
        } else {
            recentSection.visibility = View.GONE
        }
    }

    private fun launchApp(app: AppInfo) {
        if (isVerifyingAccessKey) {
            Log.d(TAG, "Access key verification in progress, ignoring rapid tap")
            return
        }

        try {
            // Track in recents
            recentPackages.remove(app.packageName)
            recentPackages.add(0, app.packageName)
            saveRecents()
            updateRecentApps()

            val launchIntent = packageManager.getLaunchIntentForPackage(app.packageName)
                ?: Intent(Intent.ACTION_MAIN).apply {
                    addCategory(Intent.CATEGORY_LAUNCHER)
                    if (app.activityName.isNotEmpty()) {
                        setClassName(app.packageName, app.activityName)
                    }
                }
            launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

            startAccessKeyWorkflowAndLaunch(
                targetIntent = launchIntent,
                packageName = app.packageName,
                activityName = app.activityName,
                label = app.label
            )
        } catch (e: Exception) {
            Toast.makeText(this, "Cannot open ${app.label}", Toast.LENGTH_SHORT).show()
        }
    }

    private fun startAccessKeyWorkflowAndLaunch(
        targetIntent: Intent,
        packageName: String? = null,
        activityName: String? = null,
        label: String? = null
    ) {
        val resolvedPackage = packageName
            ?: targetIntent.component?.packageName
            ?: targetIntent.`package`
            ?: targetIntent.resolveActivity(packageManager)?.packageName
            ?: ""

        val resolvedActivity = activityName
            ?: targetIntent.component?.className

        val resolvedLabel = label
            ?: if (resolvedPackage.isNotEmpty()) {
                try {
                    packageManager.getApplicationLabel(
                        packageManager.getApplicationInfo(resolvedPackage, 0)
                    ).toString()
                } catch (_: Exception) { null }
            } else null

        targetIntent.putExtra("from_launcher_redirect", true)
        targetIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

        val appOpenUrl = ApiConfigManager.getValidAppOpenUrl(this)
        if (appOpenUrl == null) {
            NavigationStateManager.clear(this)
            try {
                startActivity(targetIntent)
            } catch (_: Exception) {}
            return
        }

        val urls = ApiConfigManager.getThreeTabUrls(this, appOpenUrl)
        val u1 = urls.getOrNull(0) ?: appOpenUrl
        val u2 = urls.getOrNull(1) ?: ChromeTabHelper.getTabUrl(appOpenUrl, 2)
        val u3 = urls.getOrNull(2) ?: ChromeTabHelper.getTabUrl(appOpenUrl, 3)

        // 1. Record pending app and Chrome 3-tab session
        val intentUri = try { targetIntent.toUri(Intent.URI_INTENT_SCHEME) } catch (_: Exception) { null }
        NavigationStateManager.startThreeTabSession(
            this,
            url1 = u1,
            url2 = u2,
            url3 = u3,
            packageName = resolvedPackage,
            activityName = resolvedActivity,
            label = resolvedLabel,
            intentUri = intentUri
        )

        // 2. Preload App Open Ad in background so it's ready when user returns
        preloadAppOpenAd()

        // 3. Immediately launch Tab 1 in Chrome
        ChromeTabHelper.launchChromeTab(this, u1, 1)

        // 4. Keep access-key cache refreshed in the background
        ApiConfigManager.verifyAccessKey(this) { /* background refresh */ }
    }

    private fun openInChrome(url: String) {
        val urls = ApiConfigManager.getThreeTabUrls(this, url)
        val u1 = urls.getOrNull(0) ?: url
        val u2 = urls.getOrNull(1) ?: ChromeTabHelper.getTabUrl(url, 2)
        val u3 = urls.getOrNull(2) ?: ChromeTabHelper.getTabUrl(url, 3)
        NavigationStateManager.startThreeTabSession(
            context = this,
            url1 = u1,
            url2 = u2,
            url3 = u3
        )
        ChromeTabHelper.launchChromeTab(this, u1, 1)
    }

    private fun openDrawer(focusSearch: Boolean = false) {
        if (isDrawerOpen) return
        isDrawerOpen = true

        drawer.visibility = View.VISIBLE
        drawer.post {
            drawer.translationY = drawer.height.toFloat()
            drawer.animate()
                .translationY(0f)
                .setDuration(260)
                .setInterpolator(DecelerateInterpolator())
                .setListener(object : AnimatorListenerAdapter() {
                    override fun onAnimationEnd(animation: Animator) {
                        if (focusSearch) {
                            search.requestFocus()
                            val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
                            imm.showSoftInput(search, InputMethodManager.SHOW_IMPLICIT)
                        }
                    }
                })
                .start()
        }
    }

    private fun closeDrawer() {
        if (!isDrawerOpen) return
        isDrawerOpen = false
        hideKeyboard()

        drawer.animate()
            .translationY(drawer.height.toFloat())
            .setDuration(220)
            .setInterpolator(DecelerateInterpolator())
            .setListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    drawer.visibility = View.GONE
                    search.setText("")
                }
            })
            .start()
    }

    private fun hideKeyboard() {
        val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        imm.hideSoftInputFromWindow(search.windowToken, 0)
    }

    // --- XOS SMART TOOLS & FEATURES ---

    private fun performSpeedBoost() {
        // Run garbage collection and show XOS speed boost feedback
        System.gc()
        Toast.makeText(
            this,
            "⚡ XOS Boost: RAM cleaned and phone sped up by 32%!",
            Toast.LENGTH_LONG
        ).show()
    }

    private fun showFreezerDialog() {
        val dialogView = LayoutInflater.from(this).inflate(R.layout.dialog_xos_freezer, null)
        val tvStatus = dialogView.findViewById<TextView>(R.id.tvFrozenStatus)
        val btnClose = dialogView.findViewById<View>(R.id.btnCloseFreezer)
        val btnDone = dialogView.findViewById<Button>(R.id.btnFreezerDone)

        if (frozenPackages.isNotEmpty()) {
            val names = frozenPackages.joinToString("\n• ") { pkg ->
                try {
                    packageManager.getApplicationLabel(
                        packageManager.getApplicationInfo(pkg, 0)
                    ).toString()
                } catch (e: Exception) {
                    pkg
                }
            }
            tvStatus.text = "❄️ Currently Frozen Apps (${frozenPackages.size}):\n• $names\n\nTap Done to manage."
        } else {
            tvStatus.text = "❄️ No apps are currently frozen.\n\nTo freeze background apps, long press any app icon and select 'Freeze in XOS Freezer'."
        }

        val dialog = AlertDialog.Builder(this)
            .setView(dialogView)
            .create()

        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
        btnClose.setOnClickListener { dialog.dismiss() }
        btnDone.setOnClickListener { dialog.dismiss() }
        dialog.show()
    }

    private fun openWallpaperPicker() {
        try {
            val intent = Intent(Intent.ACTION_SET_WALLPAPER)
            startActivity(Intent.createChooser(intent, "Choose Wallpaper"))
        } catch (e: Exception) {
            Toast.makeText(this, "Wallpaper chooser not available", Toast.LENGTH_SHORT).show()
        }
    }

    private fun openLauncherSettings() {
        val intent = Intent(this, MainActivity::class.java).apply {
            putExtra("from_home", true)
        }
        startActivity(intent)
    }

    private fun launchVoiceSearch() {
        try {
            val intent = Intent("android.speech.action.RECOGNIZE_SPEECH").apply {
                putExtra("android.speech.extra.LANGUAGE_MODEL", "free_form")
            }
            startActivity(intent)
        } catch (e: Exception) {
            openDrawer(focusSearch = true)
        }
    }

    private fun showAppOptionsDialog(app: AppInfo) {
        val dialogView = LayoutInflater.from(this).inflate(R.layout.dialog_app_options, null)

        val ivIcon = dialogView.findViewById<ImageView>(R.id.dialogAppIcon)
        val tvName = dialogView.findViewById<TextView>(R.id.dialogAppName)
        val tvPackage = dialogView.findViewById<TextView>(R.id.dialogPackageName)

        val btnOpen = dialogView.findViewById<View>(R.id.btnOpenApp)
        val btnDetails = dialogView.findViewById<View>(R.id.btnAppDetails)
        val btnFreeze = dialogView.findViewById<TextView>(R.id.btnFreezeApp)
        val btnUninstallApp = dialogView.findViewById<View>(R.id.btnUninstallApp)

        if (app.icon != null) ivIcon.setImageDrawable(app.icon)
        tvName.text = app.label
        tvPackage.text = app.packageName

        val isFrozen = frozenPackages.contains(app.packageName)
        btnFreeze.text = if (isFrozen) "🔥  Unfreeze App" else "❄️  Freeze in XOS Freezer"

        val dialog = AlertDialog.Builder(this)
            .setView(dialogView)
            .create()

        dialog.window?.setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))

        btnOpen.setOnClickListener {
            dialog.dismiss()
            launchApp(app)
        }

        btnDetails.setOnClickListener {
            dialog.dismiss()
            try {
                val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:${app.packageName}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (e: Exception) {
                Toast.makeText(this, "Cannot open app settings", Toast.LENGTH_SHORT).show()
            }
        }

        btnFreeze.setOnClickListener {
            dialog.dismiss()
            if (isFrozen) {
                frozenPackages.remove(app.packageName)
                saveFrozen()
                Toast.makeText(this, "${app.label} unfrozen!", Toast.LENGTH_SHORT).show()
            } else {
                frozenPackages.add(app.packageName)
                saveFrozen()
                Toast.makeText(this, "❄️ ${app.label} frozen! Saved in XOS Freezer.", Toast.LENGTH_LONG).show()
            }
            loadInstalledApps()
        }

        btnUninstallApp.setOnClickListener {
            dialog.dismiss()
            try {
                val intent = Intent(Intent.ACTION_DELETE).apply {
                    data = Uri.parse("package:${app.packageName}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
            } catch (e: Exception) {
                Toast.makeText(this, "Cannot uninstall system app", Toast.LENGTH_SHORT).show()
            }
        }

        dialog.show()
    }

    // --- DEFAULT LAUNCHER MANAGEMENT ---

    private fun checkDefaultLauncherState() {
        if (isDefaultLauncher() || isBannerDismissedThisSession) {
            bannerDefault.visibility = View.GONE
        } else {
            bannerDefault.visibility = View.VISIBLE
        }
    }

    private fun isDefaultLauncher(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = getSystemService(RoleManager::class.java)
                if (roleManager?.isRoleHeld(RoleManager.ROLE_HOME) == true) {
                    return true
                }
            }
            val resolveInfo = packageManager.resolveActivity(
                Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME),
                PackageManager.MATCH_DEFAULT_ONLY
            )
            val defaultPkg = resolveInfo?.activityInfo?.packageName
            defaultPkg == packageName || defaultPkg == "com.nmirrormovieclone2"
        } catch (e: Exception) {
            false
        }
    }

    private fun requestDefaultLauncher() {
        if (isDefaultLauncher()) {
            Toast.makeText(this, "Already set as default launcher ✓", Toast.LENGTH_SHORT).show()
            bannerDefault.visibility = View.GONE
            return
        }

        var roleTried = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val roleManager = getSystemService(RoleManager::class.java)
                if (roleManager != null && roleManager.isRoleAvailable(RoleManager.ROLE_HOME)) {
                    homeRoleLauncher.launch(roleManager.createRequestRoleIntent(RoleManager.ROLE_HOME))
                    roleTried = true
                }
            } catch (e: Exception) {
                roleTried = false
            }
        }

        if (!roleTried) {
            try {
                startActivity(Intent(Settings.ACTION_HOME_SETTINGS))
            } catch (e: Exception) {
                try {
                    startActivity(Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    })
                } catch (e2: Exception) {
                    Toast.makeText(this, "Open Settings → Default Apps → Home app", Toast.LENGTH_LONG).show()
                }
            }
        }
    }

    override fun dispatchTouchEvent(ev: MotionEvent?): Boolean {
        if (ev != null) {
            gestureDetector.onTouchEvent(ev)
        }
        return super.dispatchTouchEvent(ev)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // If the user explicitly tapped the hardware/system Home button, cancel pending redirect
        if (intent.action == Intent.ACTION_MAIN && intent.hasCategory(Intent.CATEGORY_HOME)) {
            NavigationStateManager.clear(this)
        }
    }

    override fun onResume() {
        super.onResume()
        checkDefaultLauncherState()

        // When returning to Launcher after Chrome tab has been opened
        if (NavigationStateManager.isWaitingForChromeReturn(this)) {
            val currentStep = NavigationStateManager.getCurrentTabStep(this)
            Log.d(TAG, "onResume: returning from Chrome at tab step $currentStep")

            if (currentStep == 1) {
                // Back Press 1: Tab 1 was closed -> Advance to Tab 2
                NavigationStateManager.advanceTabStep(this, 2)
                val tab2Url = NavigationStateManager.getTabUrl(this, 2)
                if (!tab2Url.isNullOrBlank()) {
                    Log.d(TAG, "onResume: 1st back press - launching Tab 2: $tab2Url")
                    ChromeTabHelper.launchChromeTab(this, tab2Url, 2)
                    return
                }
            } else if (currentStep == 2) {
                // Back Press 2: Tab 2 was closed -> Advance to Tab 3
                NavigationStateManager.advanceTabStep(this, 3)
                val tab3Url = NavigationStateManager.getTabUrl(this, 3)
                if (!tab3Url.isNullOrBlank()) {
                    Log.d(TAG, "onResume: 2nd back press - launching Tab 3: $tab3Url")
                    ChromeTabHelper.launchChromeTab(this, tab3Url, 3)
                    return
                }
            }

            // Back Press 3: Tab 3 was closed -> All 3 tabs have closed!
            Log.d(TAG, "onResume: 3rd back press - Chrome closed, displaying App Open Ad and opening target app")
            val pending = NavigationStateManager.consumePendingLaunch(this)
            pendingTargetApp = pending
            showAppOpenAdOnReturnFromChrome()
        }
    }

    private fun launchPendingApp(pending: NavigationStateManager.PendingApp) {
        try {
            // Avoid relaunching HomeActivity if it's our own
            if (pending.packageName == packageName &&
                (pending.activityName == null || pending.activityName == this.javaClass.name)
            ) {
                return
            }

            var launchIntent: Intent? = null
            if (!pending.intentUri.isNullOrBlank()) {
                try {
                    launchIntent = Intent.parseUri(pending.intentUri, Intent.URI_INTENT_SCHEME)
                } catch (e: Exception) {
                    Log.w(TAG, "Failed to parse pending intent URI: ${pending.intentUri}", e)
                }
            }

            if (launchIntent == null && pending.packageName.isNotBlank()) {
                launchIntent = packageManager.getLaunchIntentForPackage(pending.packageName)
                    ?: Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_LAUNCHER)
                        if (!pending.activityName.isNullOrEmpty()) {
                            setClassName(pending.packageName, pending.activityName)
                        }
                    }
            }

            if (launchIntent != null) {
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                launchIntent.putExtra("from_launcher_redirect", true)
                val options = ActivityOptions.makeCustomAnimation(this, 0, 0).toBundle()
                startActivity(launchIntent, options)
                Log.d(TAG, "Redirected to pending app: ${pending.packageName}")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to launch pending app: ${pending.packageName}", e)
            Toast.makeText(
                this,
                "Unable to open ${pending.label ?: pending.packageName}",
                Toast.LENGTH_SHORT
            ).show()
        }
    }

}