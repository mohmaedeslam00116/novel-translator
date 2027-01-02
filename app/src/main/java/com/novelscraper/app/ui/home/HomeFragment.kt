package com.novelscraper.app.ui.home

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
import com.novelscraper.app.databinding.FragmentHomeBinding
import com.novelscraper.app.ui.common.NovelAdapter
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

@AndroidEntryPoint
class HomeFragment : Fragment() {
    private var _b: FragmentHomeBinding? = null
    private val b get() = _b!!
    private val vm: HomeViewModel by viewModels()
    private lateinit var adapter: NovelAdapter

    override fun onCreateView(i: LayoutInflater, c: ViewGroup?, s: Bundle?): View {
        _b = FragmentHomeBinding.inflate(i, c, false)
        return b.root
    }

    override fun onViewCreated(v: View, s: Bundle?) {
        adapter = NovelAdapter { openDetail(it) }
        b.recycler.layoutManager = LinearLayoutManager(requireContext())
        b.recycler.adapter = adapter
        b.swipe.setOnRefreshListener { vm.refresh(); b.swipe.isRefreshing = false }
        lifecycleScope.launch {
            vm.novels.collectLatest { adapter.submitList(it) }
        }
        // load more on scroll end
        b.recycler.addOnScrollListener(object : androidx.recyclerview.widget.RecyclerView.OnScrollListener() {
            override fun onScrolled(rv: androidx.recyclerview.widget.RecyclerView, dx: Int, dy: Int) {
                val lm = rv.layoutManager as LinearLayoutManager
                if (lm.findLastVisibleItemPosition() >= adapter.itemCount - 3) vm.load()
            }
        })
    }

    private fun openDetail(n: Novel) {
        findNavController().navigate(R.id.detailFragment, android.os.Bundle().apply {
            putString("novelUrl", n.url)
            putString("title", n.title)
        })
    }

    override fun onDestroyView() { super.onDestroyView(); _b = null }
}
