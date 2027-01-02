package com.novelscraper.app.ui.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.novelscraper.app.data.model.Novel
import com.novelscraper.app.data.model.PageResult
import com.novelscraper.app.data.repository.NovelRepository
import com.novelscraper.app.util.Prefs
import dagger.hilt.android.lifecycle.HiltViewModel
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class HomeViewModel @Inject constructor(
    private val repo: NovelRepository,
    @ApplicationContext private val ctx: android.content.Context
) : ViewModel() {
    private val _novels = MutableStateFlow<List<Novel>>(emptyList())
    val novels: StateFlow<List<Novel>> = _novels
    private val _loading = MutableStateFlow(false)
    val loading: StateFlow<Boolean> = _loading
    private val _hasNext = MutableStateFlow(true)
    val hasNext: StateFlow<Boolean> = _hasNext
    private var page = 1

    init { load() }

    fun load() {
        if (_loading.value) return
        viewModelScope.launch {
            _loading.value = true
            try {
                val mirror = Prefs.getMirror(ctx)
                val res: PageResult<Novel> = repo.popular(mirror, page)
                _novels.value = _novels.value + res.items
                _hasNext.value = res.hasNext
                page = res.nextPage
            } catch (e: Exception) {
                // keep
            } finally {
                _loading.value = false
            }
        }
    }

    fun refresh() {
        page = 1
        _novels.value = emptyList()
        _hasNext.value = true
        load()
    }
}
