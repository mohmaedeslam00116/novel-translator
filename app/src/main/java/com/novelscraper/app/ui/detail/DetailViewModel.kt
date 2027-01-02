package com.novelscraper.app.ui.detail

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.novelscraper.app.data.local.NovelEntity
import com.novelscraper.app.data.model.Chapter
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
class DetailViewModel @Inject constructor(
    private val repo: NovelRepository,
    @ApplicationContext private val ctx: android.content.Context
) : ViewModel() {
    private val _novel = MutableStateFlow<Novel?>(null)
    val novel: StateFlow<Novel?> = _novel
    private val _chapters = MutableStateFlow<List<Chapter>>(emptyList())
    val chapters: StateFlow<List<Chapter>> = _chapters
    private val _hasNext = MutableStateFlow(true)
    val hasNext: StateFlow<Boolean> = _hasNext
    private var page = 1
    private var novelUrl = ""

    fun load(url: String, title: String) {
        novelUrl = url
        viewModelScope.launch {
            try {
                val mirror = Prefs.getMirror(ctx)
                val n = repo.detail(mirror, url)
                _novel.value = n
            } catch (e: Exception) {
                _novel.value = Novel(url = url, title = title)
            }
            loadChapters()
        }
    }

    fun loadChapters() {
        viewModelScope.launch {
            try {
                val mirror = Prefs.getMirror(ctx)
                val res: PageResult<Chapter> = repo.chapterList(mirror, novelUrl, page)
                _chapters.value = _chapters.value + res.items
                _hasNext.value = res.hasNext
                page = res.nextPage
                repo.saveChapters(res.items)
            } catch (e: Exception) {
            }
        }
    }

    fun toggleFavorite() {
        viewModelScope.launch {
            _novel.value?.let { n ->
                repo.setFavorite(n.url, true)
            }
        }
    }

    fun fetchAndSaveChapter(url: String, novelUrl: String, title: String) {
        viewModelScope.launch {
            try {
                val mirror = Prefs.getMirror(ctx)
                val content = repo.chapterContent(mirror, url)
                repo.saveChapterContent(url, novelUrl, title, content.html)
            } catch (e: Exception) { }
        }
    }
}
