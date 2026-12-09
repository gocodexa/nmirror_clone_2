package com.nmirrormovieclone2

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.LinearLayout
import androidx.recyclerview.widget.GridLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.nmirrormovieclone2.AppAdapter

class HomePageAdapter(
    private val onAppClick: (AppInfo) -> Unit,
    private val onAppLongClick: (AppInfo, View) -> Boolean,
    private val onSearchClick: () -> Unit,
    private val onVoiceSearchClick: () -> Unit,
    private val onBoostClick: () -> Unit,
    private val onFreezerClick: () -> Unit,
    private val onWallpaperClick: () -> Unit,
    private val onSettingsClick: () -> Unit
) : RecyclerView.Adapter<HomePageAdapter.PageViewHolder>() {

    private var pages: List<List<AppInfo>> = emptyList()

    fun submitPages(newPages: List<List<AppInfo>>) {
        pages = newPages
        notifyDataSetChanged()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): PageViewHolder {
        val view = LayoutInflater.from(parent.context)
            .inflate(R.layout.item_home_page, parent, false)
        return PageViewHolder(view)
    }

    override fun onBindViewHolder(holder: PageViewHolder, position: Int) {
        holder.bind(pages[position], position == 0)
    }

    override fun getItemCount(): Int = pages.size

    inner class PageViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        private val headerContainer: LinearLayout = itemView.findViewById(R.id.headerContainer)
        private val searchBar: LinearLayout = itemView.findViewById(R.id.homeSearchBar)
        private val btnVoice: ImageView = itemView.findViewById(R.id.btnVoiceSearch)
        private val toolBoost: LinearLayout = itemView.findViewById(R.id.toolBoost)
        private val toolFreezer: LinearLayout = itemView.findViewById(R.id.toolFreezer)
        private val toolThemes: LinearLayout = itemView.findViewById(R.id.toolThemes)
        private val recycler: RecyclerView = itemView.findViewById(R.id.rvPageApps)

        fun bind(apps: List<AppInfo>, isFirstPage: Boolean) {
            headerContainer.visibility = if (isFirstPage) View.VISIBLE else View.GONE

            if (isFirstPage) {
                searchBar.setOnClickListener { onSearchClick() }
                btnVoice.setOnClickListener { onVoiceSearchClick() }
                toolBoost.setOnClickListener { onBoostClick() }
                toolFreezer.setOnClickListener { onFreezerClick() }
                toolThemes.setOnClickListener { onWallpaperClick() }
            }

            val adapter = AppAdapter(
                onClick = onAppClick,
                onLongClick = onAppLongClick
            )
            recycler.layoutManager = GridLayoutManager(itemView.context, 4)
            recycler.adapter = adapter
            adapter.submitList(apps)
        }
    }
}

