package com.novelscraper.app.ui.common

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import coil.load
import com.novelscraper.app.R
import com.novelscraper.app.data.model.Novel
import com.novelscraper.app.databinding.ItemNovelBinding

class NovelAdapter(private val onClick: (Novel) -> Unit) :
    ListAdapter<Novel, NovelAdapter.VH>(Diff) {
    class VH(val b: ItemNovelBinding) : RecyclerView.ViewHolder(b.root)
    object Diff : DiffUtil.ItemCallback<Novel>() {
        override fun areItemsTheSame(a: Novel, b: Novel) = a.url == b.url
        override fun areContentsTheSame(a: Novel, b: Novel) = a == b
    }
    override fun onCreateViewHolder(p: ViewGroup, t: Int) =
        VH(ItemNovelBinding.inflate(LayoutInflater.from(p.context), p, false))
    override fun onBindViewHolder(h: VH, pos: Int) {
        val n = getItem(pos)
        h.b.title.text = n.title
        h.b.author.text = n.author
        h.b.rating.text = n.rating
        h.b.cover.load(n.coverUrl)
        h.b.root.setOnClickListener { onClick(n) }
    }
}
