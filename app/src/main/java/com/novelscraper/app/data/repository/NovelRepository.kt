package com.novelscraper.app.data.repository

import com.novelscraper.app.data.local.ChapterDao
import com.novelscraper.app.data.local.ChapterEntity
import com.novelscraper.app.data.local.NovelDao
import com.novelscraper.app.data.local.NovelEntity
import com.novelscraper.app.data.model.Chapter
import com.novelscraper.app.data.model.ChapterContent
import com.novelscraper.app.data.model.Novel
import com.novelscraper.app.data.model.PageResult
import com.novelscraper.app.data.remote.ScraperService
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

class NovelRepository(
    private val scraper: ScraperService,
    private val novelDao: NovelDao,
    private val chapterDao: ChapterDao
) {
    fun baseUrl(mirror: String): String = mirror

    val favorites: Flow<List<NovelEntity>> = novelDao.getFavorites()
    val downloadedChapters: Flow<List<ChapterEntity>> = chapterDao.downloaded()

    fun allNovels(): Flow<List<NovelEntity>> = novelDao.getAll()
    fun searchLocal(q: String): Flow<List<NovelEntity>> = novelDao.search(q)
    fun chaptersFor(novelUrl: String): Flow<List<ChapterEntity>> = chapterDao.forNovel(novelUrl)

    suspend fun searchRemote(mirror: String, query: String, page: Int): PageResult<Novel> =
        scraper.search(mirror, query, page)

    suspend fun popular(mirror: String, page: Int): PageResult<Novel> =
        scraper.popular(mirror, page)

    suspend fun detail(mirror: String, url: String): Novel {
        val n = scraper.novelDetail(mirror, url)
        novelDao.upsert(n.toEntity())
        return n
    }

    suspend fun chapterList(mirror: String, novelUrl: String, page: Int): PageResult<Chapter> =
        scraper.chapterList(mirror, novelUrl, page)

    suspend fun chapterContent(mirror: String, url: String): ChapterContent =
        scraper.chapterContent(mirror, url)

    suspend fun saveNovel(novel: Novel) = novelDao.upsert(novel.toEntity())
    suspend fun setFavorite(url: String, fav: Boolean) = novelDao.setFavorite(url, fav)

    suspend fun saveChapters(chapters: List<Chapter>) {
        chapterDao.upsertAll(chapters.map { it.toEntity() })
    }

    suspend fun saveChapterContent(url: String, novelUrl: String, title: String, html: String) {
        chapterDao.upsert(ChapterEntity(url = url, novelUrl = novelUrl, title = title, contentHtml = html, downloadedAt = System.currentTimeMillis()))
    }

    suspend fun getChapter(url: String): ChapterEntity? = chapterDao.get(url)

    suspend fun deleteChapter(url: String) = chapterDao.delete(url)

    private fun Novel.toEntity() = NovelEntity(
        url = url, title = title, author = author, coverUrl = coverUrl,
        description = description, status = status, genres = genres.joinToString(","),
        rating = rating, chaptersCount = chaptersCount
    )

    private fun Chapter.toEntity() = ChapterEntity(
        url = url, novelUrl = novelUrl, title = title, number = number
    )
}
