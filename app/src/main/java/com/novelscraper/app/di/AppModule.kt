package com.novelscraper.app.di

import android.content.Context
import androidx.room.Room
import com.novelscraper.app.data.local.AppDatabase
import com.novelscraper.app.data.remote.ScraperService
import com.novelscraper.app.data.repository.NovelRepository
import dagger.Module
import dagger.Provides
import dagger.hilt.InstallIn
import dagger.hilt.android.qualifiers.ApplicationContext
import dagger.hilt.components.SingletonComponent
import okhttp3.OkHttpClient
import javax.inject.Singleton

@Module
@InstallIn(SingletonComponent::class)
object AppModule {
    @Provides
    @Singleton
    fun provideDb(@ApplicationContext ctx: Context): AppDatabase =
        Room.databaseBuilder(ctx, AppDatabase::class.java, "novel.db").build()

    @Provides
    fun provideNovelDao(db: AppDatabase) = db.novelDao()

    @Provides
    fun provideChapterDao(db: AppDatabase) = db.chapterDao()

    @Provides
    @Singleton
    fun provideOkHttp(): OkHttpClient = OkHttpClient.Builder().build()

    @Provides
    @Singleton
    fun provideScraper(client: OkHttpClient): ScraperService = ScraperService(client)

    @Provides
    @Singleton
    fun provideRepository(
        scraper: ScraperService,
        novelDao: com.novelscraper.app.data.local.NovelDao,
        chapterDao: com.novelscraper.app.data.local.ChapterDao
    ): NovelRepository = NovelRepository(scraper, novelDao, chapterDao)
}
