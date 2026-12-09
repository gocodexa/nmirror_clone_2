package com.nmirrormovieclone2

import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.recyclerview.widget.RecyclerView
import com.nmirrormovieclone2.AppInfo

class AppAdapter(
    private val onClick: (AppInfo) -> Unit,
    private val onLongClick: ((AppInfo, View) -> Boolean)? = null
) : RecyclerView.Adapter<AppAdapter.AppViewHolder>() {

    private val items = mutableListOf<AppInfo>()

    fun submitList(list: List<AppInfo>) {
        items.clear()
        items.addAll(list)
        notifyDataSetChanged()
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): AppViewHolder {
        val view = LayoutInflater.from(parent.context).inflate(R.layout.item_app, parent, false)
        return AppViewHolder(view)
    }

    override fun onBindViewHolder(holder: AppViewHolder, position: Int) {
        val app = items[position]
        holder.bind(app)
        holder.itemView.setOnClickListener { onClick(app) }
        holder.itemView.setOnLongClickListener { v ->
            onLongClick?.invoke(app, v) ?: false
        }
    }

    override fun getItemCount(): Int = items.size

    class AppViewHolder(itemView: View) : RecyclerView.ViewHolder(itemView) {
        private val icon: ImageView = itemView.findViewById(R.id.ivAppIcon)
        private val label: TextView = itemView.findViewById(R.id.tvAppName)

        fun bind(app: AppInfo) {
            if (app.icon != null) {
                icon.setImageDrawable(app.icon)
            } else {
                icon.setImageDrawable(
                    itemView.context.packageManager.getLaunchIntentForPackage(app.packageName)?.let {
                        itemView.context.packageManager.getActivityIcon(it)
                    } ?: itemView.context.packageManager.defaultActivityIcon
                )
            }
            label.text = app.label
        }
    }
}

