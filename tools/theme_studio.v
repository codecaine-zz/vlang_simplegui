module main

import os
import simplegui

@[heap]
struct ThemeStudioState {
pub mut:
	theme           simplegui.Theme
	contrast_items  []simplegui.ThemeContrastItem
	symbols         []simplegui.SfSymbolInfo
	selected_symbol string = 'sparkles'
	export_mode     string = 'ccfm'
	updating_ui     bool
}

fn is_valid_hex_color(raw string) bool {
	s := raw.trim_space()
	if s.len != 7 || !s.starts_with('#') {
		return false
	}
	for ch in s[1..] {
		is_digit := ch >= `0` && ch <= `9`
		is_lower := ch >= `a` && ch <= `f`
		is_upper := ch >= `A` && ch <= `F`
		if !is_digit && !is_lower && !is_upper {
			return false
		}
	}
	return true
}

fn format_hdr_multiplier(glow_intensity int) f64 {
	clamped := if glow_intensity < 0 {
		0
	} else if glow_intensity > 100 {
		100
	} else {
		glow_intensity
	}
	return 1.0 + (f64(clamped) / 33.3)
}

fn symbol_rows_from_list(items []simplegui.SfSymbolInfo) [][]string {
	mut rows := [][]string{}
	for item in items {
		rows << [item.name, item.category, item.keywords]
	}
	return rows
}

fn filter_symbols(query string, category string) []simplegui.SfSymbolInfo {
	by_query := simplegui.search_sf_symbols(query)
	cat := category.trim_space().to_lower()
	if cat == '' || cat == 'all' {
		return by_query
	}
	mut out := []simplegui.SfSymbolInfo{}
	for item in by_query {
		if item.category.to_lower() == cat {
			out << item
		}
	}
	return out
}

fn select_symbol(mut w simplegui.SimpleWindow, mut state ThemeStudioState, sym_name string) {
	if sym_name.trim_space() == '' {
		return
	}
	state.selected_symbol = sym_name.trim_space()
	snippet := simplegui.sf_symbol_snippet(state.selected_symbol)
	w.set_control_text('sym_snippet_input', snippet)
	w.set_control_text('sym_preview_btn', 'Preview: ${state.selected_symbol}')
	w.set_control_icon('sym_preview_btn', state.selected_symbol)
	w.set_control_icon('sym_preview_icon', state.selected_symbol)

	mut cat := 'Custom'
	mut kw := ''
	for item in simplegui.sf_symbol_catalog() {
		if item.name == state.selected_symbol {
			cat = item.category
			kw = item.keywords
			break
		}
	}
	w.set_control_text('sym_info_lbl', 'Symbol: ${state.selected_symbol}  ·  Category: ${cat}  ·  Keywords: ${kw}')
}

fn update_export_preview(mut w simplegui.SimpleWindow, state &ThemeStudioState) {
	if state.export_mode == 'json' {
		w.set_control_text('export_output', simplegui.export_ccfm_theme_json(state.theme))
	} else {
		w.set_control_text('export_output', simplegui.export_ccfm_share_code(state.theme))
	}
}

fn sync_wcag_badges(mut w simplegui.SimpleWindow, mut state ThemeStudioState) {
	state.contrast_items = simplegui.audit_theme_contrast(state.theme)
	for i in 0 .. 6 {
		if i >= state.contrast_items.len {
			break
		}
		item := state.contrast_items[i]
		badge_name := 'wcag_badge_${i}'
		lbl_name := 'wcag_lbl_${i}'
		w.set_control_text(lbl_name, '${item.label} (${item.fg} on ${item.bg})')
		w.set_control_font_color(lbl_name, state.theme.font_color)

		if item.aaa {
			w.set_control_text(badge_name, '${item.ratio:.2f}:1 · AAA')
			w.set_control_background_color(badge_name, '#14532d')
			w.set_control_font_color(badge_name, '#86efac')
			w.set_control_icon(badge_name, 'checkmark.seal.fill')
		} else if item.aa {
			w.set_control_text(badge_name, '${item.ratio:.2f}:1 · AA')
			w.set_control_background_color(badge_name, '#1e3a8a')
			w.set_control_font_color(badge_name, '#93c5fd')
			w.set_control_icon(badge_name, 'checkmark.circle.fill')
		} else {
			w.set_control_text(badge_name, '${item.ratio:.2f}:1 · FAIL')
			w.set_control_background_color(badge_name, '#7f1d1d')
			w.set_control_font_color(badge_name, '#fca5a5')
			w.set_control_icon(badge_name, 'exclamationmark.triangle.fill')
		}
	}
}

