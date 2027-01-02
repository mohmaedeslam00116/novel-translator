package com.novelscraper.app.ui.downloads

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.novelscraper.app.data.local.ChapterEntity
import com.novelscraper.app.data.repository.NovelRepository
import dagger.hilt.android.lifecycle.HiltViewModel
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.stateIn
import javax.inject.Inject

@HiltViewModel
class DownloadsViewModel @Inject constructor(repo: NovelRepository) : ViewModel() {
    val chapters: StateFlow<List<ChapterEntity>> =
        repo.downloadedChapters.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5000), emptyList())
}
