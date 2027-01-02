package com.novelscraper.app.ui.common

import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.novelscraper.app.R
import com.novelscraper.app.data.model.Chapter
import com.novelscraper.app.databinding.ItemChapterBinding

class ChapterAdapter(
    private val onClick: (Chapter) -> Unit,
    private val onDownload: (Chapter) -> Unit
) : ListAdapter<Chapter, ChapterAdapter.VH>(Diff) {
    class VH(val b: ItemChapterBinding) : RecyclerView.ViewHolder(b.root)
    object Diff : DiffUtil.ItemCallback<Chapter>() {
        override fun areItemsTheSame(a: Chapter, b: Chapter) = a.url == b.url
        override fun areContentsTheSame(a: Chapter, b: Chapter) = a == b
    }
    override fun onCreateViewHolder(p: ViewGroup, t: Int) =
        VH(ItemChapterBinding.inflate(LayoutInflater.from(p.context), p, false))
    override fun onBindViewHolder(h: VH, pos: Int) {
        val c = getItem(pos)
        h.b.title.text = c.title
        h.b.downloadBtn.setOnClickListener { onDownload(c) }
        h.b.root.setOnClickListener { onClick(c) }
    }
}