fn sync_theme_studio(mut w simplegui.SimpleWindow, mut state ThemeStudioState, sync_inputs bool) {
	state.updating_ui = true
	state.theme = simplegui.normalize_theme(state.theme)
	t := state.theme

	w.apply_theme(t)

	// Re-apply explicit studio heading and preview panel colors
	w.set_control_font_color('studio_title', t.font_color)
	w.set_control_font_color('studio_subtitle', t.accent_color)
	w.set_control_text('studio_subtitle', 'Active: ${t.name}  ·  Tier: ${t.tier.to_upper()}  ·  Dark: ${t.is_dark}')

	if sync_inputs {
		w.set_control_text('well_bg', t.background_color)
		w.set_control_text('hex_bg', t.background_color)
		w.set_control_text('well_surface', t.card_background)
		w.set_control_text('hex_surface', t.card_background)
		w.set_control_text('well_text', t.font_color)
		w.set_control_text('hex_text', t.font_color)
		w.set_control_text('well_accent', t.accent_color)
		w.set_control_text('hex_accent', t.accent_color)
		w.set_control_text('well_border', t.card_border)
		w.set_control_text('hex_border', t.card_border)
		w.set_control_text('hdr_glow_slider', '${t.fx.glow_intensity}')
	}

	// HDR / EDR glow readout + glow box
	mult := format_hdr_multiplier(t.fx.glow_intensity)
	w.set_control_text('hdr_glow_lbl', 'HDR Glow Intensity (${t.fx.glow_intensity}% · ${mult:.1f}x EDR)')
	w.set_hdr_glow_box_intensity('hdr_preview_box', mult)
	w.set_hdr_glow_box_color('hdr_preview_box', t.accent_color)
	w.set_hdr_glow_box_label('hdr_preview_box', 'EDR PEAK ${mult:.1f}x · ${t.accent_color.to_upper()}')

	glow_radius := if t.fx.glow { f64(t.fx.glow_intensity) * 0.24 } else { 0.0 }
	glow_opacity := if t.fx.glow { 0.20 + f64(t.fx.glow_intensity) / 140.0 } else { 0.0 }
	w.set_control_neon_glow('grp_preview_card', t.accent_color, glow_radius, glow_opacity)

	// Live preview panel styling
	radius_f := f32(if t.fx.radius > 0 { t.fx.radius } else { 10 })
	w.set_group_style('grp_preview_card', simplegui.GroupConfig{
		border:        true
		border_width:  1.5
		border_color:  t.card_border
		corner_radius: radius_f
		bg_color:      t.card_background
		shadow:        true
	})
	w.set_control_font_color('preview_title', t.font_color)
	w.set_control_font_color('preview_sub', t.font_color)

	mut primary_fg := '#ffffff'
	if simplegui.contrast_ratio('#0b0f19', t.accent_color) > simplegui.contrast_ratio('#ffffff', t.accent_color) {
		primary_fg = '#0b0f19'
	}
	w.set_control_background_color('prev_btn_primary', t.accent_color)
	w.set_control_font_color('prev_btn_primary', primary_fg)

	w.set_control_background_color('prev_btn_save', t.card_background)
	w.set_control_font_color('prev_btn_save', t.font_color)
	w.set_control_background_color('prev_btn_inspect', t.card_background)
	w.set_control_font_color('prev_btn_inspect', t.accent_color)
	w.set_control_background_color('prev_btn_alert', t.danger_color)
	w.set_control_font_color('prev_btn_alert', simplegui.ensure_readable_color('#ffffff', t.danger_color, 4.5))

	// Real-time WCAG AA/AAA badges
	sync_wcag_badges(mut w, mut state)

	// Export textarea
	update_export_preview(mut w, state)

	w.set_status('Theme updated: ${t.name} (BG ${t.background_color} · Accent ${t.accent_color} · Glow ${t.fx.glow_intensity}%)')
	state.updating_ui = false
}

