package com.novelscraper.app.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import kotlinx.coroutines.flow.Flow

@Dao
interface NovelDao {
    @Query("SELECT * FROM novels ORDER BY title")
    fun getAll(): Flow<List<NovelEntity>>

    @Query("SELECT * FROM novels WHERE isFavorite = 1 ORDER BY title")
    fun getFavorites(): Flow<List<NovelEntity>>

    @Query("SELECT * FROM novels WHERE url = :url")
    suspend fun get(url: String): NovelEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsert(novel: NovelEntity)

    @Query("UPDATE novels SET isFavorite = :fav WHERE url = :url")
    suspend fun setFavorite(url: String, fav: Boolean)

    @Query("SELECT * FROM novels WHERE title LIKE '%' || :q || '%'")
    fun search(q: String): Flow<List<NovelEntity>>
}

@Dao
interface ChapterDao {
    @Query("SELECT * FROM chapters WHERE novelUrl = :novelUrl ORDER BY number")
    fun forNovel(novelUrl: String): Flow<List<ChapterEntity>>

    @Query("SELECT * FROM chapters WHERE url = :url")
    suspend fun get(url: String): ChapterEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsert(chapter: ChapterEntity)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertAll(chapters: List<ChapterEntity>)

    @Query("SELECT * FROM chapters WHERE contentHtml IS NOT NULL ORDER BY downloadedAt DESC")
    fun downloaded(): Flow<List<ChapterEntity>>

    @Query("DELETE FROM chapters WHERE url = :url")
    suspend fun delete(url: String)
}
