package com.novelscraper.app.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "novels")
data class NovelEntity(
    @PrimaryKey val url: String,
    val title: String,
    val author: String = "",
    val coverUrl: String = "",
    val description: String = "",
    val status: String = "",
    val genres: String = "",
    val rating: String = "",
    val chaptersCount: Int = 0,
    val isFavorite: Boolean = false
)

@Entity(tableName = "chapters")
data class ChapterEntity(
    @PrimaryKey val url: String,
    val novelUrl: String,
    val title: String,
    val number: Int = 0,
    val contentHtml: String? = null,
    val downloadedAt: Long? = null
)
