package com.novelscraper.app.data.remote

import com.novelscraper.app.data.model.Chapter
import com.novelscraper.app.data.model.ChapterContent
import com.novelscraper.app.data.model.Novel
import com.novelscraper.app.data.model.PageResult
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import org.jsoup.Jsoup
import org.jsoup.nodes.Document
import org.jsoup.nodes.Element
import java.util.concurrent.TimeUnit

class ScraperService(
    private val client: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(20, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .build()
) {
    private val userAgent =
        "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36"

    suspend fun fetchHtml(url: String): String = withContext(Dispatchers.IO) {
        val req = Request.Builder().url(url).header("User-Agent", userAgent).build()
        client.newCall(req).execute().use { resp ->
            if (!resp.isSuccessful) throw IllegalStateException("HTTP ${resp.code}")
            resp.body?.string() ?: ""
        }
    }

    private fun doc(html: String): Document = Jsoup.parse(html)

    private fun firstText(el: Element?, selectors: List<String>): String {
        for (s in selectors) {
            val t = el?.selectFirst(s)?.text()?.trim()
            if (!t.isNullOrBlank()) return t
        }
        return ""
    }

    private fun firstAttr(el: Element?, selectors: List<String>, attr: String): String {
        for (s in selectors) {
            val v = el?.selectFirst(s)?.attr(attr)?.trim()
            if (!v.isNullOrBlank()) return v
        }
        return ""
    }

    private fun firstEl(el: Element?, selectors: List<String>): Element? {
        for (s in selectors) {
            val e = el?.selectFirst(s)
            if (e != null) return e
        }
        return null
    }

    private fun selectAll(el: Element?, selectors: List<String>): List<Element> {
        for (s in selectors) {
            val list = el?.select(s)
            if (!list.isNullOrEmpty()) return list
        }
        return emptyList()
    }

    fun resolveUrl(base: String, href: String): String {
        if (href.startsWith("http")) return href
        val b = base.trimEnd('/')
        return if (href.startsWith("/")) "$b$href" else "$b/$href"
    }

    suspend fun search(baseUrl: String, query: String, page: Int): PageResult<Novel> =
        withContext(Dispatchers.IO) {
            val url = "$baseUrl/search?keyword=${java.net.URLEncoder.encode(query, "UTF-8")}" +
                if (page > 1) "&page=$page" else ""
            val html = fetchHtml(url)
            val d = doc(html)
            val items = parseNovelList(d, baseUrl)
            val hasNext = hasNextPage(d)
            PageResult(items, hasNext, page + 1)
        }

    suspend fun popular(baseUrl: String, page: Int): PageResult<Novel> =
        withContext(Dispatchers.IO) {
            val url = if (page <= 1) "$baseUrl/" else "$baseUrl/?page=$page"
            val html = fetchHtml(url)
            val d = doc(html)
            val items = parseNovelList(d, baseUrl)
            val hasNext = hasNextPage(d)
            PageResult(items, hasNext, page + 1)
        }

    private fun parseNovelList(d: Document, baseUrl: String): List<Novel> {
        val out = mutableListOf<Novel>()
        val container = d.body()
        val items = selectAll(container, NovelSelectors.novelItemSelectors)
        for (el in items) {
            val titleEl = firstEl(el, NovelSelectors.titleSelectors)
            val title = titleEl?.text()?.trim() ?: ""
            var href = titleEl?.attr("href") ?: ""
            if (href.isBlank()) href = firstAttr(el, listOf("a"), "href")
            if (title.isBlank() || href.isBlank()) continue
            val url = resolveUrl(baseUrl, href)
            val cover = firstAttr(el, NovelSelectors.coverSelectors, "src")
                .ifBlank { firstAttr(el, NovelSelectors.coverSelectors, "data-src") }
            val author = firstText(el, NovelSelectors.authorSelectors)
            val rating = firstText(el, NovelSelectors.ratingSelectors)
            out.add(Novel(url = url, title = title, author = author, coverUrl = cover, rating = rating))
        }
        // fallback: any link that looks like a novel
        if (out.isEmpty()) {
            d.select("a[href]").forEach { a ->
                val href = a.attr("href")
                if (href.contains("/novel") || href.matches(Regex(".*/[a-z0-9-]+\\.html"))) {
                    val t = a.text().trim()
                    if (t.length > 3) out.add(Novel(resolveUrl(baseUrl, href), t))
                }
            }
        }
        return out.distinctBy { it.url }
    }

    suspend fun novelDetail(baseUrl: String, url: String): Novel = withContext(Dispatchers.IO) {
        val html = fetchHtml(url)
        val d = doc(html)
        val title = firstText(d.body(), listOf("h3.title", ".title", "h1", ".book-name"))
            .ifBlank { d.title() }
        val cover = firstAttr(d.body(), listOf(".book img", ".info img", "img.cover", "img"), "src")
            .ifBlank { firstAttr(d.body(), listOf(".book img", ".info img", "img.cover", "img"), "data-src") }
        // novelfull puts author/status/genres inside .info divs with <h3> labels
        fun infoValue(label: String): String {
            val div = d.select(".info div").firstOrNull { it.text().contains(label, ignoreCase = true) }
            return div?.select("a")?.joinToString(", ") { it.text().trim() }?.ifBlank { div.text().replace(label, "", ignoreCase = true).trim() } ?: ""
        }
        val author = infoValue("Author:").ifBlank { firstText(d.body(), NovelSelectors.authorSelectors) }
        val status = infoValue("Status:").ifBlank { firstText(d.body(), NovelSelectors.statusSelectors) }
        val genres = d.select(".info div").firstOrNull { it.text().contains("Genre:", ignoreCase = true) }
            ?.select("a")?.map { it.text().trim() }?.filter { it.isNotBlank() }?.distinct()
            ?: selectAll(d.body(), NovelSelectors.genreSelectors).map { it.text().trim() }.filter { it.isNotBlank() }.distinct()
        val desc = d.selectFirst(".desc-text")?.text()?.trim()
            ?: firstText(d.body(), NovelSelectors.descSelectors)
        val rating = ""
        val chaptersCount = d.select(".list-chapter li, .chapter-list li").size
        Novel(
            url = url,
            title = title,
            author = author,
            coverUrl = cover,
            description = desc,
            status = status,
            genres = genres,
            rating = rating,
            chaptersCount = chaptersCount
        )
    }

    suspend fun chapterList(baseUrl: String, novelUrl: String, page: Int): PageResult<Chapter> =
        withContext(Dispatchers.IO) {
            val url = if (page <= 1) novelUrl else "$novelUrl?page=$page"
            val html = fetchHtml(url)
            val d = doc(html)
            val items = mutableListOf<Chapter>()
            val lis = selectAll(d.body(), NovelSelectors.chapterItemSelectors)
            for (li in lis) {
                val a = firstEl(li, NovelSelectors.chapterLinkSelectors) ?: li.selectFirst("a") ?: continue
                val href = a.attr("href")
                if (href.isBlank()) continue
                val title = a.text().trim().ifBlank { li.text().trim() }
                val chUrl = resolveUrl(baseUrl, href)
                val num = extractChapterNumber(title, chUrl)
                items.add(Chapter(url = chUrl, title = title, number = num, novelUrl = novelUrl))
            }
            val hasNext = hasNextPage(d)
            PageResult(items.distinctBy { it.url }, hasNext, page + 1)
        }

    private fun extractChapterNumber(title: String, url: String): Int {
        val regex = Regex("(?i)chapter\\s*(\\d+)")
        regex.find(title)?.groupValues?.get(1)?.toIntOrNull()?.let { return it }
        regex.find(url)?.groupValues?.get(1)?.toIntOrNull()?.let { return it }
        val m = Regex("(\\d+)").find(title)
        return m?.value?.toIntOrNull() ?: 0
    }

    suspend fun chapterContent(baseUrl: String, url: String): ChapterContent =
        withContext(Dispatchers.IO) {
            val html = fetchHtml(url)
            val d = doc(html)
            val title = firstText(d.body(), listOf(".chapter-title", "h2 .chapter-text", "h2", "h3.title", ".title", "h1"))
                .ifBlank { d.title() }
            val contentEl = firstEl(d.body(), NovelSelectors.contentSelectors)
            val contentHtml = contentEl?.html() ?: ""
            ChapterContent(url = url, title = title, html = contentHtml)
        }

    private fun hasNextPage(d: Document): Boolean {
        for (s in NovelSelectors.nextPageSelectors) {
            if (d.selectFirst(s) != null) return true
        }
        // check pagination numbers
        val pag = d.select(".pagination li, .pager li")
        val last = pag.lastOrNull()?.text()?.trim()
        // if there is a "next" text anywhere
        if (d.select("a").any { it.text().trim().equals("next", true) || it.text().trim().equals(">", true) }) return true
        return false
    }
}
