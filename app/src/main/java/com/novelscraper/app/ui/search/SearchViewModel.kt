package com.novelscraper.app.ui.search

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.novelscraper.app.data.model.Novel
import com.novelscraper.app.data.repository.NovelRepository
import com.novelscraper.app.util.Prefs
import dagger.hilt.android.lifecycle.HiltViewModel
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class SearchViewModel @Inject constructor(
    private val repo: NovelRepository,
    @ApplicationContext private val ctx: android.content.Context
) : ViewModel() {
    private val _results = MutableStateFlow<List<Novel>>(emptyList())
    val results: StateFlow<List<Novel>> = _results

    fun search(q: String) {
        viewModelScope.launch {
            try {
                val mirror = Prefs.getMirror(ctx)
                val res = repo.searchRemote(mirror, q, 1)
                _results.value = res.items
            } catch (e: Exception) {
                _results.value = emptyList()
            }
        }
    }
}
