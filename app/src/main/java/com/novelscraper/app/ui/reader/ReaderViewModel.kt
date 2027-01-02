package com.novelscraper.app.ui.reader

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.novelscraper.app.data.model.ChapterContent
import com.novelscraper.app.data.repository.NovelRepository
import com.novelscraper.app.util.Prefs
import dagger.hilt.android.lifecycle.HiltViewModel
import dagger.hilt.android.qualifiers.ApplicationContext
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import javax.inject.Inject

@HiltViewModel
class ReaderViewModel @Inject constructor(
    private val repo: NovelRepository,
    @ApplicationContext private val ctx: android.content.Context
) : ViewModel() {
    private val _content = MutableStateFlow<ChapterContent?>(null)
    val content: StateFlow<ChapterContent?> = _content
    private val _loading = MutableStateFlow(false)
    val loading: StateFlow<Boolean> = _loading

    fun load(url: String, title: String) {
        viewModelScope.launch {
            _loading.value = true
            try {
                val stored = repo.getChapter(url)
                if (stored?.contentHtml != null) {
                    _content.value = ChapterContent(url = url, title = stored.title, html = stored.contentHtml)
                } else {
                    val mirror = Prefs.getMirror(ctx)
                    val c = repo.chapterContent(mirror, url)
                    _content.value = c
                }
            } catch (e: Exception) {
                _content.value = ChapterContent(url = url, title = title, html = "Failed to load.")
            } finally {
                _loading.value = false
            }
        }
    }
}