fn main() {
	themes := simplegui.list_themes()
	initial_theme_name := if 'Tokyo Night' in themes { 'Tokyo Night' } else { themes[0] }
	initial_theme := simplegui.get_theme(initial_theme_name)
	all_symbols := simplegui.sf_symbol_catalog()

	mut state := &ThemeStudioState{
		theme:           initial_theme
		contrast_items:  simplegui.audit_theme_contrast(initial_theme)
		symbols:         all_symbols
		selected_symbol: 'sparkles'
		export_mode:     'ccfm'
	}

	mut win := simplegui.new_simple_window('Visual Theme Studio — WCAG Contrast & SF Symbols',
		1360, 900)
	win.set_padding(12)
	win.set_spacing(8)
	win.set_min_size(1240, 780)

	// -------------------------------------------------------------------------
	// Top Header Bar
	// -------------------------------------------------------------------------
	win.begin_row('row_studio_header')
	win.add_label('studio_title', 'Visual Theme Studio & SF Symbols').font_size(18).bold(true)
	win.add_label('studio_subtitle', 'Active: ${initial_theme.name}').font_size(12).width(340)
	win.add_button('btn_top_json', 'Copy .json').icon('curlybraces')
	win.add_button('btn_top_save_json', 'Save .json...').icon('square.and.arrow.down')
	win.add_button('btn_top_ccfm', 'Copy CCFM1:').icon('link')
	win.end_row()

	// -------------------------------------------------------------------------
	// Workspace Tabs
	// -------------------------------------------------------------------------
	win.add_segmented_control('studio_tabs', ['Theme Studio & Live Preview', 'SF Symbols Browser'],
		'Theme Studio & Live Preview')

	// =========================================================================
	// TAB 1: Theme Studio & Live Preview
	// =========================================================================
	win.begin_group_box_with_options('pane_theme', '', false)
	win.begin_row('row_studio_columns')

	// -------------------------------------------------------------------------
	// Left Column: Preset Loader, Semantic Color Wells, HDR Glow, WCAG Audit
	// -------------------------------------------------------------------------
	win.begin_group_box('col_left_editor', 'Theme Tokens, HDR Glow & WCAG 2.1 Audit')
	win.set_control_width('col_left_editor', 610)

	// 1. Base Preset Loader
	win.begin_row('row_preset_loader')
	win.add_label('lbl_preset', 'Base Preset:').width(86)
	win.add_dropdown('preset_dropdown', themes, initial_theme.name).width(245)
	win.add_button('btn_load_preset', 'Load').icon('arrow.down.circle.fill')
	win.add_button('btn_reset_preset', 'Reset').icon('arrow.counterclockwise')
	win.end_row()

	// 2. Semantic Color Wells + Hex Inputs
	win.begin_group_box('grp_color_wells', 'Semantic Color Wells (Background / Surface / Text / Accent / Border)')

	win.begin_row('row_col_bg')
	win.add_label('lbl_well_bg', 'Background:').width(86)
	win.add_color_well('well_bg', initial_theme.background_color)
	win.add_input('hex_bg', initial_theme.background_color).width(88)
	win.add_label('lbl_well_surface', 'Surface:').width(64)
	win.add_color_well('well_surface', initial_theme.card_background)
	win.add_input('hex_surface', initial_theme.card_background).width(88)
	win.end_row()

	win.begin_row('row_col_fg_acc')
	win.add_label('lbl_well_text', 'Body Text:').width(86)
	win.add_color_well('well_text', initial_theme.font_color)
	win.add_input('hex_text', initial_theme.font_color).width(88)
	win.add_label('lbl_well_accent', 'Accent:').width(64)
	win.add_color_well('well_accent', initial_theme.accent_color)
	win.add_input('hex_accent', initial_theme.accent_color).width(88)
	win.end_row()

	win.begin_row('row_col_border')
	win.add_label('lbl_well_border', 'Card Border:').width(86)
	win.add_color_well('well_border', initial_theme.card_border)
	win.add_input('hex_border', initial_theme.card_border).width(88)
	win.add_button('btn_toggle_dark', 'Toggle Dark/Light').icon('circle.lefthalf.filled')
	win.end_row()

	win.end_group_box()

	// 3. HDR Glow Intensity Slider + EDR Glow Box
	win.begin_group_box('grp_hdr_glow', 'HDR / EDR Glow Intensity & Atmosphere')
	win.add_label('hdr_glow_lbl', 'HDR Glow Intensity (${initial_theme.fx.glow_intensity}% · 2.5x EDR)').font_size(12)
	win.add_slider('hdr_glow_slider', initial_theme.fx.glow_intensity)
	win.add_hdr_glow_box('hdr_preview_box', 'EDR PEAK · ${initial_theme.accent_color}',
		format_hdr_multiplier(initial_theme.fx.glow_intensity), initial_theme.accent_color)
	win.end_group_box()

	// 4. Real-Time WCAG AA / AAA Contrast Badges
	win.begin_group_box('grp_wcag_audit', 'Real-Time WCAG 2.1 AA / AAA Contrast Audit (Click Badge to Auto-Fix)')
	for i in 0 .. 6 {
		win.begin_row('row_wcag_${i}')
		win.add_label('wcag_lbl_${i}', 'Contrast Pair ${i + 1}').width(335).font_size(11)
		win.add_button('wcag_badge_${i}', '0.00:1 · AA').width(165).icon('checkmark.circle.fill')
		win.end_row()
	}
	win.end_group_box()

	win.end_group_box() // col_left_editor

	// -------------------------------------------------------------------------
	// Right Column: Live Multi-Control Preview + Theme Export / Share Code
	// -------------------------------------------------------------------------
	win.begin_group_box('col_right_preview', 'Live Multi-Control Preview & CCFM1 / JSON Export')
	win.set_control_width('col_right_preview', 690)

	// Live Preview Card
	win.begin_group_box('grp_preview_card', 'Live Multi-Control Preview')
	win.set_control_width('grp_preview_card', 650)
	win.add_label('preview_title', 'Workspace Preview · Synthetic Cluster Console').font_size(15).bold(true)
	win.add_label('preview_sub',
		'Buttons, SF Symbols .icon(...), inputs, switches, sliders, and tables update in real time.').font_size(11)

	win.begin_row('row_prev_buttons')
	win.add_button('prev_btn_primary', 'Deploy Build').icon('paperplane.fill')
	win.add_button('prev_btn_save', 'Save Config').icon('square.and.arrow.down')
	win.add_button('prev_btn_inspect', 'Inspect').icon('sparkle.magnifyingglass')
	win.add_button('prev_btn_alert', 'Alerts').icon('bell.badge.fill')
	win.end_row()

	win.begin_row('row_prev_form')
	win.add_input('prev_input', 'Synthetic Project Alpha').width(210)
	win.add_dropdown('prev_dropdown', ['Production', 'Staging', 'Sandbox'], 'Production').width(140)
	win.add_switch('prev_switch', 'Auto-Sync', true)
	win.end_row()

	win.begin_row('row_prev_meters')
	win.add_slider('prev_slider', 72)
	win.add_progress_indicator('prev_progress', 72).width(220)
	win.end_row()

	win.add_table('prev_table', ['Service', 'Region', 'Status', 'Latency'])
	win.set_control_width('prev_table', 610)
	win.set_control_height('prev_table', 120)
	win.set_table_rows('prev_table', [
		['api-gateway', 'us-east-demo', 'Healthy', '14 ms'],
		['worker-pool', 'eu-west-demo', 'Healthy', '22 ms'],
		['cache-node', 'ap-south-demo', 'Standby', '38 ms'],
	])

	win.end_group_box() // grp_preview_card

	// Export & Share Code Panel
	win.begin_group_box('grp_export_panel', '1-Click .json / CCFM1: Share Code Export & Import')
	win.set_control_width('grp_export_panel', 650)
	win.begin_row('row_export_actions')
	win.add_button('btn_prev_json', 'Preview .json').icon('doc.text')
	win.add_button('btn_prev_ccfm', 'Preview CCFM1:').icon('qrcode')
	win.add_button('btn_copy_export', 'Copy Output').icon('doc.on.doc')
	win.add_button('btn_import_apply', 'Import & Apply').icon('tray.and.arrow.down.fill')
	win.end_row()
	win.add_textarea('export_output', simplegui.export_ccfm_share_code(initial_theme))
	win.set_control_width('export_output', 610)
	win.set_control_height('export_output', 120)
	win.set_control_font_name('export_output', 'Menlo')
	win.set_control_font_size('export_output', 11)
	win.end_group_box()

	win.end_group_box() // col_right_preview

	win.end_row() // row_studio_columns
	win.end_group_box() // pane_theme

	// =========================================================================
	// TAB 2: Searchable SF Symbols Browser
	// =========================================================================
	win.begin_group_box_with_options('pane_icons', '', false)

	win.begin_row('row_sym_filter')
	win.add_search_field('sym_search', 'Search SF Symbols (name, category, keywords)...').width(420)
	win.add_dropdown('sym_category', simplegui.list_sf_symbol_categories(), 'All').width(180)
	win.add_button('btn_sym_reset', 'Reset Filter').icon('arrow.counterclockwise')
	win.add_label('sym_count_lbl', '${all_symbols.len} symbols').font_size(12)
	win.end_row()

	win.begin_row('row_sym_browser_split')

	// Left: Searchable SF Symbols Table
	win.begin_group_box('grp_sym_list', 'Curated SF Symbols Catalog (${all_symbols.len} Symbols)')
	win.set_control_width('grp_sym_list', 680)
	win.add_table('sym_table', ['Symbol Name', 'Category', 'Keywords'])
	win.set_control_height('sym_table', 430)
	win.set_table_rows('sym_table', symbol_rows_from_list(all_symbols))
	win.end_group_box()

	// Right: Selected Symbol Inspector & 1-Click .icon('...') Snippet Copy
	win.begin_group_box('grp_sym_inspector', 'Symbol Preview & 1-Click .icon(...) Snippet')
	win.set_control_width('grp_sym_inspector', 560)

	win.begin_row('row_sym_preview_btns')
	win.add_button('sym_preview_btn', 'Preview: sparkles').icon('sparkles').width(240)
	win.add_button('sym_preview_icon', '').icon('sparkles').width(64)
	win.end_row()

	win.add_label('sym_info_lbl', 'Symbol: sparkles  ·  Category: Design  ·  Keywords: magic glow fx shader ai highlight').font_size(12)

	win.add_label('lbl_snippet_hdr', 'Fluent V Snippet:').font_size(12).bold(true)
	win.add_input('sym_snippet_input', ".icon('sparkles')").width(500)
	win.set_control_font_name('sym_snippet_input', 'Menlo')

	win.begin_row('row_sym_copy_actions')
	win.add_button('btn_copy_snippet', "Copy .icon('...') Snippet").icon('doc.on.doc')
	win.add_button('btn_copy_sym_name', 'Copy Symbol Name').icon('tag.fill')
	win.add_button('btn_apply_preview_icon', 'Apply to Preview Button').icon('wand.and.stars')
	win.end_row()

	win.begin_group_box('grp_quick_picks', 'Quick-Pick Popular SF Symbols (Click to Select & Copy)')
	quick_picks := [
		'plus',
		'square.and.arrow.down',
		'paintbrush.fill',
		'sparkles',
		'checkmark.seal.fill',
		'gearshape.fill',
		'terminal.fill',
		'paperplane.fill',
		'magnifyingglass',
		'trash',
	]
	win.begin_row('row_quick_1')
	for idx, sym in quick_picks {
		if idx == 5 {
			win.end_row()
			win.begin_row('row_quick_2')
		}
		win.add_button('btn_qsym_${idx}', sym).icon(sym)
	}
	win.end_row()
	win.end_group_box()

	win.end_group_box() // grp_sym_inspector

	win.end_row() // row_sym_browser_split
	win.end_group_box() // pane_icons

	// Start on Tab 1
	win.set_control_visible('pane_theme', true)
	win.set_control_visible('pane_icons', false)

	// Initial theme synchronization
	sync_theme_studio(mut win, mut state, true)

	// =========================================================================
	// Event Wiring
	// =========================================================================

	// Tab switching
	win.on_change('studio_tabs', fn (mut w simplegui.SimpleWindow, tab_label string) {
		is_icons := tab_label.contains('SF Symbols')
		w.set_control_visible('pane_theme', !is_icons)
		w.set_control_visible('pane_icons', is_icons)
		w.set_status('Switched tab: ${tab_label}')
	})

	// Base Preset Loader
	win.on_change('preset_dropdown', fn [mut state] (mut w simplegui.SimpleWindow, chosen string) {
		if state.updating_ui {
			return
		}
		state.theme = simplegui.get_theme(chosen)
		sync_theme_studio(mut w, mut state, true)
	})
	win.on_click('btn_load_preset', fn [mut state] (mut w simplegui.SimpleWindow) {
		chosen := w.get_text('preset_dropdown')
		if chosen != '' {
			state.theme = simplegui.get_theme(chosen)
			sync_theme_studio(mut w, mut state, true)
			w.toast('Loaded preset: ${state.theme.name}')
		}
	})
	win.on_click('btn_reset_preset', fn [mut state] (mut w simplegui.SimpleWindow) {
		chosen := w.get_text('preset_dropdown')
		target := if chosen != '' { chosen } else { 'Tokyo Night' }
		state.theme = simplegui.get_theme(target)
		sync_theme_studio(mut w, mut state, true)
		w.toast('Reset to ${state.theme.name}')
	})

	// Color Wells
	win.on_change('well_bg', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.background_color = hex
		state.theme.is_dark = simplegui.relative_luminance(hex) < 0.5
		sync_theme_studio(mut w, mut state, true)
	})
	win.on_change('well_surface', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.card_background = hex
		sync_theme_studio(mut w, mut state, true)
	})
	win.on_change('well_text', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.font_color = hex
		sync_theme_studio(mut w, mut state, true)
	})
	win.on_change('well_accent', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.accent_color = hex
		state.theme.fx.glow_color = hex
		sync_theme_studio(mut w, mut state, true)
	})
	win.on_change('well_border', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.card_border = hex
		sync_theme_studio(mut w, mut state, true)
	})

	// Hex Inputs
	win.on_change('hex_bg', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.background_color = hex.trim_space()
		state.theme.is_dark = simplegui.relative_luminance(hex) < 0.5
		w.set_control_text('well_bg', state.theme.background_color)
		sync_theme_studio(mut w, mut state, false)
	})
	win.on_change('hex_surface', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.card_background = hex.trim_space()
		w.set_control_text('well_surface', state.theme.card_background)
		sync_theme_studio(mut w, mut state, false)
	})
	win.on_change('hex_text', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.font_color = hex.trim_space()
		w.set_control_text('well_text', state.theme.font_color)
		sync_theme_studio(mut w, mut state, false)
	})
	win.on_change('hex_accent', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.accent_color = hex.trim_space()
		state.theme.fx.glow_color = state.theme.accent_color
		w.set_control_text('well_accent', state.theme.accent_color)
		sync_theme_studio(mut w, mut state, false)
	})
	win.on_change('hex_border', fn [mut state] (mut w simplegui.SimpleWindow, hex string) {
		if state.updating_ui || !is_valid_hex_color(hex) {
			return
		}
		state.theme.card_border = hex.trim_space()
		w.set_control_text('well_border', state.theme.card_border)
		sync_theme_studio(mut w, mut state, false)
	})

	// Dark/Light Mode Toggle
	win.on_click('btn_toggle_dark', fn [mut state] (mut w simplegui.SimpleWindow) {
		state.theme.is_dark = !state.theme.is_dark
		if state.theme.is_dark {
			state.theme.background_color = '#0b0f19'
			state.theme.card_background = '#131c31'
			state.theme.font_color = '#f1f5f9'
			state.theme.card_border = '#283548'
		} else {
			state.theme.background_color = '#f6f6f7'
			state.theme.card_background = '#ffffff'
			state.theme.font_color = '#1d1d1f'
			state.theme.card_border = '#d0d7de'
		}
		sync_theme_studio(mut w, mut state, true)
	})

	// HDR Glow Slider
	win.on_change('hdr_glow_slider', fn [mut state] (mut w simplegui.SimpleWindow, val string) {
		if state.updating_ui {
			return
		}
		intensity := val.int()
		state.theme.fx.glow = intensity > 0
		state.theme.fx.glow_intensity = intensity
		mult := format_hdr_multiplier(intensity)
		w.set_control_text('hdr_glow_lbl', 'HDR Glow Intensity (${intensity}% · ${mult:.1f}x EDR)')
		w.set_hdr_glow_box_intensity('hdr_preview_box', mult)
		w.set_hdr_glow_box_label('hdr_preview_box', 'EDR PEAK ${mult:.1f}x · ${state.theme.accent_color.to_upper()}')
		w.set_theme_atmosphere(state.theme.fx.atmosphere, state.theme.fx.glow_color, state.theme.fx.glow_color2,
			intensity)
		glow_radius := if state.theme.fx.glow { f64(intensity) * 0.24 } else { 0.0 }
		glow_opacity := if state.theme.fx.glow { 0.20 + f64(intensity) / 140.0 } else { 0.0 }
		w.set_control_neon_glow('grp_preview_card', state.theme.accent_color, glow_radius, glow_opacity)
		update_export_preview(mut w, state)
		w.set_status('HDR glow intensity set to ${intensity}% (${mult:.1f}x EDR)')
	})

	// WCAG Contrast Badge Clicks (Auto-Fix failing/low contrast pairs)
	for i in 0 .. 6 {
		idx := i
		win.on_click('wcag_badge_${idx}', fn [mut state, idx] (mut w simplegui.SimpleWindow) {
			if idx >= state.contrast_items.len {
				return
			}
			item := state.contrast_items[idx]
			if item.aaa {
				w.toast('${item.label}: already AAA (${item.ratio:.2f}:1)')
				return
			}
			match idx {
				0, 1 { state.theme.font_color = item.nudged }
				2, 3 {
					state.theme.accent_color = item.nudged
					state.theme.fx.glow_color = item.nudged
				}
				4 { state.theme.danger_color = item.nudged }
				5 { state.theme.success_color = item.nudged }
				else {}
			}
			sync_theme_studio(mut w, mut state, true)
			w.toast('Auto-nudged ${item.label} -> ${item.nudged}')
		})
	}

	// Live Preview Interactive Controls
	win.on_change('prev_slider', fn (mut w simplegui.SimpleWindow, val string) {
		w.set_progress('prev_progress', val.int())
	})
	win.on_click('prev_btn_primary', fn (mut w simplegui.SimpleWindow) {
		w.toast('Preview action triggered: Deploy Build')
	})
	win.on_click('prev_btn_save', fn (mut w simplegui.SimpleWindow) {
		w.toast('Preview action triggered: Save Config')
	})
	win.on_click('prev_btn_inspect', fn (mut w simplegui.SimpleWindow) {
		w.toast('Preview action triggered: Inspect')
	})
	win.on_click('prev_btn_alert', fn (mut w simplegui.SimpleWindow) {
		w.toast('Preview action triggered: Alerts')
	})

	// 1-Click JSON & CCFM1 Export / Import
	win.on_click('btn_top_json', fn [mut state] (mut w simplegui.SimpleWindow) {
		state.export_mode = 'json'
		payload := simplegui.export_ccfm_theme_json(state.theme)
		w.set_control_text('export_output', payload)
		w.copy_to_clipboard(payload)
		w.toast('Copied .json theme to clipboard')
	})
	win.on_click('btn_top_save_json', fn [state] (mut w simplegui.SimpleWindow) {
		path := w.save_file_picker()
		if path != '' {
			payload := simplegui.export_ccfm_theme_json(state.theme)
			os.write_file(path, payload) or {
				w.toast('Failed to write theme JSON file')
				return
			}
			w.toast('Saved theme .json file')
		}
	})
	win.on_click('btn_top_ccfm', fn [mut state] (mut w simplegui.SimpleWindow) {
		state.export_mode = 'ccfm'
		code := simplegui.export_ccfm_share_code(state.theme)
		w.set_control_text('export_output', code)
		w.copy_to_clipboard(code)
		w.toast('Copied CCFM1 share code to clipboard')
	})
	win.on_click('btn_prev_json', fn [mut state] (mut w simplegui.SimpleWindow) {
		state.export_mode = 'json'
		update_export_preview(mut w, state)
		w.set_status('Previewing .json theme export')
	})
	win.on_click('btn_prev_ccfm', fn [mut state] (mut w simplegui.SimpleWindow) {
		state.export_mode = 'ccfm'
		update_export_preview(mut w, state)
		w.set_status('Previewing CCFM1 share code export')
	})
	win.on_click('btn_copy_export', fn (mut w simplegui.SimpleWindow) {
		payload := w.get_text('export_output')
		w.copy_to_clipboard(payload)
		w.toast('Copied export payload to clipboard')
	})
	win.on_click('btn_import_apply', fn [mut state] (mut w simplegui.SimpleWindow) {
		raw := w.get_text('export_output').trim_space()
		imported := simplegui.import_ccfm_share_code(raw) or {
			w.toast('Invalid JSON or CCFM1 share code')
			return
		}
		state.theme = imported
		sync_theme_studio(mut w, mut state, true)
		w.toast('Imported theme: ${state.theme.name}')
	})

	// SF Symbols Browser Events
	win.on_change('sym_search', fn [mut state] (mut w simplegui.SimpleWindow, query string) {
		cat := w.get_text('sym_category')
		state.symbols = filter_symbols(query, cat)
		w.set_table_rows('sym_table', symbol_rows_from_list(state.symbols))
		w.set_control_text('sym_count_lbl', '${state.symbols.len} symbols')
		if state.symbols.len > 0 {
			select_symbol(mut w, mut state, state.symbols[0].name)
		}
	})
	win.on_change('sym_category', fn [mut state] (mut w simplegui.SimpleWindow, cat string) {
		query := w.get_text('sym_search')
		state.symbols = filter_symbols(query, cat)
		w.set_table_rows('sym_table', symbol_rows_from_list(state.symbols))
		w.set_control_text('sym_count_lbl', '${state.symbols.len} symbols')
		if state.symbols.len > 0 {
			select_symbol(mut w, mut state, state.symbols[0].name)
		}
	})
	win.on_click('btn_sym_reset', fn [mut state] (mut w simplegui.SimpleWindow) {
		w.set_control_text('sym_search', '')
		w.set_control_text('sym_category', 'All')
		state.symbols = simplegui.sf_symbol_catalog()
		w.set_table_rows('sym_table', symbol_rows_from_list(state.symbols))
		w.set_control_text('sym_count_lbl', '${state.symbols.len} symbols')
		select_symbol(mut w, mut state, 'sparkles')
	})
	win.on_table_select('sym_table', fn [mut state] (mut w simplegui.SimpleWindow, row_str string) {
		idx := row_str.int()
		if idx >= 0 && idx < state.symbols.len {
			select_symbol(mut w, mut state, state.symbols[idx].name)
		}
	})
	win.on_click('btn_copy_snippet', fn [state] (mut w simplegui.SimpleWindow) {
		snippet := simplegui.sf_symbol_snippet(state.selected_symbol)
		w.copy_to_clipboard(snippet)
		w.toast('Copied ${snippet}')
	})
	win.on_click('btn_copy_sym_name', fn [state] (mut w simplegui.SimpleWindow) {
		w.copy_to_clipboard(state.selected_symbol)
		w.toast('Copied symbol: ${state.selected_symbol}')
	})
	win.on_click('btn_apply_preview_icon', fn [state] (mut w simplegui.SimpleWindow) {
		w.set_control_icon('prev_btn_primary', state.selected_symbol)
		w.toast('Applied ${state.selected_symbol} to preview primary button')
	})

	for idx, sym in quick_picks {
		sym_val := sym
		win.on_click('btn_qsym_${idx}', fn [mut state, sym_val] (mut w simplegui.SimpleWindow) {
			select_symbol(mut w, mut state, sym_val)
			snippet := simplegui.sf_symbol_snippet(sym_val)
			w.copy_to_clipboard(snippet)
			w.toast('Selected & copied ${snippet}')
		})
	}

	// Automated screenshot support (strictly synthetic demo mode; never leaks paths)
	capture_path := os.getenv('SIMPLEGUI_CAPTURE')
	if capture_path != '' {
		screenshot_mode := os.getenv('SCREENSHOT_MODE') == '1'
		if screenshot_mode {
			win.set_status('Visual Theme Studio ready · Synthetic Demo Mode')
		}
		win.after(1200, fn [capture_path] (mut w simplegui.SimpleWindow) {
			w.capture_screenshot(capture_path)
			w.after(400, fn (mut w2 simplegui.SimpleWindow) {
				w2.close()
				exit(0)
			})
		})
	}

	win.run()
}
