package com.novelscraper.app.ui.reader

import android.os.Bundle
import android.text.Html
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import androidx.fragment.app.viewModels
import androidx.lifecycle.lifecycleScope
import com.novelscraper.app.databinding.FragmentReaderBinding
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

@AndroidEntryPoint
class ReaderFragment : Fragment() {
    private var _b: FragmentReaderBinding? = null
    private val b get() = _b!!
    private val vm: ReaderViewModel by viewModels()

    override fun onCreateView(i: LayoutInflater, c: ViewGroup?, s: Bundle?): View {
        _b = FragmentReaderBinding.inflate(i, c, false)
        return b.root
    }

    override fun onViewCreated(v: View, s: Bundle?) {
        val url = arguments?.getString("chapterUrl") ?: ""
        val title = arguments?.getString("title") ?: ""
        activity?.title = title
        lifecycleScope.launch {
            vm.content.collectLatest { c ->
                c?.let {
                    b.content.text = Html.fromHtml(it.html, Html.FROM_HTML_MODE_LEGACY)
                }
            }
        }
        vm.load(url, title)
    }

    override fun onDestroyView() { super.onDestroyView(); _b = null }
}
