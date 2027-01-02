package com.novelscraper.app.ui.downloads

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.fragment.app.viewModels
import androidx.lifecycle.lifecycleScope
import androidx.navigation.fragment.findNavController
import androidx.recyclerview.widget.LinearLayoutManager
import com.novelscraper.app.R
import com.novelscraper.app.data.local.ChapterEntity
import com.novelscraper.app.databinding.FragmentDownloadsBinding
import com.novelscraper.app.ui.common.ChapterAdapter
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

@AndroidEntryPoint
class DownloadsFragment : Fragment() {
    private var _b: com.novelscraper.app.databinding.FragmentDownloadsBinding? = null
    private val b get() = _b!!
    private val vm: DownloadsViewModel by viewModels()
    private lateinit var adapter: ChapterAdapter

    override fun onCreateView(i: LayoutInflater, c: ViewGroup?, s: Bundle?): View {
        _b = com.novelscraper.app.databinding.FragmentDownloadsBinding.inflate(i, c, false)
        return b.root
    }

    override fun onViewCreated(v: View, s: Bundle?) {
        adapter = ChapterAdapter(
            onClick = { ch ->
                findNavController().navigate(R.id.readerFragment, android.os.Bundle().apply {
                    putString("chapterUrl", ch.url); putString("title", ch.title)
                })
            },
            onDownload = {}
        )
        b.recycler.layoutManager = LinearLayoutManager(requireContext())
        b.recycler.adapter = adapter
        lifecycleScope.launch {
            vm.chapters.collectLatest { list ->
                adapter.submitList(list.map { com.novelscraper.app.data.model.Chapter(url = it.url, title = it.title, number = it.number, novelUrl = it.novelUrl) })
            }
        }
    }

    override fun onDestroyView() { super.onDestroyView(); _b = null }
}
