package com.novelscraper.app.data.remote

import org.jsoup.Jsoup
import org.jsoup.nodes.Document
import org.jsoup.nodes.Element

object NovelSelectors {
    val novelItemSelectors = listOf(
        ".col-novel-main .list-novel .row",
        ".list-novel .novel-item",
        ".novel-list .novel-item",
        ".list .row",
        "div.novel-item"
    )
    val titleSelectors = listOf("h3.truyen-title a", "h3.novel-title a", "h3.title a", ".novel-title a", "h3 a", ".title a")
    val coverSelectors = listOf("img.cover", "img.img-responsive", ".img-cover img", "img")
    val authorSelectors = listOf(".truyen-title + .author", ".author", ".author span a", ".author a", ".info .author", "span.author")
    val statusSelectors = listOf(".status span", ".status", ".info .status")
    val ratingSelectors = listOf(".rating span", ".rating")
    val chapterItemSelectors = listOf(
        ".list-chapter li",
        "li.chapter-list-item",
        ".chapter-list-item",
        ".chapter-list li",
        ".list-chapter .chapter-item",
        "ul.list-chapter li",
        ".chapters li"
    )
    val chapterLinkSelectors = listOf("a", ".chapter-name a", "a.chapter-name")
    val contentSelectors = listOf(
        "#chapter-content",
        ".chapter-c",
        ".chapter-content",
        "div.chr-c",
        "#chr-content",
        ".content",
        ".entry-content",
        "div#chapter-content"
    )
    val nextPageSelectors = listOf(
        "li.next a", "a.next", ".pagination .next a", "a[rel=next]", ".pager .next a"
    )
    val descSelectors = listOf(".desc-text", ".desc", ".summary", "#summary", ".description", ".synopsis")
    val genreSelectors = listOf(".genre a", ".genres a", ".info .genre a", "a.genre")
}
