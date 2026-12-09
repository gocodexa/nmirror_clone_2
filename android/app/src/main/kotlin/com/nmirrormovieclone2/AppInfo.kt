package com.nmirrormovieclone2

import android.graphics.drawable.Drawable

data class AppInfo(
    val label: String,
    val packageName: String,
    val activityName: String,
    var icon: Drawable? = null
)

