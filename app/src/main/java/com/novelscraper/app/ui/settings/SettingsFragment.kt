package com.novelscraper.app.ui.settings

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.fragment.app.Fragment
import com.novelscraper.app.databinding.FragmentSettingsBinding
import com.novelscraper.app.util.Prefs
import dagger.hilt.android.AndroidEntryPoint

@AndroidEntryPoint
class SettingsFragment : Fragment() {
    private var _b: FragmentSettingsBinding? = null
    private val b get() = _b!!

    override fun onCreateView(i: LayoutInflater, c: ViewGroup?, s: Bundle?): View {
        _b = FragmentSettingsBinding.inflate(i, c, false)
        return b.root
    }

    override fun onViewCreated(v: View, s: Bundle?) {
        val mirrors = Prefs.mirrors
        val adapter = android.widget.ArrayAdapter(requireContext(), android.R.layout.simple_spinner_item, mirrors)
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item)
        b.mirrorSpinner.adapter = adapter
        val current = Prefs.getMirror(requireContext())
        b.mirrorSpinner.setSelection(mirrors.indexOf(current).coerceAtLeast(0))
        b.mirrorSpinner.onItemSelectedListener = object : android.widget.AdapterView.OnItemSelectedListener {
            override fun onItemSelected(p: android.widget.AdapterView<*>?, v: View?, pos: Int, id: Long) {
                Prefs.setMirror(requireContext(), mirrors[pos])
            }
            override fun onNothingSelected(p: android.widget.AdapterView<*>?) {}
        }
    }

    override fun onDestroyView() { super.onDestroyView(); _b = null }
}
