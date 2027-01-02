package com.novelscraper.app.data.model

data class Novel(
    val url: String,
    val title: String,
    val author: String = "",
    val coverUrl: String = "",
    val description: String = "",
    val status: String = "",
    val genres: List<String> = emptyList(),
    val rating: String = "",
    val chaptersCount: Int = 0
)

data class Chapter(
    val url: String,
    val title: String,
    val number: Int = 0,
    val novelUrl: String = ""
)

data class ChapterContent(
    val url: String,
    val title: String,
    val html: String
)

data class PageResult<T>(
    val items: List<T>,
    val hasNext: Boolean,
    val nextPage: Int
)
