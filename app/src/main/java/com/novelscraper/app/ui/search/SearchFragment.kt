package com.novelscraper.app.ui.search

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
import com.novelscraper.app.data.model.Novel
import com.novelscraper.app.databinding.FragmentSearchBinding
import com.novelscraper.app.ui.common.NovelAdapter
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

@AndroidEntryPoint
class SearchViewModelHolder

@AndroidEntryPoint
class SearchFragment : Fragment() {
    private var _b: com.novelscraper.app.databinding.FragmentSearchBinding? = null
    private val b get() = _b!!
    private val vm: SearchViewModel by viewModels()
    private lateinit var adapter: NovelAdapter

    override fun onCreateView(i: LayoutInflater, c: ViewGroup?, s: Bundle?): View {
        _b = com.novelscraper.app.databinding.FragmentSearchBinding.inflate(i, c, false)
        return b.root
    }

    override fun onViewCreated(v: View, s: Bundle?) {
        adapter = NovelAdapter { openDetail(it) }
        b.recycler.layoutManager = LinearLayoutManager(requireContext())
        b.recycler.adapter = adapter
        b.searchBtn.setOnClickListener {
            val q = b.searchInput.text.toString().trim()
            if (q.isNotEmpty()) vm.search(q)
        }
        lifecycleScope.launch {
            vm.results.collectLatest { adapter.submitList(it) }
        }
    }

    private fun openDetail(n: Novel) {
        findNavController().navigate(R.id.detailFragment, android.os.Bundle().apply {
            putString("novelUrl", n.url)
            putString("title", n.title)
        })
    }

    override fun onDestroyView() { super.onDestroyView(); _b = null }
}
