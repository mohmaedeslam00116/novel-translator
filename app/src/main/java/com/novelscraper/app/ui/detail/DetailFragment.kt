package com.novelscraper.app.ui.detail

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.fragment.app.viewModels
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import coil.load
import com.novelscraper.app.R
import com.novelscraper.app.data.model.Chapter
import com.novelscraper.app.databinding.FragmentDetailBinding
import com.novelscraper.app.ui.common.ChapterAdapter
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

@AndroidEntryPoint
class DetailFragment : Fragment() {
    private var _b: FragmentDetailBinding? = null
    private val b get() = _b!!
    private val vm: DetailViewModel by viewModels()
    private lateinit var adapter: ChapterAdapter

    override fun onCreateView(i: LayoutInflater, c: ViewGroup?, s: Bundle?): View {
        _b = FragmentDetailBinding.inflate(i, c, false)
        return b.root
    }

    override fun onViewCreated(v: View, s: Bundle?) {
        val url = arguments?.getString("novelUrl") ?: ""
        val title = arguments?.getString("title") ?: ""
        adapter = ChapterAdapter(
            onClick = { openReader(it) },
            onDownload = { download(it) }
        )
        b.chaptersRecycler.layoutManager = LinearLayoutManager(requireContext())
        b.chaptersRecycler.adapter = adapter
        b.loadMoreChapters.setOnClickListener { vm.loadChapters() }
        lifecycleScope.launch {
            vm.novel.collectLatest { n ->
                n?.let {
                    b.title.text = it.title
                    b.author.text = it.author
                    b.status.text = it.status
                    b.genres.text = it.genres.joinToString(", ")
                    b.desc.text = it.description
                    b.cover.load(it.coverUrl)
                }
            }
        }
        lifecycleScope.launch {
            vm.chapters.collectLatest { adapter.submitList(it) }
        }
        vm.load(url, title)
    }

    private fun openReader(c: Chapter) {
        findNavController().navigate(R.id.readerFragment, android.os.Bundle().apply {
            putString("chapterUrl", c.url)
            putString("title", c.title)
        })
    }

    private fun download(c: Chapter) {
        lifecycleScope.launch {
            try {
                vm.fetchAndSaveChapter(c.url, c.novelUrl, c.title)
            } catch (e: Exception) { }
        }
    }

    override fun onDestroyView() { super.onDestroyView(); _b = null }
}
