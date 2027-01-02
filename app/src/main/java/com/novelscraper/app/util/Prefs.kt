package com.novelscraper.app.util

import android.content.Context
import android.content.SharedPreferences

object Prefs {
    private const val NAME = "novel_prefs"
    private const val KEY_MIRROR = "mirror"
    val mirrors = listOf(
        "https://novelfull.com",
        "https://novelbin.com",
        "https://novelping.com",
        "https://novelnext.com"
    )
    fun prefs(ctx: Context): SharedPreferences =
        ctx.getSharedPreferences(NAME, Context.MODE_PRIVATE)
    fun getMirror(ctx: Context): String =
        prefs(ctx).getString(KEY_MIRROR, mirrors.first()) ?: mirrors.first()
    fun setMirror(ctx: Context, url: String) =
        prefs(ctx).edit().putString(KEY_MIRROR, url).apply()
}
